using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class HealthController(DbConnectionFactory dbFactory) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> Get()
    {
        try
        {
            await using var conn = dbFactory.CreateConnection();
            await conn.OpenAsync();
            var dbName = await conn.ExecuteScalarAsync<string>("SELECT current_database();");
            return Ok(new
            {
                status = "ok",
                database = dbName ?? "turnover_employee",
                connected = true,
                modelVersion = "Random Forest v2.1",
                timestamp = DateTime.UtcNow,
            });
        }
        catch (Exception ex)
        {
            return StatusCode(503, new
            {
                status = "error",
                database = "turnover_employee",
                connected = false,
                message = ex.Message,
            });
        }
    }
}
