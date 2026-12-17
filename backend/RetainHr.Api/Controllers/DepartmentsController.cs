using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class DepartmentsController(DbConnectionFactory dbFactory) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<List<DepartmentDto>>> GetAll()
    {
        const string sql = """
            SELECT id AS Id, name AS Name, description AS Description
            FROM departments
            ORDER BY name ASC;
            """;

        await using var conn = dbFactory.CreateConnection();
        var items = (await conn.QueryAsync<DepartmentDto>(sql)).ToList();
        return Ok(items);
    }

    [HttpPost]
    public async Task<ActionResult<DepartmentDto>> Create([FromBody] DepartmentDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Name))
        {
            return BadRequest(new { message = "Nama departemen wajib diisi." });
        }

        const string sql = """
            INSERT INTO departments (name, description)
            VALUES (@Name, @Description)
            RETURNING id AS Id, name AS Name, description AS Description;
            """;

        await using var conn = dbFactory.CreateConnection();
        var created = await conn.QuerySingleAsync<DepartmentDto>(sql, new
        {
            Name = dto.Name.Trim(),
            Description = dto.Description?.Trim() ?? string.Empty,
        });
        return Ok(created);
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        await using var conn = dbFactory.CreateConnection();
        var affected = await conn.ExecuteAsync("DELETE FROM departments WHERE id = @Id;", new { Id = id });
        if (affected == 0) return NotFound(new { message = "Departemen tidak ditemukan." });
        return NoContent();
    }
}
