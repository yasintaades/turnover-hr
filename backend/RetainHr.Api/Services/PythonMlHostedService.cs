using System.Diagnostics;

namespace RetainHr.Api.Services;

/// <summary>
/// Menjalankan Python Random Forest ML Service (`python -m app.api`) secara otomatis
/// saat backend ASP.NET Core 8 dijalankan (`dotnet run`), dan menghentikannya saat API ditutup.
/// </summary>
public class PythonMlHostedService(ILogger<PythonMlHostedService> logger) : IHostedService
{
    private Process? _pythonProcess;

    public Task StartAsync(CancellationToken cancellationToken)
    {
        try
        {
            var mlDir = Path.GetFullPath(
                Path.Combine(Directory.GetCurrentDirectory(), "..", "RetainHR_RandomForest")
            );

            if (!Directory.Exists(mlDir))
            {
                logger.LogWarning("Folder Python ML tidak ditemukan di {MlDir}. Melanjutkan dengan fallback C#.", mlDir);
                return Task.CompletedTask;
            }

            var startInfo = new ProcessStartInfo
            {
                FileName = "python",
                Arguments = "-m app.api",
                WorkingDirectory = mlDir,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                CreateNoWindow = true,
            };

            _pythonProcess = new Process { StartInfo = startInfo, EnableRaisingEvents = true };
            _pythonProcess.OutputDataReceived += (_, e) =>
            {
                if (!string.IsNullOrWhiteSpace(e.Data))
                {
                    logger.LogInformation("[Python ML] {Message}", e.Data);
                }
            };
            _pythonProcess.ErrorDataReceived += (_, e) =>
            {
                if (!string.IsNullOrWhiteSpace(e.Data))
                {
                    logger.LogWarning("[Python ML] {Message}", e.Data);
                }
            };

            if (_pythonProcess.Start())
            {
                _pythonProcess.BeginOutputReadLine();
                _pythonProcess.BeginErrorReadLine();
                logger.LogInformation("Python Random Forest ML Service otomatis dijalankan (PID: {Pid}).", _pythonProcess.Id);
            }
        }
        catch (Exception ex)
        {
            logger.LogWarning(ex, "Gagal menyalakan Python ML Service otomatis. API tetap berjalan dengan fallback.");
        }

        return Task.CompletedTask;
    }

    public Task StopAsync(CancellationToken cancellationToken)
    {
        try
        {
            if (_pythonProcess is { HasExited: false })
            {
                _pythonProcess.Kill(entireProcessTree: true);
                logger.LogInformation("Python Random Forest ML Service dihentikan.");
            }
        }
        catch
        {
            // Abaikan bila proses sudah berhenti
        }
        finally
        {
            _pythonProcess?.Dispose();
            _pythonProcess = null;
        }

        return Task.CompletedTask;
    }
}
