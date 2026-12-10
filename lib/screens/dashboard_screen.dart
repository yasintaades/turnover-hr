import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../services/random_forest_simulator.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/kpi_card.dart';
import '../widgets/risk_badge.dart';
import '../widgets/section_header.dart';
import 'employee_detail_screen.dart';

/// Halaman Dashboard HR & Analytics Turnover Karyawan.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final theme = Theme.of(context);
    final evaluated = appState.evaluatedEmployees;

    final totalEmployees = evaluated.length;
    final highRiskItems = evaluated
        .where((e) => e.prediction.riskLevel == RiskLevel.high)
        .toList()
      ..sort((a, b) => b.prediction.probability.compareTo(a.prediction.probability));
    final mediumRiskCount = evaluated
        .where((e) => e.prediction.riskLevel == RiskLevel.medium)
        .length;
    final lowRiskCount = evaluated
        .where((e) => e.prediction.riskLevel == RiskLevel.low)
        .length;

    final avgTurnover = RandomForestService.averageProbability(
      evaluated.map((e) => e.prediction).toList(),
    );
    final retentionRate = (1.0 - avgTurnover).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.primaryNavy,
              child: Text(
                appState.hrAdminInitials,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${appState.hrAdminName.split(',').first}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    appState.hrAdminRole,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: appState.isDarkMode ? 'Mode Terang' : 'Mode Gelap',
            onPressed: appState.toggleTheme,
            icon: Icon(
              appState.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Notifikasi Risiko Tinggi',
            onPressed: () => _showAlertsSheet(context, highRiskItems),
            icon: Badge(
              isLabelVisible: highRiskItems.isNotEmpty,
              label: Text('${highRiskItems.length}'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => appState.syncWithBackend(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _HeroRetentionBanner(
              retentionRate: retentionRate,
              highRiskCount: highRiskItems.length,
              modelLabel:
                  'Random Forest ${appState.modelMetadata.version} • Akurasi ${AppFormatters.percentValue(appState.modelMetadata.accuracy)}',
              onSimulateTap: () => appState.setTabIndex(2),
            ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.08,
            children: [
              KpiCard(
                title: 'Total Karyawan',
                value: '$totalEmployees',
                subtitle: '${appState.departments.length} departemen aktif',
                icon: Icons.groups_rounded,
                accentColor: AppColors.primaryNavy,
                deltaText: 'PostgreSQL',
                deltaPositive: true,
                onTap: () => appState.navigateToEmployeesWithFilter(null),
              ),
              KpiCard(
                title: 'Tingkat Retensi',
                value: AppFormatters.percent(retentionRate),
                subtitle: 'Estimasi bertahan',
                icon: Icons.verified_rounded,
                accentColor: AppColors.riskLow,
                deltaText: appState.retentionDeltaLabel,
                deltaPositive: appState.isRetentionDeltaPositive,
                onTap: () => appState.navigateToEmployeesWithFilter(RiskLevel.low),
              ),
              KpiCard(
                title: 'Risiko Tinggi',
                value: '${highRiskItems.length} org',
                subtitle: 'Ketuk untuk filter',
                icon: Icons.warning_rounded,
                accentColor: AppColors.riskHigh,
                deltaText: 'Prioritas',
                deltaPositive: false,
                onTap: () =>
                    appState.navigateToEmployeesWithFilter(RiskLevel.high),
              ),
              KpiCard(
                title: 'Prediksi Turnover',
                value: AppFormatters.percent(avgTurnover),
                subtitle: 'Rata-rata ensemble RF',
                icon: Icons.analytics_rounded,
                accentColor: AppColors.accentIndigo,
                deltaText: '${appState.modelMetadata.nEstimators} Trees',
                deltaPositive: true,
                onTap: () => appState.setTabIndex(3),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _TurnoverTrendCard(trends: appState.monthlyTrends),
          const SizedBox(height: 16),
          _RiskDistributionCard(
            lowCount: lowRiskCount,
            mediumCount: mediumRiskCount,
            highCount: highRiskItems.length,
            totalCount: totalEmployees,
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Karyawan Prioritas Retensi',
            subtitle: 'Skor risiko turnover tertinggi saat ini',
            actionLabel: 'Lihat Semua',
            onActionTap: () =>
                appState.navigateToEmployeesWithFilter(RiskLevel.high),
          ),
          const SizedBox(height: 10),
          ...highRiskItems.take(3).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _PriorityEmployeeTile(
                    employee: item.employee,
                    prediction: item.prediction,
                  ),
                ),
              ),
          if (highRiskItems.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Tidak ada karyawan pada kategori Risiko Tinggi dengan ambang batas saat ini.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Catatan Retensi HR (Cloud Firestore)',
            subtitle: 'Output data real-time dari koleksi retention_logs Firebase',
            actionLabel: '+ Tambah',
            onActionTap: () => _showAddRetentionLogDialog(context, appState),
          ),
          const SizedBox(height: 10),
          if (appState.retentionLogs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  appState.isFirebaseReady
                      ? 'Belum ada catatan retensi di Cloud Firestore. Tekan "+ Tambah" untuk menyimpan & menampilkan output data.'
                      : 'Aktifkan konfigurasi Firebase (flutterfire configure) untuk melihat output real-time Cloud Firestore.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...appState.retentionLogs.take(5).map(
                  (log) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              AppColors.accentIndigo.withValues(alpha: 0.14),
                          child: const Icon(
                            Icons.cloud_done_outlined,
                            color: AppColors.accentIndigo,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          '${log.employeeName} • ${log.actionType}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${log.note}\n${log.department} • ${log.createdBy} • ${AppFormatters.dateTimeShort(log.createdAt)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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

  Future<void> _showAddRetentionLogDialog(
    BuildContext context,
    AppState appState,
  ) async {
    final empController = TextEditingController();
    final deptController = TextEditingController(
      text: appState.departments.isNotEmpty
          ? appState.departments.first
          : 'Engineering',
    );
    final noteController = TextEditingController();
    var actionType = 'Stay Interview';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Tambah Catatan Retensi (Firestore)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: empController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Karyawan',
                    hintText: 'Contoh: Dimas Pratama',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deptController,
                  decoration: const InputDecoration(labelText: 'Departemen'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: actionType,
                  decoration: const InputDecoration(labelText: 'Tindakan HR'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Stay Interview',
                      child: Text('Stay Interview'),
                    ),
                    DropdownMenuItem(
                      value: 'Evaluasi Lembur',
                      child: Text('Evaluasi Lembur'),
                    ),
                    DropdownMenuItem(
                      value: 'Review Kompensasi',
                      child: Text('Review Kompensasi'),
                    ),
                    DropdownMenuItem(
                      value: 'Opsi Kerja Hybrid',
                      child: Text('Opsi Kerja Hybrid'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => actionType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Tindak Lanjut',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                if (empController.text.trim().isEmpty ||
                    noteController.text.trim().isEmpty) {
                  return;
                }
                Navigator.of(ctx).pop();
                final error = await appState.addRetentionLog(
                  employeeName: empController.text.trim(),
                  department: deptController.text.trim(),
                  actionType: actionType,
                  note: noteController.text.trim(),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      error ??
                          'Catatan tersimpan ke Cloud Firestore dan tampil real-time!',
                    ),
                  ),
                );
              },
              child: const Text('Simpan ke Firestore'),
            ),
          ],
        ),
      ),
    );
    empController.dispose();
    deptController.dispose();
    noteController.dispose();
  }

  void _showAlertsSheet(
    BuildContext context,
    List<({Employee employee, PredictionResult prediction})> highRiskItems,
  ) {
    final theme = Theme.of(context);
    final appState = AppStateScope.of(context);
    final fbNotifs = appState.firebaseNotifications;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Notifikasi Firebase & Risiko',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final err =
                              await appState.sendTurnoverAlertNotification(
                            title: 'Ringkasan Peringatan Turnover HR',
                            body:
                                'Terdapat ${highRiskItems.length} karyawan berisiko tinggi yang perlu ditindaklanjuti.',
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ??
                                    'Notifikasi & antrean email berhasil dikirim ke Firebase!',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.notifications_active_outlined,
                            size: 18),
                        label: const Text('Kirim Alert'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${fbNotifs.length} notifikasi Firestore • ${highRiskItems.length} karyawan risiko tinggi.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (fbNotifs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Output Notifikasi Firebase (Firestore/FCM)',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...fbNotifs.take(4).map(
                          (n) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.accentIndigo
                                  .withValues(alpha: 0.14),
                              child: const Icon(
                                Icons.mark_email_unread_outlined,
                                color: AppColors.accentIndigo,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              n.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${n.body}\n${AppFormatters.dateTimeShort(n.createdAt)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                    const Divider(),
                  ],
                  const SizedBox(height: 8),
                  if (highRiskItems.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child:
                          Text('Semua karyawan berada dalam batas risiko aman.'),
                    )
                  else
                    ...highRiskItems.take(4).map(
                          (item) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.riskHigh.withValues(
                                alpha: 0.14,
                              ),
                              child: Text(
                                item.employee.initials,
                                style: const TextStyle(
                                  color: AppColors.riskHigh,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(item.employee.name),
                            subtitle: Text(
                              '${item.employee.role} • ${item.employee.department}',
                            ),
                            trailing: RiskBadge(
                              riskLevel: item.prediction.riskLevel,
                              probability: item.prediction.probability,
                              compact: true,
                            ),
                            onTap: () {
                              Navigator.of(ctx).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EmployeeDetailScreen(
                                    employee: item.employee,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroRetentionBanner extends StatelessWidget {
  const _HeroRetentionBanner({
    required this.retentionRate,
    required this.highRiskCount,
    required this.modelLabel,
    required this.onSimulateTap,
  });

  final double retentionRate;
  final int highRiskCount;
  final String modelLabel;
  final VoidCallback onSimulateTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F172A),
            AppColors.primaryNavy,
            AppColors.accentIndigo,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.psychology_rounded,
                        size: 14,
                        color: Color(0xFF99F6E4),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          modelLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Indeks Retensi Perusahaan',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppFormatters.percent(retentionRate),
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$highRiskCount karyawan terdeteksi berisiko tinggi pindah',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: onSimulateTap,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryNavy,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
                icon: const Icon(Icons.auto_graph_rounded, size: 18),
                label: const Text('Prediksi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TurnoverTrendCard extends StatelessWidget {
  const _TurnoverTrendCard({required this.trends});

  final List<MonthlyTurnoverPoint> trends;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tren Retensi vs Turnover',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Persentase 6 bulan terakhir',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _LegendDot(color: AppColors.riskLow, label: 'Retensi'),
                const SizedBox(width: 10),
                _LegendDot(color: AppColors.riskHigh, label: 'Turnover'),
              ],
            ),
            const SizedBox(height: 18),
            if (trends.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'Belum ada data tren bulanan di database.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                height: 195,
                child: LineChart(
                LineChartData(
                  minY: 0,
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
                        reservedSize: 38,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '${value.toInt()}%',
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
                        interval: 1,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= trends.length) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              trends[idx].monthLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppColors.primaryNavy,
                      getTooltipItems: (spots) {
                        return spots.map((spot) {
                          final isRetention = spot.barIndex == 0;
                          return LineTooltipItem(
                            '${isRetention ? "Retensi" : "Turnover"}: ${spot.y.toStringAsFixed(1)}%',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (int i = 0; i < trends.length; i++)
                          FlSpot(i.toDouble(), trends[i].retentionRate),
                      ],
                      isCurved: true,
                      color: AppColors.riskLow,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.riskLow.withValues(alpha: 0.14),
                      ),
                    ),
                    LineChartBarData(
                      spots: [
                        for (int i = 0; i < trends.length; i++)
                          FlSpot(i.toDouble(), trends[i].turnoverRate),
                      ],
                      isCurved: true,
                      color: AppColors.riskHigh,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.riskHigh.withValues(alpha: 0.12),
                      ),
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

class _RiskDistributionCard extends StatelessWidget {
  const _RiskDistributionCard({
    required this.lowCount,
    required this.mediumCount,
    required this.highCount,
    required this.totalCount,
  });

  final int lowCount;
  final int mediumCount;
  final int highCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeTotal = totalCount == 0 ? 1 : totalCount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Distribusi Risiko Karyawan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Klasifikasi Random Forest berdasarkan ambang aktif',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 34,
                      sections: [
                        PieChartSectionData(
                          value: lowCount.toDouble(),
                          color: AppColors.riskLow,
                          title: '$lowCount',
                          radius: 28,
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        PieChartSectionData(
                          value: mediumCount.toDouble(),
                          color: AppColors.riskMedium,
                          title: '$mediumCount',
                          radius: 28,
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        PieChartSectionData(
                          value: highCount.toDouble(),
                          color: AppColors.riskHigh,
                          title: '$highCount',
                          radius: 28,
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      _DistributionRow(
                        label: 'Risiko Rendah',
                        count: lowCount,
                        percent: lowCount / safeTotal,
                        color: AppColors.riskLow,
                      ),
                      const SizedBox(height: 10),
                      _DistributionRow(
                        label: 'Risiko Sedang',
                        count: mediumCount,
                        percent: mediumCount / safeTotal,
                        color: AppColors.riskMedium,
                      ),
                      const SizedBox(height: 10),
                      _DistributionRow(
                        label: 'Risiko Tinggi',
                        count: highCount,
                        percent: highCount / safeTotal,
                        color: AppColors.riskHigh,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DistributionRow extends StatelessWidget {
  const _DistributionRow({
    required this.label,
    required this.count,
    required this.percent,
    required this.color,
  });

  final String label;
  final int count;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$count (${(percent * 100).round()}%)',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: percent.clamp(0.0, 1.0),
            minHeight: 6,
            color: color,
            backgroundColor: color.withValues(alpha: 0.16),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _PriorityEmployeeTile extends StatelessWidget {
  const _PriorityEmployeeTile({
    required this.employee,
    required this.prediction,
  });

  final Employee employee;
  final PredictionResult prediction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final riskColor = AppColors.riskColor(prediction.riskLevel);
    final topDriver = prediction.topFactors.isNotEmpty
        ? prediction.topFactors.first.featureName
        : '-';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EmployeeDetailScreen(employee: employee),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: riskColor.withValues(alpha: 0.14),
                  border: Border.all(color: riskColor, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  employee.initials,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: riskColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${employee.role} • ${employee.department}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pemicu utama: $topDriver',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: riskColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  RiskBadge(
                    riskLevel: prediction.riskLevel,
                    probability: prediction.probability,
                    compact: true,
                  ),
                  const SizedBox(height: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
