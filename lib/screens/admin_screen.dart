import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/risk_badge.dart';

/// Modul Admin untuk mengelola Data Master (Karyawan, Departemen) dan
/// Data Transaksi (Riwayat Prediksi, Tren Bulanan) langsung ke PostgreSQL via .NET API.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Modul Admin'),
          actions: [
            IconButton(
              tooltip: 'Sinkronkan dari PostgreSQL',
              onPressed: () => appState.syncWithBackend(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.people_alt_outlined), text: 'Master Karyawan'),
              Tab(icon: Icon(Icons.apartment_rounded), text: 'Master Dept'),
              Tab(icon: Icon(Icons.history_edu_rounded), text: 'Transaksi Prediksi'),
              Tab(icon: Icon(Icons.show_chart_rounded), text: 'Transaksi Tren'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _MasterEmployeesTab(),
            _MasterDepartmentsTab(),
            _TransactionPredictionsTab(),
            _TransactionTrendsTab(),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// TAB 1: MASTER KARYAWAN (CREATE, UPDATE, DELETE)
// =============================================================================
class _MasterEmployeesTab extends StatelessWidget {
  const _MasterEmployeesTab();

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final employees = appState.employees;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEmployeeFormDialog(context, appState),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah Karyawan'),
      ),
      body: employees.isEmpty
          ? const Center(child: Text('Belum ada data karyawan di PostgreSQL.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: employees.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final emp = employees[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.primaryNavy.withValues(alpha: 0.12),
                      child: Text(
                        emp.initials,
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      emp.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${emp.id} • ${emp.role} (${emp.department})\n${AppFormatters.rupiahShort(emp.monthlyIncome)} • Lembur: ${emp.overTime ? "Ya" : "Tidak"}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit Karyawan',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _showEmployeeFormDialog(
                            context,
                            appState,
                            existing: emp,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus Karyawan',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: AppColors.riskHigh,
                          ),
                          onPressed: () => _confirmDeleteEmployee(
                            context,
                            appState,
                            emp,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _confirmDeleteEmployee(
    BuildContext context,
    AppState appState,
    Employee emp,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Karyawan'),
        content: Text('Yakin ingin menghapus ${emp.name} (${emp.id}) dari PostgreSQL?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.riskHigh),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await appState.deleteEmployeeAsync(emp.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${emp.name} berhasil dihapus dari database.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  Future<void> _showEmployeeFormDialog(
    BuildContext context,
    AppState appState, {
    Employee? existing,
  }) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final roleCtrl = TextEditingController(text: existing?.role ?? '');
    final ageCtrl = TextEditingController(text: '${existing?.age ?? 28}');
    final incomeCtrl = TextEditingController(
      text: '${existing?.monthlyIncome ?? 9000000}',
    );
    final tenureCtrl =
        TextEditingController(text: '${existing?.yearsAtCompany ?? 2}');
    final distCtrl =
        TextEditingController(text: '${existing?.distanceFromHome ?? 10}');

    final availableDepts = appState.departments.isNotEmpty
        ? appState.departments
        : <String>['Engineering', 'Sales', 'Operations', 'Finance', 'HR'];
    var dept = existing != null && availableDepts.contains(existing.department)
        ? existing.department
        : availableDepts.first;
    var overTime = existing?.overTime ?? false;
    var jobSat = existing?.jobSatisfaction ?? 3;
    var wlb = existing?.workLifeBalance ?? 3;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(isEdit ? 'Edit Karyawan (${existing.id})' : 'Tambah Karyawan Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roleCtrl,
                  decoration: const InputDecoration(labelText: 'Jabatan / Role'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: dept,
                  decoration: const InputDecoration(labelText: 'Departemen'),
                  items: availableDepts
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => dept = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Usia'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: tenureCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Masa Kerja'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: incomeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Gaji Bulanan (IDR)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: distCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jarak ke Kantor (km)'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Status Lembur (OverTime)'),
                  value: overTime,
                  onChanged: (v) => setModalState(() => overTime = v),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: jobSat,
                        decoration: const InputDecoration(labelText: 'Kepuasan (1-4)'),
                        items: const [1, 2, 3, 4]
                            .map((i) => DropdownMenuItem(value: i, child: Text('$i')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => jobSat = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: wlb,
                        decoration: const InputDecoration(labelText: 'WLB (1-4)'),
                        items: const [1, 2, 3, 4]
                            .map((i) => DropdownMenuItem(value: i, child: Text('$i')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => wlb = v);
                        },
                      ),
                    ),
                  ],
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
                if (nameCtrl.text.trim().isEmpty || roleCtrl.text.trim().isEmpty) {
                  return;
                }
                final emp = Employee(
                  id: existing?.id ?? '',
                  name: nameCtrl.text.trim(),
                  role: roleCtrl.text.trim(),
                  department: dept,
                  age: int.tryParse(ageCtrl.text) ?? 28,
                  monthlyIncome: int.tryParse(incomeCtrl.text) ?? 9000000,
                  overTime: overTime,
                  jobSatisfaction: jobSat,
                  environmentSatisfaction: existing?.environmentSatisfaction ?? 3,
                  workLifeBalance: wlb,
                  yearsAtCompany: int.tryParse(tenureCtrl.text) ?? 2,
                  yearsSinceLastPromotion: existing?.yearsSinceLastPromotion ?? 1,
                  distanceFromHome: int.tryParse(distCtrl.text) ?? 10,
                  numCompaniesWorked: existing?.numCompaniesWorked ?? 1,
                  jobLevel: existing?.jobLevel ?? 2,
                  educationLevel: existing?.educationLevel ?? 'S1',
                  maritalStatus: existing?.maritalStatus ?? 'Menikah',
                  businessTravel:
                      existing?.businessTravel ?? BusinessTravel.travelRarely,
                  performanceRating: existing?.performanceRating ?? 3,
                );
                Navigator.of(ctx).pop();
                try {
                  if (isEdit) {
                    await appState.updateEmployeeAsync(emp);
                  } else {
                    await appState.createEmployeeAsync(emp);
                  }
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isEdit
                            ? 'Data ${emp.name} diperbarui di PostgreSQL.'
                            : '${emp.name} ditambahkan ke PostgreSQL.',
                      ),
                    ),
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan ke API: $e')),
                  );
                }
              },
              child: Text(isEdit ? 'Simpan Perubahan' : 'Tambah'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    roleCtrl.dispose();
    ageCtrl.dispose();
    incomeCtrl.dispose();
    tenureCtrl.dispose();
    distCtrl.dispose();
  }
}

// =============================================================================
// TAB 2: MASTER DEPARTEMEN (CREATE, DELETE)
// =============================================================================
class _MasterDepartmentsTab extends StatelessWidget {
  const _MasterDepartmentsTab();

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final depts = appState.departmentMasters;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDepartmentDialog(context, appState),
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Tambah Dept'),
      ),
      body: depts.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada data di tabel departments PostgreSQL.\nJalankan query tabel departments atau klik "+ Tambah Dept".',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: depts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final d = depts[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.accentIndigo.withValues(alpha: 0.14),
                      child: const Icon(
                        Icons.apartment_rounded,
                        color: AppColors.accentIndigo,
                      ),
                    ),
                    title: Text(
                      d.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      d.description.isEmpty ? 'Departemen aktif' : d.description,
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus Departemen',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.riskHigh,
                      ),
                      onPressed: () async {
                        try {
                          await appState.deleteDepartmentAsync(d.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Departemen ${d.name} dihapus.'),
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Gagal menghapus: $e')),
                          );
                        }
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showAddDepartmentDialog(
    BuildContext context,
    AppState appState,
  ) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Master Departemen'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Departemen',
                hintText: 'Contoh: Marketing',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Fungsi utama departemen',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop();
              try {
                await appState.createDepartmentAsync(
                  name: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Master departemen ditambahkan ke PostgreSQL.'),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal menambah departemen: $e')),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    descCtrl.dispose();
  }
}

