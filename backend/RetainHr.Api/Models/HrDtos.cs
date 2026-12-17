namespace RetainHr.Api.Models;

public record LoginRequest(string Email, string Password);

public record LoginResponse(
    int Id,
    string Name,
    string Email,
    string Role
);

public class EmployeeDto
{
    public string Id { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty;
    public string Department { get; set; } = "Engineering";
    public int Age { get; set; } = 28;
    public int MonthlyIncome { get; set; } = 9000000;
    public bool OverTime { get; set; }
    public int JobSatisfaction { get; set; } = 3;
    public int EnvironmentSatisfaction { get; set; } = 3;
    public int WorkLifeBalance { get; set; } = 3;
    public int YearsAtCompany { get; set; } = 2;
    public int YearsSinceLastPromotion { get; set; } = 1;
    public int DistanceFromHome { get; set; } = 10;
    public int NumCompaniesWorked { get; set; } = 1;
    public int JobLevel { get; set; } = 2;
    public string EducationLevel { get; set; } = "S1";
    public string MaritalStatus { get; set; } = "Menikah";
    public string BusinessTravel { get; set; } = "travelRarely";
    public int PerformanceRating { get; set; } = 3;
}

public record RiskFactorDto(
    string FeatureName,
    string DisplayValue,
    double ImpactScore,
    bool IsRiskIncreasing
);

public class PredictionResultDto
{
    public string Id { get; set; } = string.Empty;
    public string? EmployeeId { get; set; }
    public string EmployeeName { get; set; } = string.Empty;
    public string Department { get; set; } = string.Empty;
    public double Probability { get; set; }
    public int TreesVotingTurnover { get; set; }
    public string RiskLevel { get; set; } = "low";
    public List<RiskFactorDto> TopFactors { get; set; } = [];
    public List<string> Recommendations { get; set; } = [];
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;
    public EmployeeDto InputSnapshot { get; set; } = new();
}

public class PredictRequest
{
    public EmployeeDto Employee { get; set; } = new();
    public bool SaveToHistory { get; set; } = false;
    public double? HighThreshold { get; set; }
    public double? MediumThreshold { get; set; }
}

public class AppSettingsDto
{
    public double HighRiskThreshold { get; set; } = 0.65;
    public double MediumRiskThreshold { get; set; } = 0.35;
}

public class MonthlyTrendDto
{
    public int Id { get; set; }
    public int MonthOrder { get; set; }
    public string MonthLabel { get; set; } = string.Empty;
    public double TurnoverRate { get; set; }
    public double RetentionRate { get; set; }
}

public class DepartmentDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
}

public class FeatureImportanceDto
{
    public string FeatureName { get; set; } = string.Empty;
    public double ImportancePercent { get; set; }
    public string Description { get; set; } = string.Empty;
}

public class ModelMetadataDto
{
    public string ModelName { get; set; } = "Random Forest Classifier";
    public string Version { get; set; } = "v2.1";
    public int NEstimators { get; set; } = 100;
    public int MaxDepth { get; set; } = 12;
    public string Criterion { get; set; } = "Gini Impurity";
    public string DatasetName { get; set; } = "IBM HR Attrition (Split 80/20)";
    public int TotalSamples { get; set; } = 1470;
    public double Accuracy { get; set; } = 89.5;
    public double PrecisionScore { get; set; } = 84.2;
    public double RecallScore { get; set; } = 81.6;
    public double F1Score { get; set; } = 82.9;
    public double RocAuc { get; set; } = 0.91;
    public int ConfusionTn { get; set; } = 238;
    public int ConfusionFp { get; set; } = 14;
    public int ConfusionFn { get; set; } = 17;
    public int ConfusionTp { get; set; } = 25;
}

public class DashboardAnalyticsDto
{
    public List<MonthlyTrendDto> MonthlyTrends { get; set; } = [];
    public ModelMetadataDto ModelMetadata { get; set; } = new();
    public List<FeatureImportanceDto> FeatureImportances { get; set; } = [];
    public AppSettingsDto Settings { get; set; } = new();
}
