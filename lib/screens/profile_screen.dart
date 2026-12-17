import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'admin_screen.dart';
import 'login_screen.dart';

/// Halaman Profil HR Admin, Pengaturan Tema, Ambang Batas Risiko, & Koneksi .NET API.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _apiUrlController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _apiUrlController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _apiUrlController.text = AppStateScope.of(context).apiBaseUrl;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final theme = Theme.of(context);
    final isConnected = appState.isBackendConnected;
    final statusColor = isConnected ? AppColors.riskLow : AppColors.riskMedium;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Kartu Profil HR Admin
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primaryNavy,
                    child: Text(
                      appState.hrAdminInitials,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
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
                          appState.hrAdminName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appState.hrAdminRole,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${appState.hrAdminEmail} • ID ${appState.hrAdminIdFormatted}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Pengaturan Tampilan
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.admin_panel_settings_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Modul Admin (Data Master & Transaksi)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Kelola Karyawan, Departemen, Riwayat Prediksi, & Tren Bulanan',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdminScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    appState.isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Mode Gelap (Dark Mode)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Sesuaikan tampilan analitik untuk pencahayaan rendah',
                  ),
                  value: appState.isDarkMode,
                  onChanged: appState.setDarkMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Pengaturan Ambang Batas Risiko Random Forest
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ambang Batas Klasifikasi Risiko',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Perubahan ambang batas langsung memperbarui kategori risiko di Dashboard, Direktori Karyawan, dan tersimpan ke PostgreSQL.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Ambang Risiko Tinggi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '≥ ${(appState.highRiskThreshold * 100).round()}%',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.riskHigh,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: appState.highRiskThreshold,
                    min: 0.50,
                    max: 0.85,
                    divisions: 7,
                    activeColor: AppColors.riskHigh,
                    onChanged: (val) => appState.updateThresholds(
                      highThreshold: val,
                      mediumThreshold: appState.mediumRiskThreshold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Ambang Risiko Sedang',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '≥ ${(appState.mediumRiskThreshold * 100).round()}%',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.riskMedium,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: appState.mediumRiskThreshold,
                    min: 0.20,
                    max: (appState.highRiskThreshold - 0.10).clamp(0.25, 0.75),
                    divisions: 10,
                    activeColor: AppColors.riskMedium,
                    onChanged: (val) => appState.updateThresholds(
                      highThreshold: appState.highRiskThreshold,
                      mediumThreshold: val,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Status Firebase Auth, Notification Email, & FCM
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        color: appState.isFirebaseReady
                            ? AppColors.riskLow
                            : AppColors.riskMedium,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Firebase Auth, FCM & Firestore',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (appState.isFirebaseReady
                                  ? AppColors.riskLow
                                  : AppColors.riskMedium)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          appState.isFirebaseReady
                              ? 'Aktif'
                              : 'Perlu Konfigurasi',
                          style: TextStyle(
                            color: appState.isFirebaseReady
                                ? AppColors.riskLow
                                : AppColors.riskMedium,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    appState.isFirebaseReady
                        ? 'Email: ${appState.isEmailVerified ? "Terverifikasi" : "Belum Verifikasi"} • Notifikasi: ${appState.firebaseNotifications.length} item • Log Firestore: ${appState.retentionLogs.length} item'
                        : 'Isi lib/firebase_options.dart (atau jalankan flutterfire configure) untuk mengaktifkan Login Google, Email Verifikasi, Lupa Password, FCM, & Firestore.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (appState.isFirebaseReady && !appState.isEmailVerified) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final err = await appState.resendEmailVerification();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ??
                                    'Email verifikasi dikirim ulang ke ${appState.hrAdminEmail}.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.mark_email_read_outlined),
                        label: const Text('Kirim Ulang Email Verifikasi'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Koneksi Backend .NET 8 Web API & PostgreSQL
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isConnected
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_off_rounded,
                        color: statusColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Koneksi Backend .NET API',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isConnected ? 'PostgreSQL Aktif' : 'Terputus',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    appState.lastSyncMessage ??
                        'Database: turnover_employee (ASP.NET Core 8 Web API). Gunakan 10.0.2.2 untuk Android Emulator atau IP LAN untuk HP fisik.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiUrlController,
                    decoration: const InputDecoration(
                      labelText: 'Base URL .NET API',
                      hintText: 'http://localhost:5000/api/v1',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: appState.isSyncing
                          ? null
                          : () async {
                              final ok = await appState.updateApiBaseUrlAndSync(
                                _apiUrlController.text,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Terhubung ke .NET API & database turnover_employee!'
                                        : 'Gagal terhubung ke .NET API. Pastikan dotnet run & PostgreSQL aktif.',
                                  ),
                                ),
                              );
                            },
                      icon: appState.isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: Text(
                        appState.isSyncing
                            ? 'Menghubungkan...'
                            : 'Tes Koneksi & Sinkronkan',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context, appState),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.riskHigh,
              side: BorderSide(color: AppColors.riskHigh.withValues(alpha: 0.5)),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar (Logout)'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, AppState appState) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari sesi HR Admin RetainHR?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      appState.logout();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}
