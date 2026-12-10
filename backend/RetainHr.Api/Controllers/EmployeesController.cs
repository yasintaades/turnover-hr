using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class EmployeesController(DbConnectionFactory dbFactory) : ControllerBase
{
    private const string SelectColumns = """
        id AS Id,
        name AS Name,
        role AS Role,
        department AS Department,
        age AS Age,
        monthly_income AS MonthlyIncome,
        over_time AS OverTime,
        job_satisfaction AS JobSatisfaction,
        environment_satisfaction AS EnvironmentSatisfaction,
        work_life_balance AS WorkLifeBalance,
        years_at_company AS YearsAtCompany,
        years_since_last_promotion AS YearsSinceLastPromotion,
        distance_from_home AS DistanceFromHome,
        num_companies_worked AS NumCompaniesWorked,
        job_level AS JobLevel,
        education_level AS EducationLevel,
        marital_status AS MaritalStatus,
        business_travel AS BusinessTravel,
        performance_rating AS PerformanceRating
        """;

    [HttpGet]
    public async Task<ActionResult<List<EmployeeDto>>> GetAll(
        [FromQuery] string? department,
        [FromQuery] string? search)
    {
        var sql = $"SELECT {SelectColumns} FROM employees WHERE 1=1";
        var parameters = new DynamicParameters();

        if (!string.IsNullOrWhiteSpace(department))
        {
            sql += " AND LOWER(department) = LOWER(@Department)";
            parameters.Add("Department", department.Trim());
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql += " AND (LOWER(name) LIKE @Search OR LOWER(role) LIKE @Search OR LOWER(id) LIKE @Search)";
            parameters.Add("Search", $"%{search.Trim().ToLowerInvariant()}%");
        }

        sql += " ORDER BY id ASC;";

        await using var conn = dbFactory.CreateConnection();
        var employees = (await conn.QueryAsync<EmployeeDto>(sql, parameters)).ToList();
        return Ok(employees);
    }

    [HttpGet("{id}")]
    public async Task<ActionResult<EmployeeDto>> GetById(string id)
    {
        var sql = $"SELECT {SelectColumns} FROM employees WHERE id = @Id LIMIT 1;";
        await using var conn = dbFactory.CreateConnection();
        var emp = await conn.QueryFirstOrDefaultAsync<EmployeeDto>(sql, new { Id = id });
        if (emp is null) return NotFound(new { message = $"Karyawan {id} tidak ditemukan." });
        return Ok(emp);
    }

    [HttpPost]
    public async Task<ActionResult<EmployeeDto>> Create([FromBody] EmployeeDto emp)
    {
        if (string.IsNullOrWhiteSpace(emp.Id))
        {
            emp.Id = $"EMP-{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() % 10000}";
        }

        const string sql = """
            INSERT INTO employees (
                id, name, role, department, age, monthly_income, over_time,
                job_satisfaction, environment_satisfaction, work_life_balance,
                years_at_company, years_since_last_promotion, distance_from_home,
                num_companies_worked, job_level, education_level, marital_status,
                business_travel, performance_rating
            ) VALUES (
                @Id, @Name, @Role, @Department, @Age, @MonthlyIncome, @OverTime,
                @JobSatisfaction, @EnvironmentSatisfaction, @WorkLifeBalance,
                @YearsAtCompany, @YearsSinceLastPromotion, @DistanceFromHome,
                @NumCompaniesWorked, @JobLevel, @EducationLevel, @MaritalStatus,
                @BusinessTravel, @PerformanceRating
            );
            """;

        await using var conn = dbFactory.CreateConnection();
        await conn.ExecuteAsync(sql, emp);
        return CreatedAtAction(nameof(GetById), new { id = emp.Id }, emp);
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> Update(string id, [FromBody] EmployeeDto emp)
    {
        emp.Id = id;
        const string sql = """
            UPDATE employees SET
                name = @Name,
                role = @Role,
                department = @Department,
                age = @Age,
                monthly_income = @MonthlyIncome,
                over_time = @OverTime,
                job_satisfaction = @JobSatisfaction,
                environment_satisfaction = @EnvironmentSatisfaction,
                work_life_balance = @WorkLifeBalance,
                years_at_company = @YearsAtCompany,
                years_since_last_promotion = @YearsSinceLastPromotion,
                distance_from_home = @DistanceFromHome,
                num_companies_worked = @NumCompaniesWorked,
                job_level = @JobLevel,
                education_level = @EducationLevel,
                marital_status = @MaritalStatus,
                business_travel = @BusinessTravel,
                performance_rating = @PerformanceRating,
                updated_at = NOW()
            WHERE id = @Id;
            """;

        await using var conn = dbFactory.CreateConnection();
        var affected = await conn.ExecuteAsync(sql, emp);
        if (affected == 0) return NotFound(new { message = $"Karyawan {id} tidak ditemukan." });
        return Ok(emp);
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(string id)
    {
        await using var conn = dbFactory.CreateConnection();
        var affected = await conn.ExecuteAsync("DELETE FROM employees WHERE id = @Id;", new { Id = id });
        if (affected == 0) return NotFound(new { message = $"Karyawan {id} tidak ditemukan." });
        return NoContent();
    }
}
