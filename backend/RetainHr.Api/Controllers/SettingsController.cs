using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class SettingsController(DbConnectionFactory dbFactory) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<AppSettingsDto>> Get()
    {
        await using var conn = dbFactory.CreateConnection();
        var settings = await conn.QueryFirstOrDefaultAsync<AppSettingsDto>("""
            SELECT high_risk_threshold AS HighRiskThreshold, medium_risk_threshold AS MediumRiskThreshold
            FROM app_settings
            WHERE id = 1;
            """) ?? new AppSettingsDto();

        return Ok(settings);
    }

    [HttpPut]
    public async Task<ActionResult<AppSettingsDto>> Update([FromBody] AppSettingsDto dto)
    {
        var high = Math.Clamp(dto.HighRiskThreshold, 0.50, 0.85);
        var medium = Math.Clamp(dto.MediumRiskThreshold, 0.20, high - 0.10);

        const string sql = """
            INSERT INTO app_settings (id, high_risk_threshold, medium_risk_threshold, updated_at)
            VALUES (1, @High, @Medium, NOW())
            ON CONFLICT (id) DO UPDATE SET
                high_risk_threshold = EXCLUDED.high_risk_threshold,
                medium_risk_threshold = EXCLUDED.medium_risk_threshold,
                updated_at = NOW();
            """;

        await using var conn = dbFactory.CreateConnection();
        await conn.ExecuteAsync(sql, new { High = high, Medium = medium });

        return Ok(new AppSettingsDto
        {
            HighRiskThreshold = high,
            MediumRiskThreshold = medium,
        });
    }
}
