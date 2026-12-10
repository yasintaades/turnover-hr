using Npgsql;

namespace RetainHr.Api.Data;

public class DbConnectionFactory
{
    private readonly string _connectionString;

    public DbConnectionFactory(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection belum dikonfigurasi.");
    }

    public NpgsqlConnection CreateConnection() => new(_connectionString);
}
