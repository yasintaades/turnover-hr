using System.Globalization;
using RetainHr.Api.Models;

namespace RetainHr.Api.Services;

/// <summary>
/// Engine prediksi turnover karyawan menggunakan 10 decision-tree rules berbobot
/// (merepresentasikan ensemble 100 Decision Trees pada dataset IBM HR Attrition).
/// </summary>
public class RandomForestPredictorService
{
    public PredictionResultDto Predict(
        EmployeeDto emp,
        double highThreshold = 0.65,
        double mediumThreshold = 0.35)
    {
        var treeVotes = new double[]
        {
            // Tree 1: Lembur + Kepuasan Kerja
            emp.OverTime
                ? (emp.JobSatisfaction <= 2 ? 0.92 : 0.64)
                : (emp.JobSatisfaction <= 1 ? 0.45 : 0.14),

            // Tree 2: Kompensasi relatif terhadap Level Jabatan
            IncomeTreeVote(emp.MonthlyIncome, emp.JobLevel),

            // Tree 3: Masa Kerja & Stagnasi Promosi
            emp.YearsAtCompany <= 2
                ? (emp.OverTime ? 0.85 : 0.56)
                : (emp.YearsSinceLastPromotion >= 4 ? 0.62 : 0.18),

            // Tree 4: Work-Life Balance & Perjalanan Dinas
            emp.WorkLifeBalance <= 2
                ? (emp.BusinessTravel == "travelFrequently" ? 0.88 : 0.62)
                : (emp.BusinessTravel == "travelFrequently" ? 0.42 : 0.16),

            // Tree 5: Usia & Mobilitas Karier
            emp.Age < 28
                ? (emp.NumCompaniesWorked >= 3 ? 0.78 : 0.48)
                : (emp.Age >= 40 ? 0.15 : 0.30),

            // Tree 6: Kepuasan Lingkungan & Jarak Rumah
            emp.EnvironmentSatisfaction <= 2
                ? (emp.DistanceFromHome >= 15 ? 0.82 : 0.58)
                : (emp.DistanceFromHome >= 22 ? 0.46 : 0.17),

            // Tree 7: Kombinasi Lembur + Work-Life Balance + Gaji
            (emp.OverTime && emp.WorkLifeBalance <= 2 && emp.MonthlyIncome < 9000000)
                ? 0.94
                : (!emp.OverTime && emp.MonthlyIncome >= 14000000 ? 0.12 : 0.38),

            // Tree 8: Job Level & Tenure Stability
            emp.JobLevel == 1
                ? (emp.YearsAtCompany <= 3 ? 0.72 : 0.42)
                : (emp.JobLevel >= 4 ? 0.14 : 0.28),

            // Tree 9: Riwayat Pindah Perusahaan + Kepuasan Kerja
            emp.NumCompaniesWorked >= 4
                ? (emp.JobSatisfaction <= 2 ? 0.84 : 0.52)
                : (emp.JobSatisfaction == 4 ? 0.12 : 0.28),

            // Tree 10: Departemen Sales/Operations + OverTime
            (emp.Department == "Sales" || emp.Department == "Operations")
                ? (emp.OverTime ? 0.78 : 0.36)
                : (emp.OverTime ? 0.58 : 0.20),
        };

        var rawProbability = treeVotes.Average();
        var probability = Math.Clamp(rawProbability, 0.05, 0.96);
        var treesVotingTurnover = Math.Clamp((int)Math.Round(probability * 100), 1, 99);

        var riskLevel = probability >= highThreshold
            ? "high"
            : (probability >= mediumThreshold ? "medium" : "low");

        var topFactors = ComputeTopFactors(emp);
        var recommendations = BuildRecommendations(emp, riskLevel);

        var empIdPart = string.IsNullOrWhiteSpace(emp.Id) ? "SIM" : emp.Id;
        var timestampPart = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() % 100000;

        return new PredictionResultDto
        {
            Id = $"PRED-{empIdPart}-{timestampPart}",
            EmployeeId = string.IsNullOrWhiteSpace(emp.Id) || emp.Id.StartsWith("SIM-", StringComparison.OrdinalIgnoreCase)
                ? null
                : emp.Id,
            EmployeeName = string.IsNullOrWhiteSpace(emp.Name) ? "Kandidat Simulasi" : emp.Name.Trim(),
            Department = string.IsNullOrWhiteSpace(emp.Department) ? "Engineering" : emp.Department,
            Probability = Math.Round(probability, 4),
            TreesVotingTurnover = treesVotingTurnover,
            RiskLevel = riskLevel,
            TopFactors = topFactors,
            Recommendations = recommendations,
            Timestamp = DateTime.UtcNow,
            InputSnapshot = emp,
        };
    }

    private static double IncomeTreeVote(int monthlyIncome, int jobLevel)
    {
        var expectedBase = 5500000.0 + (jobLevel - 1) * 4500000.0;
        var ratio = monthlyIncome / expectedBase;
        if (ratio < 0.75) return 0.86;
        if (ratio < 0.95) return 0.54;
        if (ratio < 1.2) return 0.28;
        return 0.12;
    }

