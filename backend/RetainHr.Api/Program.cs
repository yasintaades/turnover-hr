using System.Text.Json;
using RetainHr.Api.Data;
using RetainHr.Api.Services;

var builder = WebApplication.CreateBuilder(args);

// Daftarkan controller dengan serialisasi JSON camelCase
builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.CamelCase;
    });

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// CORS terbuka untuk Flutter Web, Windows Desktop, dan Android Emulator (10.0.2.2)
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyHeader()
              .AllowAnyMethod();
    });
});

// Daftarkan Database Factory, HttpClient Python ML Service, Auto-Start Python ML, & Fallback Engine
builder.Services.AddSingleton<DbConnectionFactory>();
builder.Services.AddSingleton<RandomForestPredictorService>();
builder.Services.AddHostedService<PythonMlHostedService>();
builder.Services.AddHttpClient("MlService", (sp, client) =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    var baseUrl = config["MlService:BaseUrl"] ?? "http://localhost:8000";
    client.BaseAddress = new Uri(baseUrl);
    client.Timeout = TimeSpan.FromSeconds(5);
});

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();

app.UseCors("AllowAll");
app.UseAuthorization();
app.MapControllers();

app.Run();
