using System.Security.Cryptography;
using System.Text;
using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class AuthController(DbConnectionFactory dbFactory) : ControllerBase
{
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || string.IsNullOrWhiteSpace(request.Password))
        {
            return BadRequest(new { message = "Email dan kata sandi wajib diisi." });
        }

        var passwordHash = ComputeSha256Hex(request.Password);

        const string sql = """
            SELECT id, name, email, role
            FROM users
            WHERE LOWER(email) = LOWER(@Email)
              AND (password_hash = @PasswordHash OR password_hash = @PlainPassword)
            LIMIT 1;
            """;

        await using var conn = dbFactory.CreateConnection();
        var user = await conn.QueryFirstOrDefaultAsync<LoginResponse>(sql, new
        {
            Email = request.Email.Trim(),
            PasswordHash = passwordHash,
            PlainPassword = request.Password,
        });

        if (user is null)
        {
            return Unauthorized(new { message = "Email atau kata sandi tidak sesuai." });
        }

        return Ok(user);
    }

    private static string ComputeSha256Hex(string input)
    {
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(input));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }
}
