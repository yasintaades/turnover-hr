using Dapper;
using Microsoft.AspNetCore.Mvc;
using RetainHr.Api.Data;
using RetainHr.Api.Models;

namespace RetainHr.Api.Controllers;

[ApiController]
[Route("api/v1/[controller]")]
public class AnalyticsController(DbConnectionFactory dbFactory) : ControllerBase
{
    [HttpGet("dashboard")]
    public async Task<ActionResult<DashboardAnalyticsDto>> GetDashboardAnalytics()
    {
        await using var conn = dbFactory.CreateConnection();

        var trends = (await conn.QueryAsync<MonthlyTrendDto>("""
            SELECT
                id AS Id,
                month_order AS MonthOrder,
                month_label AS MonthLabel,
                turnover_rate AS TurnoverRate,
                retention_rate AS RetentionRate
            FROM monthly_turnover_trends
            ORDER BY month_order ASC;
            """)).ToList();

        var metadata = await conn.QueryFirstOrDefaultAsync<ModelMetadataDto>("""
            SELECT
                model_name AS ModelName,
                version AS Version,
                n_estimators AS NEstimators,
                max_depth AS MaxDepth,
                criterion AS Criterion,
                dataset_name AS DatasetName,
                total_samples AS TotalSamples,
                accuracy AS Accuracy,
                precision_score AS PrecisionScore,
                recall_score AS RecallScore,
                f1_score AS F1Score,
                roc_auc AS RocAuc,
                confusion_tn AS ConfusionTn,
                confusion_fp AS ConfusionFp,
                confusion_fn AS ConfusionFn,
                confusion_tp AS ConfusionTp
            FROM model_metadata
            WHERE id = 1;
            """) ?? new ModelMetadataDto();

        var importances = (await conn.QueryAsync<FeatureImportanceDto>("""
            SELECT feature_name AS FeatureName, importance_percent AS ImportancePercent, description AS Description
            FROM model_feature_importances
            ORDER BY rank_order ASC;
            """)).ToList();

        var settings = await conn.QueryFirstOrDefaultAsync<AppSettingsDto>("""
            SELECT high_risk_threshold AS HighRiskThreshold, medium_risk_threshold AS MediumRiskThreshold
            FROM app_settings
            WHERE id = 1;
            """) ?? new AppSettingsDto();

        return Ok(new DashboardAnalyticsDto
        {
            MonthlyTrends = trends,
            ModelMetadata = metadata,
            FeatureImportances = importances,
            Settings = settings,
        });
    }
}
