import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/risk_badge.dart';

/// Layar analitik & transparansi model Random Forest (Metrik, Feature Importance,
/// Confusion Matrix, Risiko Departemen, dan Riwayat Prediksi).
class ModelInsightsScreen extends StatelessWidget {
  const ModelInsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final theme = Theme.of(context);
    final deptStats = appState.departmentRiskStats;
    final history = appState.predictionHistory;
    final meta = appState.modelMetadata;
    final importances = appState.featureImportances;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analitik Model Random Forest'),
      ),
      body: RefreshIndicator(
        onRefresh: () => appState.syncWithBackend(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
          // Spesifikasi Model
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryNavy.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.psychology_rounded,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${meta.modelName} ${meta.version}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Dataset ${meta.datasetName} (${meta.totalSamples} sampel)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SpecPill(label: '${meta.nEstimators} Decision Trees'),
                      _SpecPill(label: 'Max Depth: ${meta.maxDepth}'),
                      _SpecPill(label: 'Criterion: ${meta.criterion}'),
                      _SpecPill(
                        label:
                            'ROC-AUC: ${meta.rocAuc.toStringAsFixed(2).replaceAll('.', ',')}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Grid 4 Metrik Evaluasi
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.75,
            children: [
              _MetricTile(
                label: 'Akurasi (Accuracy)',
                value: AppFormatters.percentValue(meta.accuracy),
                color: AppColors.primaryNavy,
              ),
              _MetricTile(
                label: 'Precision',
                value: AppFormatters.percentValue(meta.precisionScore),
                color: AppColors.accentIndigo,
              ),
              _MetricTile(
                label: 'Recall (Sensitivity)',
                value: AppFormatters.percentValue(meta.recallScore),
                color: AppColors.accentTeal,
              ),
              _MetricTile(
                label: 'F1-Score',
                value: AppFormatters.percentValue(meta.f1Score),
                color: AppColors.riskLow,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Feature Importance
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Feature Importance (Top ${importances.length} Fitur)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bobot kontribusi fitur dalam memisahkan kelas turnover vs bertahan',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...importances.map((item) {
                    final ratio = (item.importancePercent / 25.0).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.featureName,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                AppFormatters.percentValue(
                                  item.importancePercent,
                                ),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 8,
                              color: AppColors.accentIndigo,
                              backgroundColor:
                                  AppColors.accentIndigo.withValues(alpha: 0.14),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.description,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Confusion Matrix 2x2
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Confusion Matrix (Data Uji: ${meta.testSampleCount} Sampel)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Perbandingan prediksi model terhadap data aktual karyawan',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _MatrixCell(
                          title: 'True Negative (TN)',
                          count: meta.confusionTn,
                          subtitle: 'Aktual Bertahan\nPrediksi Bertahan',
                          color: AppColors.riskLow,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MatrixCell(
                          title: 'False Positive (FP)',
                          count: meta.confusionFp,
                          subtitle: 'Aktual Bertahan\nPrediksi Turnover',
                          color: AppColors.riskMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MatrixCell(
                          title: 'False Negative (FN)',
                          count: meta.confusionFn,
                          subtitle: 'Aktual Turnover\nPrediksi Bertahan',
                          color: AppColors.riskHigh,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MatrixCell(
                          title: 'True Positive (TP)',
                          count: meta.confusionTp,
                          subtitle: 'Aktual Turnover\nPrediksi Turnover',
                          color: AppColors.accentIndigo,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Bar Chart Risiko Departemen
          _DepartmentRiskChartCard(stats: deptStats),
          const SizedBox(height: 16),

          // Riwayat Prediksi Terbaru
          Text(
            'Riwayat Prediksi Terbaru',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Catatan hasil simulasi & evaluasi Random Forest yang tersimpan',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          ...history.take(6).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.riskColor(item.riskLevel)
                            .withValues(alpha: 0.14),
                        child: Icon(
                          Icons.history_edu_rounded,
                          color: AppColors.riskColor(item.riskLevel),
                        ),
                      ),
                      title: Text(
                        item.employeeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${item.department} • ${item.treesVotingTurnover}/100 trees • ${AppFormatters.dateTimeShort(item.timestamp)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: RiskBadge(
                        riskLevel: item.riskLevel,
                        probability: item.probability,
                        compact: true,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
      ),
    );
  }
}

class _SpecPill extends StatelessWidget {
  const _SpecPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatrixCell extends StatelessWidget {
  const _MatrixCell({
    required this.title,
    required this.count,
    required this.subtitle,
    required this.color,
  });

  final String title;
  final int count;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$count',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartmentRiskChartCard extends StatelessWidget {
  const _DepartmentRiskChartCard({required this.stats});

  final List<DepartmentRiskStat> stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rata-Rata Risiko Turnover per Departemen',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Agregasi skor probabilitas seluruh karyawan aktif',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  maxY: 100,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: theme.colorScheme.outline.withValues(alpha: 0.45),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 25,
                        reservedSize: 36,
                        getTitlesWidget: (val, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '${val.toInt()}%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= stats.length) {
                            return const SizedBox.shrink();
                          }
                          final shortName = stats[idx].department.length > 5
                              ? stats[idx].department.substring(0, 4)
                              : stats[idx].department;
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              shortName,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppColors.primaryNavy,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final stat = stats[group.x];
                        return BarTooltipItem(
                          '${stat.department}\nRisiko: ${rod.toY.toStringAsFixed(1)}%\nRisiko Tinggi: ${stat.highRiskCount} org',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: [
                    for (int i = 0; i < stats.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: (stats[i].avgTurnoverRisk * 100)
                                .clamp(0.0, 100.0),
                            width: 22,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            color: stats[i].avgTurnoverRisk >= 0.55
                                ? AppColors.riskHigh
                                : (stats[i].avgTurnoverRisk >= 0.35
                                    ? AppColors.riskMedium
                                    : AppColors.riskLow),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
