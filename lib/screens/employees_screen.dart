import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/risk_badge.dart';
import 'employee_detail_screen.dart';

enum _EmployeeSort { highestRisk, nameAsc, tenureDesc }

/// Layar daftar seluruh karyawan dengan pencarian, filter risiko/departemen, & urutkan.
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedDepartment;
  _EmployeeSort _sortBy = _EmployeeSort.highestRisk;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final theme = Theme.of(context);
    final riskFilter = appState.employeeRiskFilter;

    var items = appState.evaluatedEmployees.where((entry) {
      final emp = entry.employee;
      final pred = entry.prediction;

      if (riskFilter != null && pred.riskLevel != riskFilter) {
        return false;
      }
      if (_selectedDepartment != null &&
          emp.department != _selectedDepartment) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = emp.name.toLowerCase().contains(q) ||
            emp.role.toLowerCase().contains(q) ||
            emp.id.toLowerCase().contains(q) ||
            emp.department.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case _EmployeeSort.highestRisk:
        items.sort(
          (a, b) => b.prediction.probability.compareTo(a.prediction.probability),
        );
      case _EmployeeSort.nameAsc:
        items.sort((a, b) => a.employee.name.compareTo(b.employee.name));
      case _EmployeeSort.tenureDesc:
        items.sort(
          (a, b) =>
              b.employee.yearsAtCompany.compareTo(a.employee.yearsAtCompany),
        );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Direktori Karyawan'),
        actions: [
          PopupMenuButton<_EmployeeSort>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sortBy,
            onSelected: (val) => setState(() => _sortBy = val),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _EmployeeSort.highestRisk,
                child: Text('Risiko Tertinggi'),
              ),
              PopupMenuItem(
                value: _EmployeeSort.nameAsc,
                child: Text('Nama (A - Z)'),
              ),
              PopupMenuItem(
                value: _EmployeeSort.tenureDesc,
                child: Text('Masa Kerja Terlama'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
              decoration: InputDecoration(
                hintText: 'Cari nama, jabatan, atau ID karyawan...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _RiskFilterChip(
                  label: 'Semua Risiko',
                  selected: riskFilter == null,
                  onSelected: () => appState.setEmployeeRiskFilter(null),
                ),
                const SizedBox(width: 8),
                _RiskFilterChip(
                  label: 'Tinggi',
                  color: AppColors.riskHigh,
                  selected: riskFilter == RiskLevel.high,
                  onSelected: () =>
                      appState.setEmployeeRiskFilter(RiskLevel.high),
                ),
                const SizedBox(width: 8),
                _RiskFilterChip(
                  label: 'Sedang',
                  color: AppColors.riskMedium,
                  selected: riskFilter == RiskLevel.medium,
                  onSelected: () =>
                      appState.setEmployeeRiskFilter(RiskLevel.medium),
                ),
                const SizedBox(width: 8),
                _RiskFilterChip(
                  label: 'Rendah',
                  color: AppColors.riskLow,
                  selected: riskFilter == RiskLevel.low,
                  onSelected: () =>
                      appState.setEmployeeRiskFilter(RiskLevel.low),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua Dept'),
                  selected: _selectedDepartment == null,
                  onSelected: (_) => setState(() => _selectedDepartment = null),
                ),
                ...appState.departments.map(
                  (dept) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(dept),
                      selected: _selectedDepartment == dept,
                      onSelected: (_) => setState(() {
                        _selectedDepartment =
                            _selectedDepartment == dept ? null : dept;
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Menampilkan ${items.length} karyawan',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (riskFilter != null ||
                    _selectedDepartment != null ||
                    _searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedDepartment = null;
                      });
                      appState.setEmployeeRiskFilter(null);
                    },
                    child: Text(
                      'Reset Filter',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_search_rounded,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Tidak ada karyawan yang cocok dengan filter.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => appState.syncWithBackend(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final entry = items[index];
                        return _EmployeeListCard(
                          employee: entry.employee,
                          prediction: entry.prediction,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RiskFilterChip extends StatelessWidget {
  const _RiskFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? Theme.of(context).colorScheme.primary;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: activeColor.withValues(alpha: 0.16),
      checkmarkColor: activeColor,
      labelStyle: TextStyle(
        color: selected ? activeColor : null,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _EmployeeListCard extends StatelessWidget {
  const _EmployeeListCard({
    required this.employee,
    required this.prediction,
  });

  final Employee employee;
  final PredictionResult prediction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final riskColor = AppColors.riskColor(prediction.riskLevel);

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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            employee.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        RiskBadge(
                          riskLevel: prediction.riskLevel,
                          probability: prediction.probability,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${employee.role} • ${employee.department} (${employee.id})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MiniMetaPill(
                          icon: Icons.payments_outlined,
                          label: AppFormatters.rupiahShort(
                            employee.monthlyIncome,
                          ),
                        ),
                        _MiniMetaPill(
                          icon: Icons.work_history_outlined,
                          label: '${employee.yearsAtCompany} thn',
                        ),
                        if (employee.overTime)
                          const _MiniMetaPill(
                            icon: Icons.schedule_rounded,
                            label: 'Lembur Aktif',
                            highlightColor: AppColors.riskHigh,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMetaPill extends StatelessWidget {
  const _MiniMetaPill({
    required this.icon,
    required this.label,
    this.highlightColor,
  });

  final IconData icon;
  final String label;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = highlightColor ?? theme.colorScheme.onSurfaceVariant;
    final bg = highlightColor != null
        ? highlightColor!.withValues(alpha: 0.12)
        : theme.colorScheme.outline.withValues(alpha: 0.18);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
