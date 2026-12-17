using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class TrendsController(DbConnectionFactory dbFactory) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<List<MonthlyTrendDto>>> GetAll()
    {
        const string sql = """
            SELECT
                id AS Id,
                month_order AS MonthOrder,
                month_label AS MonthLabel,
                turnover_rate AS TurnoverRate,
                retention_rate AS RetentionRate
            FROM monthly_turnover_trends
            ORDER BY month_order ASC;
            """;

        await using var conn = dbFactory.CreateConnection();
        var items = (await conn.QueryAsync<MonthlyTrendDto>(sql)).ToList();
        return Ok(items);
    }

    [HttpPost]
    public async Task<ActionResult<MonthlyTrendDto>> Create([FromBody] MonthlyTrendDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.MonthLabel))
        {
            return BadRequest(new { message = "Label bulan wajib diisi." });
        }

        await using var conn = dbFactory.CreateConnection();
        var nextOrder = dto.MonthOrder > 0
            ? dto.MonthOrder
            : (await conn.ExecuteScalarAsync<int>("SELECT COALESCE(MAX(month_order), 0) + 1 FROM monthly_turnover_trends;"));

        var retention = dto.RetentionRate > 0
            ? dto.RetentionRate
            : Math.Round(100.0 - dto.TurnoverRate, 1);

        const string sql = """
            INSERT INTO monthly_turnover_trends (month_order, month_label, turnover_rate, retention_rate)
            VALUES (@MonthOrder, @MonthLabel, @TurnoverRate, @RetentionRate)
            RETURNING
                id AS Id,
                month_order AS MonthOrder,
                month_label AS MonthLabel,
                turnover_rate AS TurnoverRate,
                retention_rate AS RetentionRate;
            """;

        var created = await conn.QuerySingleAsync<MonthlyTrendDto>(sql, new
        {
            MonthOrder = nextOrder,
            MonthLabel = dto.MonthLabel.Trim(),
            TurnoverRate = Math.Clamp(dto.TurnoverRate, 0, 100),
            RetentionRate = Math.Clamp(retention, 0, 100),
        });
        return Ok(created);
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        await using var conn = dbFactory.CreateConnection();
        var affected = await conn.ExecuteAsync(
            "DELETE FROM monthly_turnover_trends WHERE id = @Id;",
            new { Id = id });
        if (affected == 0) return NotFound(new { message = "Data tren bulanan tidak ditemukan." });
        return NoContent();
    }
}
