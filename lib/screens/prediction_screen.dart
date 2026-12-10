import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/risk_badge.dart';
import '../widgets/risk_gauge.dart';

/// Layar Form Prediksi & Simulasi What-If Turnover menggunakan Random Forest.
class PredictionScreen extends StatefulWidget {
  const PredictionScreen({super.key});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  final _nameController = TextEditingController();
  final _scrollController = ScrollController();

  String _department = 'Engineering';
  int _jobLevel = 2;
  int _age = 28;
  double _monthlyIncomeJt = 9.0; // Dalam juta rupiah
  bool _overTime = true;
  BusinessTravel _businessTravel = BusinessTravel.travelRarely;
  int _distanceFromHome = 14;
  int _jobSatisfaction = 2;
  int _environmentSatisfaction = 2;
  int _workLifeBalance = 2;
  int _yearsAtCompany = 2;
  int _yearsSinceLastPromotion = 2;
  int _numCompaniesWorked = 2;

  int _lastAppliedPrefillVersion = -1;
  String? _prefillSourceName;
  PredictionResult? _latestResult;
  bool _savedCurrentResult = false;
  bool _isPredicting = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    if (appState.simulationVersion != _lastAppliedPrefillVersion) {
      _lastAppliedPrefillVersion = appState.simulationVersion;
      final prefill = appState.simulationPrefill;
      if (prefill != null) {
        _applyEmployeePrefill(prefill);
      }
    }
  }

  void _applyEmployeePrefill(Employee emp) {
    _prefillSourceName = emp.name;
    _nameController.text = emp.name;
    _department = emp.department;
    _jobLevel = emp.jobLevel.clamp(1, 5);
    _age = emp.age.clamp(20, 60);
    _monthlyIncomeJt =
        (emp.monthlyIncome / 1000000.0).clamp(4.0, 35.0);
    _overTime = emp.overTime;
    _businessTravel = emp.businessTravel;
    _distanceFromHome = emp.distanceFromHome.clamp(1, 30);
    _jobSatisfaction = emp.jobSatisfaction.clamp(1, 4);
    _environmentSatisfaction = emp.environmentSatisfaction.clamp(1, 4);
    _workLifeBalance = emp.workLifeBalance.clamp(1, 4);
    _yearsAtCompany = emp.yearsAtCompany.clamp(0, 20);
    _yearsSinceLastPromotion = emp.yearsSinceLastPromotion.clamp(0, 10);
    _numCompaniesWorked = emp.numCompaniesWorked.clamp(0, 9);
    _latestResult = null;
    _savedCurrentResult = false;
  }

  void _resetForm(AppState appState) {
    appState.clearSimulationPrefill();
    _lastAppliedPrefillVersion = appState.simulationVersion;
    setState(() {
      _prefillSourceName = null;
      _nameController.clear();
      _department = 'Engineering';
      _jobLevel = 2;
      _age = 28;
      _monthlyIncomeJt = 9.0;
      _overTime = false;
      _businessTravel = BusinessTravel.travelRarely;
      _distanceFromHome = 10;
      _jobSatisfaction = 3;
      _environmentSatisfaction = 3;
      _workLifeBalance = 3;
      _yearsAtCompany = 3;
      _yearsSinceLastPromotion = 1;
      _numCompaniesWorked = 1;
      _latestResult = null;
      _savedCurrentResult = false;
    });
  }

  Future<void> _runPrediction(AppState appState) async {
    setState(() => _isPredicting = true);
    final candidate = Employee(
      id: 'SIM-${DateTime.now().millisecondsSinceEpoch % 10000}',
      name: _nameController.text.trim().isEmpty
          ? 'Kandidat Simulasi'
          : _nameController.text.trim(),
      role: 'Simulasi Level $_jobLevel',
      department: _department,
      age: _age,
      monthlyIncome: (_monthlyIncomeJt * 1000000).round(),
      overTime: _overTime,
      jobSatisfaction: _jobSatisfaction,
      environmentSatisfaction: _environmentSatisfaction,
      workLifeBalance: _workLifeBalance,
      yearsAtCompany: _yearsAtCompany,
      yearsSinceLastPromotion: _yearsSinceLastPromotion,
      distanceFromHome: _distanceFromHome,
      numCompaniesWorked: _numCompaniesWorked,
      jobLevel: _jobLevel,
      educationLevel: 'S1',
      maritalStatus: 'Menikah',
      businessTravel: _businessTravel,
      performanceRating: 3,
    );

    try {
      final result = await appState.predictTurnoverAsync(candidate);
      if (!mounted) return;
      setState(() {
        _latestResult = result;
        _savedCurrentResult = false;
        _isPredicting = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPredicting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal terhubung ke backend .NET API untuk menghitung prediksi.',
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prediksi Random Forest'),
        actions: [
          TextButton.icon(
            onPressed: () => _resetForm(appState),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reset'),
          ),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          if (_prefillSourceName != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentIndigo.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.accentIndigo.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    color: AppColors.accentIndigo,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Mode Simulasi What-If: $_prefillSourceName. Ubah parameter di bawah untuk melihat dampak pada risiko turnover.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Kartu 1: Profil & Jabatan
          _FormSectionCard(
            title: '1. Profil & Jabatan',
            icon: Icons.badge_outlined,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Karyawan / Skenario (Opsional)',
                  hintText: 'Contoh: Dimas Pratama (Tanpa Lembur)',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 14),
              Builder(
                builder: (context) {
                  final availableDepts = appState.departments.isNotEmpty
                      ? appState.departments
                      : <String>[_department];
                  final selectedDept = availableDepts.contains(_department)
                      ? _department
                      : availableDepts.first;
                  return DropdownButtonFormField<String>(
                    initialValue: selectedDept,
                    decoration: const InputDecoration(
                      labelText: 'Departemen',
                      prefixIcon: Icon(Icons.apartment_rounded),
                    ),
                    items: availableDepts
                        .map(
                          (dept) => DropdownMenuItem(
                            value: dept,
                            child: Text(dept),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _department = val);
                    },
                  );
                },
              ),
              const SizedBox(height: 14),
              _LabeledSlider(
                label: 'Level Jabatan',
                valueText: 'Level $_jobLevel / 5',
                value: _jobLevel.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                onChanged: (v) => setState(() => _jobLevel = v.round()),
              ),
              _LabeledSlider(
                label: 'Usia Karyawan',
                valueText: '$_age tahun',
                value: _age.toDouble(),
                min: 20,
                max: 60,
                divisions: 40,
                onChanged: (v) => setState(() => _age = v.round()),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Kartu 2: Kompensasi & Beban Kerja
          _FormSectionCard(
            title: '2. Kompensasi & Beban Kerja',
            icon: Icons.work_outline_rounded,
            children: [
              _LabeledSlider(
                label: 'Pendapatan Bulanan',
                valueText: AppFormatters.rupiah(
                  (_monthlyIncomeJt * 1000000).round(),
                ),
                value: _monthlyIncomeJt,
                min: 4,
                max: 35,
                divisions: 62,
                onChanged: (v) => setState(() => _monthlyIncomeJt = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Status Lembur (OverTime)'),
                subtitle: Text(
                  _overTime
                      ? 'Aktif lembur — faktor risiko tertinggi di Random Forest'
                      : 'Tidak lembur rutin',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                value: _overTime,
                onChanged: (v) => setState(() => _overTime = v),
              ),
              const SizedBox(height: 8),
              Text(
                'Frekuensi Perjalanan Dinas',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BusinessTravel.values.map((bt) {
                  return ChoiceChip(
                    label: Text(bt.label),
                    selected: _businessTravel == bt,
                    onSelected: (_) => setState(() => _businessTravel = bt),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              _LabeledSlider(
                label: 'Jarak Rumah ke Kantor',
                valueText: '$_distanceFromHome km',
                value: _distanceFromHome.toDouble(),
                min: 1,
                max: 30,
                divisions: 29,
                onChanged: (v) => setState(() => _distanceFromHome = v.round()),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Kartu 3: Kepuasan & Riwayat Kerja
          _FormSectionCard(
            title: '3. Kepuasan & Riwayat Kerja',
            icon: Icons.sentiment_satisfied_alt_outlined,
            children: [
              _ScaleSelector(
                label: 'Kepuasan Kerja (JobSatisfaction)',
                value: _jobSatisfaction,
                onChanged: (v) => setState(() => _jobSatisfaction = v),
              ),
              const SizedBox(height: 12),
              _ScaleSelector(
                label: 'Kepuasan Lingkungan Kerja',
                value: _environmentSatisfaction,
                onChanged: (v) => setState(() => _environmentSatisfaction = v),
              ),
              const SizedBox(height: 12),
              _ScaleSelector(
                label: 'Work-Life Balance',
                value: _workLifeBalance,
                onChanged: (v) => setState(() => _workLifeBalance = v),
              ),
              const SizedBox(height: 14),
              _LabeledSlider(
                label: 'Masa Kerja di Perusahaan',
                valueText: '$_yearsAtCompany tahun',
                value: _yearsAtCompany.toDouble(),
                min: 0,
                max: 20,
                divisions: 20,
                onChanged: (v) => setState(() => _yearsAtCompany = v.round()),
              ),
              _LabeledSlider(
                label: 'Tahun Sejak Promosi Terakhir',
                valueText: '$_yearsSinceLastPromotion tahun',
                value: _yearsSinceLastPromotion.toDouble(),
                min: 0,
                max: 10,
                divisions: 10,
                onChanged: (v) =>
                    setState(() => _yearsSinceLastPromotion = v.round()),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jumlah Perusahaan Sebelumnya',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _numCompaniesWorked > 0
                        ? () => setState(() => _numCompaniesWorked--)
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '$_numCompaniesWorked',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _numCompaniesWorked < 9
                        ? () => setState(() => _numCompaniesWorked++)
                        : null,
                    icon: const Icon(Icons.add_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _isPredicting ? null : () => _runPrediction(appState),
            icon: _isPredicting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.psychology_rounded),
            label: Text(
              _isPredicting
                  ? 'Menghitung Prediksi...'
                  : 'Hitung Prediksi Random Forest',
            ),
          ),

          if (_latestResult != null) ...[
            const SizedBox(height: 18),
            _PredictionResultCard(
              result: _latestResult!,
              isSaved: _savedCurrentResult,
              onSave: _isSaving
                  ? null
                  : () async {
                      setState(() => _isSaving = true);
                      try {
                        await appState.savePredictionAsync(_latestResult!);
                        if (!context.mounted) return;
                        setState(() {
                          _savedCurrentResult = true;
                          _isSaving = false;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Hasil prediksi tersimpan ke PostgreSQL (turnover_employee).',
                            ),
                          ),
                        );
                      } catch (_) {
                        if (!context.mounted) return;
                        setState(() => _isSaving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Gagal menyimpan prediksi ke PostgreSQL. Cek koneksi .NET API.',
                            ),
                          ),
                        );
                      }
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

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
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueText,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _ScaleSelector extends StatelessWidget {
  const _ScaleSelector({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  static const _labels = <int, String>{
    1: '1 (Rendah)',
    2: '2 (Cukup)',
    3: '3 (Baik)',
    4: '4 (Tinggi)',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _labels.entries.map((entry) {
            return ChoiceChip(
              label: Text(entry.value),
              selected: value == entry.key,
              onSelected: (_) => onChanged(entry.key),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _PredictionResultCard extends StatelessWidget {
  const _PredictionResultCard({
    required this.result,
    required this.isSaved,
    required this.onSave,
  });

  final PredictionResult result;
  final bool isSaved;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final riskColor = AppColors.riskColor(result.riskLevel);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: riskColor.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                        'Hasil Klasifikasi Random Forest',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${result.employeeName} • ${result.department}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                RiskBadge(riskLevel: result.riskLevel),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                RiskGauge(
                  probability: result.probability,
                  riskLevel: result.riskLevel,
                  size: 120,
                  strokeWidth: 11,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${result.treesVotingTurnover} / 100 Decision Trees',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: riskColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'memilih kelas Turnover. ${result.riskLevel.description}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Probabilitas Retensi: ${AppFormatters.percent(result.retentionProbability)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.riskLow,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Faktor Dominan Prediksi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ...result.topFactors.take(4).map((f) {
              final c =
                  f.isRiskIncreasing ? AppColors.riskHigh : AppColors.riskLow;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(
                      f.isRiskIncreasing
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: 15,
                      color: c,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        f.featureName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      f.displayValue,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: c,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
            Text(
              'Rekomendasi Aksi Retensi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            ...result.recommendations.map(
              (rec) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Text(rec, style: theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isSaved ? null : onSave,
                icon: Icon(
                  isSaved ? Icons.check_circle_rounded : Icons.bookmark_add_outlined,
                ),
                label: Text(
                  isSaved
                      ? 'Tersimpan di Riwayat Prediksi'
                      : 'Simpan ke Riwayat Prediksi',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