// =============================================================================
// TAB 3: DATA TRANSAKSI RIWAYAT PREDIKSI (READ, DELETE)
// =============================================================================
class _TransactionPredictionsTab extends StatelessWidget {
  const _TransactionPredictionsTab();

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final history = appState.predictionHistory;

    if (history.isEmpty) {
      return const Center(
        child: Text('Belum ada transaksi riwayat prediksi di PostgreSQL.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = history[index];
        return Card(
          child: ListTile(
            title: Text(
              item.employeeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${item.department} • ${item.treesVotingTurnover}/100 trees\n${AppFormatters.dateTimeShort(item.timestamp)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RiskBadge(
                  riskLevel: item.riskLevel,
                  probability: item.probability,
                  compact: true,
                ),
                IconButton(
                  tooltip: 'Hapus Transaksi',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.riskHigh,
                    size: 20,
                  ),
                  onPressed: () async {
                    try {
                      await appState.deletePredictionAsync(item.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Transaksi prediksi dihapus dari PostgreSQL.'),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal menghapus: $e')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// TAB 4: DATA TRANSAKSI TREN BULANAN (CREATE, DELETE)
// =============================================================================
class _TransactionTrendsTab extends StatelessWidget {
  const _TransactionTrendsTab();

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final trends = appState.monthlyTrends;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTrendDialog(context, appState),
        icon: const Icon(Icons.add_chart_rounded),
        label: const Text('Tambah Bulan'),
      ),
      body: trends.isEmpty
          ? const Center(child: Text('Belum ada data tren bulanan.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: trends.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final t = trends[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.riskLow.withValues(alpha: 0.14),
                      child: Text(
                        t.monthLabel,
                        style: const TextStyle(
                          color: AppColors.riskLow,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(
                      'Bulan ${t.monthLabel}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Retensi: ${AppFormatters.percentValue(t.retentionRate)} • Turnover: ${AppFormatters.percentValue(t.turnoverRate)}',
                    ),
                    trailing: t.id > 0
                        ? IconButton(
                            tooltip: 'Hapus Tren',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.riskHigh,
                            ),
                            onPressed: () async {
                              try {
                                await appState.deleteTrendAsync(t.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Data bulan ${t.monthLabel} dihapus.',
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Gagal menghapus: $e')),
                                );
                              }
                            },
                          )
                        : null,
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showAddTrendDialog(
    BuildContext context,
    AppState appState,
  ) async {
    final monthCtrl = TextEditingController();
    final turnoverCtrl = TextEditingController(text: '12.0');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Tren Bulanan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: monthCtrl,
              decoration: const InputDecoration(
                labelText: 'Label Bulan',
                hintText: 'Contoh: Des',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: turnoverCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Tingkat Turnover (%)',
                hintText: 'Contoh: 12.5',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final label = monthCtrl.text.trim();
              final rate = double.tryParse(turnoverCtrl.text.trim());
              if (label.isEmpty || rate == null) return;
              Navigator.of(ctx).pop();
              try {
                await appState.createTrendAsync(
                  monthLabel: label,
                  turnoverRate: rate,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Tren bulan $label disimpan ke PostgreSQL.'),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal menyimpan tren: $e')),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    monthCtrl.dispose();
    turnoverCtrl.dispose();
  }
}
