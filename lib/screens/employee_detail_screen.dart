import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/risk_badge.dart';
import '../widgets/risk_gauge.dart';

/// Halaman detail profil karyawan beserta analisis risiko Random Forest & rekomendasi retensi.
class EmployeeDetailScreen extends StatelessWidget {
  const EmployeeDetailScreen({super.key, required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final theme = Theme.of(context);
    final prediction = appState.predictForEmployee(employee);
    final riskColor = AppColors.riskColor(prediction.riskLevel);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Karyawan'),
        actions: [
          TextButton.icon(
            onPressed: () {
              appState.openWhatIfSimulation(employee);
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('What-If'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Header Profil & Risk Gauge
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: riskColor.withValues(alpha: 0.14),
                        child: Text(
                          employee.initials,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: riskColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              employee.name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${employee.role} • ${employee.department}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                RiskBadge(
                                  riskLevel: prediction.riskLevel,
                                  compact: true,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  employee.id,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      RiskGauge(
                        probability: prediction.probability,
                        riskLevel: prediction.riskLevel,
                        size: 124,
                        strokeWidth: 11,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Voting Ensemble Random Forest',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${prediction.treesVotingTurnover} dari 100 Decision Trees memprediksi potensi turnover.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.riskLow.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.shield_outlined,
                                    size: 16,
                                    color: AppColors.riskLow,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Retensi: ${AppFormatters.percent(prediction.retentionProbability)}',
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: AppColors.riskLow,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Faktor Pendorong Risiko
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Faktor Utama Pendorong Risiko',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kontribusi fitur IBM HR terhadap skor prediksi karyawan ini',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...prediction.topFactors.map((factor) {
                    final color = factor.isRiskIncreasing
                        ? AppColors.riskHigh
                        : AppColors.riskLow;
                    final magnitude = factor.impactScore.abs().clamp(0.08, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                factor.isRiskIncreasing
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 15,
                                color: color,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  factor.featureName,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                factor.displayValue,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: magnitude,
                              minHeight: 7,
                              color: color,
                              backgroundColor: color.withValues(alpha: 0.14),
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
          const SizedBox(height: 14),

          // Rekomendasi Strategi Retensi
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: AppColors.accentIndigo,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rekomendasi Strategi Retensi HR',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...prediction.recommendations.map(
                    (rec) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.accentIndigo.withValues(
                                alpha: 0.12,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: AppColors.accentIndigo,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              rec,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Profil Atribut IBM HR Lengkap
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Atribut Karyawan (Dataset IBM HR)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.35,
                    children: [
                      _AttributeBox(
                        label: 'Gaji Bulanan',
                        value: AppFormatters.rupiah(employee.monthlyIncome),
                      ),
                      _AttributeBox(
                        label: 'Status Lembur',
                        value: employee.overTime ? 'Ya (Aktif)' : 'Tidak',
                      ),
                      _AttributeBox(
                        label: 'Usia / Pendidikan',
                        value: '${employee.age} thn • ${employee.educationLevel}',
                      ),
                      _AttributeBox(
                        label: 'Level Jabatan',
                        value: 'Level ${employee.jobLevel} / 5',
                      ),
                      _AttributeBox(
                        label: 'Kepuasan Kerja',
                        value: '${employee.jobSatisfaction} / 4',
                      ),
                      _AttributeBox(
                        label: 'Kepuasan Lingkungan',
                        value: '${employee.environmentSatisfaction} / 4',
                      ),
                      _AttributeBox(
                        label: 'Work-Life Balance',
                        value: '${employee.workLifeBalance} / 4',
                      ),
                      _AttributeBox(
                        label: 'Masa Kerja',
                        value: '${employee.yearsAtCompany} tahun',
                      ),
                      _AttributeBox(
                        label: 'Jarak ke Kantor',
                        value: '${employee.distanceFromHome} km',
                      ),
                      _AttributeBox(
                        label: 'Perjalanan Dinas',
                        value: employee.businessTravel.label,
                      ),
                      _AttributeBox(
                        label: 'Jeda Promosi',
                        value: '${employee.yearsSinceLastPromotion} tahun',
                      ),
                      _AttributeBox(
                        label: 'Status Pernikahan',
                        value: employee.maritalStatus,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () {
              appState.openWhatIfSimulation(employee);
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.auto_graph_rounded),
            label: const Text('Simulasikan Skenario What-If'),
          ),
        ],
      ),
    );
  }
}

class _AttributeBox extends StatelessWidget {
  const _AttributeBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.outline.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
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
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
