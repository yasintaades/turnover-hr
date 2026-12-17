using System.Text.Json;
using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;
using RetainHr.Api.Services;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1")]
public class PredictionsController(
    DbConnectionFactory dbFactory,
    RandomForestPredictorService fallbackPredictor,
    IHttpClientFactory httpClientFactory) : ControllerBase
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true,
    };

    [HttpPost("predict/turnover")]
    public async Task<ActionResult<PredictionResultDto>> PredictTurnover([FromBody] PredictRequest request)
    {
        var highThreshold = request.HighThreshold ?? 0.65;
        var mediumThreshold = request.MediumThreshold ?? 0.35;

        await using var conn = dbFactory.CreateConnection();
        if (!request.HighThreshold.HasValue || !request.MediumThreshold.HasValue)
        {
            var settings = await conn.QueryFirstOrDefaultAsync<AppSettingsDto>(
                "SELECT high_risk_threshold AS HighRiskThreshold, medium_risk_threshold AS MediumRiskThreshold FROM app_settings WHERE id = 1;");
            if (settings is not null)
            {
                highThreshold = request.HighThreshold ?? settings.HighRiskThreshold;
                mediumThreshold = request.MediumThreshold ?? settings.MediumRiskThreshold;
            }
        }

        // Prioritaskan model scikit-learn Random Forest (.joblib) di Python ML Service (port 8000)
        var result = await TryPredictFromPythonAsync(request.Employee, highThreshold, mediumThreshold)
            ?? fallbackPredictor.Predict(request.Employee, highThreshold, mediumThreshold);

        if (request.SaveToHistory)
        {
            await SaveHistoryRowAsync(conn, result);
        }

        return Ok(result);
    }

    private async Task<PredictionResultDto?> TryPredictFromPythonAsync(
        EmployeeDto emp,
        double highThreshold,
        double mediumThreshold)
    {
        try
        {
            var client = httpClientFactory.CreateClient("MlService");
            using var response = await client.PostAsJsonAsync("/predict", new
            {
                employee = emp,
                highThreshold,
                mediumThreshold,
            }, JsonOptions);

            if (!response.IsSuccessStatusCode) return null;

            var ml = await response.Content.ReadFromJsonAsync<PythonPredictResponse>(JsonOptions);
            if (ml is null) return null;

            var riskLevel = ml.Category?.ToLowerInvariant() switch
            {
                "tinggi" => "high",
                "sedang" => "medium",
                _ => "low",
            };

            var empIdPart = string.IsNullOrWhiteSpace(emp.Id) ? "SIM" : emp.Id;
            var tsPart = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() % 100000;

            return new PredictionResultDto
            {
                Id = $"PRED-{empIdPart}-{tsPart}",
                EmployeeId = string.IsNullOrWhiteSpace(emp.Id) || emp.Id.StartsWith("SIM-", StringComparison.OrdinalIgnoreCase)
                    ? null
                    : emp.Id,
                EmployeeName = string.IsNullOrWhiteSpace(emp.Name) ? "Kandidat Simulasi" : emp.Name.Trim(),
                Department = string.IsNullOrWhiteSpace(emp.Department) ? "Engineering" : emp.Department,
                Probability = Math.Clamp(ml.RiskScore, 0.0, 1.0),
                TreesVotingTurnover = ml.Votes,
                RiskLevel = riskLevel,
                TopFactors = (ml.Factors ?? [])
                    .Select(f => new RiskFactorDto(
                        f.Label ?? f.Feature ?? "-",
                        f.Value ?? "-",
                        Math.Round(f.Impact / 100.0, 3),
                        string.Equals(f.Direction, "up", StringComparison.OrdinalIgnoreCase)
                    ))
                    .ToList(),
                Recommendations = ml.Recommendations ?? [],
                Timestamp = DateTime.UtcNow,
                InputSnapshot = emp,
            };
        }
        catch
        {
            return null;
        }
    }

    private sealed class PythonPredictResponse
    {
        [System.Text.Json.Serialization.JsonPropertyName("risk_score")]
        public double RiskScore { get; set; }

        [System.Text.Json.Serialization.JsonPropertyName("votes")]
        public int Votes { get; set; }

        [System.Text.Json.Serialization.JsonPropertyName("category")]
        public string? Category { get; set; }

        [System.Text.Json.Serialization.JsonPropertyName("factors")]
        public List<PythonFactor>? Factors { get; set; }

        [System.Text.Json.Serialization.JsonPropertyName("recommendations")]
        public List<string>? Recommendations { get; set; }
    }

    private sealed class PythonFactor
    {
        public string? Feature { get; set; }
        public string? Label { get; set; }
        public string? Value { get; set; }
        public string? Direction { get; set; }
        public double Impact { get; set; }
    }

    [HttpGet("predictions")]
    public async Task<ActionResult<List<PredictionResultDto>>> GetHistory([FromQuery] int limit = 20)
    {
        const string sql = """
            SELECT
                id AS Id,
                employee_id AS EmployeeId,
                employee_name AS EmployeeName,
                department AS Department,
                probability AS Probability,
                trees_voting_turnover AS TreesVotingTurnover,
                risk_level AS RiskLevel,
                top_factors_json::text AS TopFactorsJson,
                recommendations_json::text AS RecommendationsJson,
                input_snapshot_json::text AS InputSnapshotJson,
                created_at AS CreatedAt
            FROM prediction_history
            ORDER BY created_at DESC
            LIMIT @Limit;
            """;

        await using var conn = dbFactory.CreateConnection();
        var rows = await conn.QueryAsync<PredictionHistoryRow>(sql, new { Limit = Math.Clamp(limit, 1, 100) });

        var list = rows.Select(row => new PredictionResultDto
        {
            Id = row.Id,
            EmployeeId = row.EmployeeId,
            EmployeeName = row.EmployeeName,
            Department = row.Department,
            Probability = row.Probability,
            TreesVotingTurnover = row.TreesVotingTurnover,
            RiskLevel = row.RiskLevel,
            TopFactors = JsonSerializer.Deserialize<List<RiskFactorDto>>(row.TopFactorsJson ?? "[]", JsonOptions) ?? [],
            Recommendations = JsonSerializer.Deserialize<List<string>>(row.RecommendationsJson ?? "[]", JsonOptions) ?? [],
            InputSnapshot = JsonSerializer.Deserialize<EmployeeDto>(row.InputSnapshotJson ?? "{}", JsonOptions) ?? new EmployeeDto(),
            Timestamp = row.CreatedAt,
        }).ToList();

        return Ok(list);
    }

    [HttpPost("predictions")]
    public async Task<ActionResult<PredictionResultDto>> SavePrediction([FromBody] PredictionResultDto result)
    {
        if (string.IsNullOrWhiteSpace(result.Id))
        {
            result.Id = $"PRED-{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() % 100000}";
        }

        await using var conn = dbFactory.CreateConnection();
        await SaveHistoryRowAsync(conn, result);
        return Ok(result);
    }

    [HttpDelete("predictions/{id}")]
    public async Task<IActionResult> DeletePrediction(string id)
    {
        await using var conn = dbFactory.CreateConnection();
        var affected = await conn.ExecuteAsync(
            "DELETE FROM prediction_history WHERE id = @Id;",
            new { Id = id });
        if (affected == 0) return NotFound(new { message = "Riwayat prediksi tidak ditemukan." });
        return NoContent();
    }

    private static async Task SaveHistoryRowAsync(Npgsql.NpgsqlConnection conn, PredictionResultDto result)
    {
        // Pastikan employee_id valid jika diisi (hindari pelanggaran FK untuk skenario simulasi)
        string? validEmployeeId = null;
        if (!string.IsNullOrWhiteSpace(result.EmployeeId))
        {
            var exists = await conn.ExecuteScalarAsync<bool>(
                "SELECT EXISTS(SELECT 1 FROM employees WHERE id = @Id);",
                new { Id = result.EmployeeId });
            if (exists) validEmployeeId = result.EmployeeId;
        }

        const string sql = """
            INSERT INTO prediction_history (
                id, employee_id, employee_name, department, probability,
                trees_voting_turnover, risk_level, top_factors_json,
                recommendations_json, input_snapshot_json, created_at
            ) VALUES (
                @Id, @EmployeeId, @EmployeeName, @Department, @Probability,
                @TreesVotingTurnover, @RiskLevel, CAST(@TopFactorsJson AS jsonb),
                CAST(@RecommendationsJson AS jsonb), CAST(@InputSnapshotJson AS jsonb), @CreatedAt
            )
            ON CONFLICT (id) DO NOTHING;
            """;

        await conn.ExecuteAsync(sql, new
        {
            result.Id,
            EmployeeId = validEmployeeId,
            result.EmployeeName,
            result.Department,
            result.Probability,
            result.TreesVotingTurnover,
            result.RiskLevel,
            TopFactorsJson = JsonSerializer.Serialize(result.TopFactors, JsonOptions),
            RecommendationsJson = JsonSerializer.Serialize(result.Recommendations, JsonOptions),
            InputSnapshotJson = JsonSerializer.Serialize(result.InputSnapshot, JsonOptions),
            CreatedAt = result.Timestamp == default ? DateTime.UtcNow : result.Timestamp,
        });
    }

    private sealed class PredictionHistoryRow
    {
        public string Id { get; set; } = string.Empty;
        public string? EmployeeId { get; set; }
        public string EmployeeName { get; set; } = string.Empty;
        public string Department { get; set; } = string.Empty;
        public double Probability { get; set; }
        public int TreesVotingTurnover { get; set; }
        public string RiskLevel { get; set; } = "low";
        public string? TopFactorsJson { get; set; }
        public string? RecommendationsJson { get; set; }
        public string? InputSnapshotJson { get; set; }
        public DateTime CreatedAt { get; set; }
    }
}