    private static List<RiskFactorDto> ComputeTopFactors(EmployeeDto emp)
    {
        var expectedBase = 5500000.0 + (emp.JobLevel - 1) * 4500000.0;
        var incomeRatio = emp.MonthlyIncome / expectedBase;
        var incomeImpact = Math.Clamp((1.0 - incomeRatio) * 0.65, -0.45, 0.55);

        var candidates = new List<RiskFactorDto>
        {
            new(
                "Status Lembur (OverTime)",
                emp.OverTime ? "Ya (Aktif)" : "Tidak",
                emp.OverTime ? 0.52 : -0.28,
                emp.OverTime
            ),
            new(
                "Pendapatan Bulanan",
                $"Rp {FormatMillions(emp.MonthlyIncome)}",
                Math.Round(incomeImpact, 3),
                incomeImpact > 0.05
            ),
            new(
                "Kepuasan Kerja",
                $"{emp.JobSatisfaction} / 4",
                Math.Round(Math.Clamp((2.6 - emp.JobSatisfaction) * 0.24, -0.38, 0.45), 3),
                emp.JobSatisfaction <= 2
            ),
            new(
                "Work-Life Balance",
                $"{emp.WorkLifeBalance} / 4",
                Math.Round(Math.Clamp((2.5 - emp.WorkLifeBalance) * 0.22, -0.32, 0.42), 3),
                emp.WorkLifeBalance <= 2
            ),
            new(
                "Masa Kerja",
                $"{emp.YearsAtCompany} tahun",
                emp.YearsAtCompany <= 2 ? 0.30 : (emp.YearsAtCompany >= 6 ? -0.30 : -0.08),
                emp.YearsAtCompany <= 2
            ),
            new(
                "Kepuasan Lingkungan",
                $"{emp.EnvironmentSatisfaction} / 4",
                Math.Round(Math.Clamp((2.5 - emp.EnvironmentSatisfaction) * 0.18, -0.28, 0.36), 3),
                emp.EnvironmentSatisfaction <= 2
            ),
            new(
                "Jarak ke Kantor",
                $"{emp.DistanceFromHome} km",
                emp.DistanceFromHome >= 18 ? 0.28 : (emp.DistanceFromHome <= 6 ? -0.15 : 0.05),
                emp.DistanceFromHome >= 15
            ),
            new(
                "Jeda Promosi Terakhir",
                $"{emp.YearsSinceLastPromotion} tahun",
                emp.YearsSinceLastPromotion >= 4 ? 0.27 : -0.10,
                emp.YearsSinceLastPromotion >= 4
            ),
        };

        return candidates
            .OrderByDescending(c => Math.Abs(c.ImpactScore))
            .Take(5)
            .ToList();
    }

    private static List<string> BuildRecommendations(EmployeeDto emp, string riskLevel)
    {
        var recs = new List<string>();

        if (emp.OverTime)
        {
            recs.Add("Redistribusi beban kerja dan batasi jam lembur berlebih untuk menekan kelelahan (burnout).");
        }

        var expectedBase = 5500000.0 + (emp.JobLevel - 1) * 4500000.0;
        if (emp.MonthlyIncome < expectedBase * 0.92)
        {
            recs.Add("Lakukan peninjauan kompensasi (salary benchmarking) atau skema insentif berbasis kinerja.");
        }

        if (emp.JobSatisfaction <= 2 || emp.EnvironmentSatisfaction <= 2)
        {
            recs.Add("Jadwalkan sesi 1-on-1 stay interview dengan manajer & HRBP untuk menggali hambatan kepuasan kerja.");
        }

        if (emp.WorkLifeBalance <= 2 || emp.DistanceFromHome >= 18)
        {
            recs.Add("Pertimbangkan kebijakan kerja hybrid/fleksibel (WFH 2 hari/minggu) untuk meringankan beban komuter.");
        }

        if (emp.YearsSinceLastPromotion >= 3)
        {
            recs.Add("Susun rencana pengembangan karier (Individual Development Plan) dan evaluasi kesiapan promosi.");
        }

        if (recs.Count == 0)
        {
            if (riskLevel == "low")
            {
                recs.Add("Pertahankan keterlibatan melalui program apresiasi berkala dan peluang mentoring lintas tim.");
                recs.Add("Lakukan check-in kepuasan triwulanan untuk menjaga stabilitas retensi tetap tinggi.");
            }
            else
            {
                recs.Add("Pantau beban proyek dan lakukan survei keterlibatan (pulse survey) dalam 30 hari ke depan.");
            }
        }

        return recs.Take(4).ToList();
    }

    private static string FormatMillions(int amount)
    {
        var jt = amount / 1000000.0;
        var text = Math.Abs(jt - Math.Round(jt)) < 0.01
            ? Math.Round(jt).ToString("0", CultureInfo.InvariantCulture)
            : jt.ToString("0.0", CultureInfo.InvariantCulture);
        return $"{text} jt";
    }
}
