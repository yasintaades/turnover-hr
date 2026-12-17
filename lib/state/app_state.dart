import 'dart:async';
import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import '../services/random_forest_simulator.dart';

/// State terpusat aplikasi RetainHR.
/// Menggabungkan:
/// - Firebase Authentication (Email/Password, Login With Google, Daftar Akun,
///   Verifikasi Email, Lupa Password) + FCM & Cloud Firestore (`notifications`, `retention_logs`).
/// - ASP.NET Core 8 Web API + PostgreSQL (`turnover_employee`) untuk data HRIS & Random Forest.
class AppState extends ChangeNotifier {
  AppState({
    RetainHrApiService? apiService,
    FirebaseService? firebaseService,
  })  : _apiService = apiService ?? RetainHrApiService(),
        _firebaseService = firebaseService ?? FirebaseService.instance;

  final RetainHrApiService _apiService;
  final FirebaseService _firebaseService;

  ThemeMode _themeMode = ThemeMode.light;
  bool _isLoggedIn = false;
  int _hrAdminId = 0;
  String? _firebaseUid;
  bool _isEmailVerified = false;
  String _hrAdminName = '';
  String _hrAdminEmail = '';
  String _hrAdminRole = 'HR Analytics Manager';

  int _currentTabIndex = 0;
  RiskLevel? _employeeRiskFilter;
  Employee? _simulationPrefill;
  int _simulationVersion = 0;

  double _highRiskThreshold = 0.65;
  double _mediumRiskThreshold = 0.35;

  bool _isBackendConnected = false;
  bool _isSyncing = false;
  String? _lastSyncMessage;

  List<Employee> _employees = <Employee>[];
  List<DepartmentMaster> _departmentMasters = <DepartmentMaster>[];
  List<PredictionResult> _predictionHistory = <PredictionResult>[];
  List<MonthlyTurnoverPoint> _monthlyTrends = <MonthlyTurnoverPoint>[];
  List<FeatureImportanceItem> _featureImportances = <FeatureImportanceItem>[];
  ModelMetadata _modelMetadata = const ModelMetadata();

  // Data real-time dari Cloud Firestore
  List<AppNotificationItem> _firebaseNotifications = <AppNotificationItem>[];
  List<RetentionLogItem> _retentionLogs = <RetentionLogItem>[];
  StreamSubscription<List<AppNotificationItem>>? _notifSub;
  StreamSubscription<List<RetentionLogItem>>? _logsSub;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isLoggedIn => _isLoggedIn;
  int get hrAdminId => _hrAdminId;
  String? get firebaseUid => _firebaseUid;
  bool get isFirebaseReady => _firebaseService.isReady;
  bool get isEmailVerified => _isEmailVerified;
  String? get fcmToken => _firebaseService.fcmToken;
  String get hrAdminIdFormatted =>
      'HR-${_hrAdminId.toString().padLeft(3, '0')}';
  String get hrAdminName => _hrAdminName;
  String get hrAdminEmail => _hrAdminEmail;
  String get hrAdminRole => _hrAdminRole;
  String get apiBaseUrl => _apiService.baseUrl;
  bool get isBackendConnected => _isBackendConnected;
  bool get isSyncing => _isSyncing;
  String? get lastSyncMessage => _lastSyncMessage;

  List<AppNotificationItem> get firebaseNotifications =>
      List.unmodifiable(_firebaseNotifications);
  List<RetentionLogItem> get retentionLogs =>
      List.unmodifiable(_retentionLogs);

  String get hrAdminInitials {
    final parts = _hrAdminName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'HR';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  int get currentTabIndex => _currentTabIndex;
  RiskLevel? get employeeRiskFilter => _employeeRiskFilter;
  Employee? get simulationPrefill => _simulationPrefill;
  int get simulationVersion => _simulationVersion;
  double get highRiskThreshold => _highRiskThreshold;
  double get mediumRiskThreshold => _mediumRiskThreshold;
  List<Employee> get employees => List.unmodifiable(_employees);
  List<DepartmentMaster> get departmentMasters =>
      List.unmodifiable(_departmentMasters);
  List<PredictionResult> get predictionHistory =>
      List.unmodifiable(_predictionHistory);
  List<MonthlyTurnoverPoint> get monthlyTrends =>
      List.unmodifiable(_monthlyTrends);
  List<FeatureImportanceItem> get featureImportances =>
      List.unmodifiable(_featureImportances);
  ModelMetadata get modelMetadata => _modelMetadata;

  List<String> get departments {
    final unique = <String>{
      ..._departmentMasters.map((d) => d.name.trim()),
      ..._employees.map((e) => e.department.trim()),
    }..removeWhere((d) => d.isEmpty);
    final list = unique.toList()..sort();
    return list;
  }

  String get retentionDeltaLabel {
    if (_monthlyTrends.length < 2) return 'Stabil';
    final latest = _monthlyTrends.last.retentionRate;
    final prev = _monthlyTrends[_monthlyTrends.length - 2].retentionRate;
    final diff = latest - prev;
    final sign = diff >= 0 ? '+' : '';
    return '$sign${diff.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  bool get isRetentionDeltaPositive {
    if (_monthlyTrends.length < 2) return true;
    return _monthlyTrends.last.retentionRate >=
        _monthlyTrends[_monthlyTrends.length - 2].retentionRate;
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setDarkMode(bool enabled) {
    final target = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == target) return;
    _themeMode = target;
    notifyListeners();
  }

  void _bindFirestoreStreams() {
    if (!_firebaseService.isReady) return;
    _notifSub?.cancel();
    _logsSub?.cancel();

    _notifSub = _firebaseService.notificationsStream().listen((items) {
      _firebaseNotifications = items;
      notifyListeners();
    });

    _logsSub = _firebaseService.retentionLogsStream().listen((items) {
      _retentionLogs = items;
      notifyListeners();
    });
  }

  /// Login Email & Password:
  /// - Jika Firebase sudah terkonfigurasi: gunakan Firebase Authentication.
  /// - Jika belum: gunakan ASP.NET Core 8 Web API (`POST /api/v1/auth/login`).
  Future<String?> loginWithApi({
    required String email,
    required String password,
  }) async {
    if (_firebaseService.isReady) {
      try {
        final fbUser = await _firebaseService.signInWithEmail(
          email: email,
          password: password,
        );
        _isLoggedIn = true;
        _firebaseUid = fbUser.uid;
        _isEmailVerified = fbUser.emailVerified;
        _hrAdminId = 1;
        _hrAdminName = fbUser.name;
        _hrAdminEmail = fbUser.email;
        _hrAdminRole = 'HR Analytics Manager';
        _currentTabIndex = 0;
        _bindFirestoreStreams();
        notifyListeners();
        await syncWithBackend();
        return null;
      } catch (e) {
        return _friendlyFirebaseError(e);
      }
    }

    try {
      final user = await _apiService.login(email: email, password: password);
      _isLoggedIn = true;
      _hrAdminId = user.id;
      _hrAdminName = user.name;
      _hrAdminEmail = user.email;
      _hrAdminRole = user.role;
      _currentTabIndex = 0;
      _isBackendConnected = true;
      _lastSyncMessage = 'Terhubung ke .NET API (PostgreSQL turnover_employee)';
      notifyListeners();

      await syncWithBackend();
      return null;
    } on ApiHttpException catch (e) {
      _isBackendConnected = false;
      notifyListeners();
      return e.message;
    } catch (_) {
      _isBackendConnected = false;
      notifyListeners();
      return 'Tidak dapat terhubung ke server API (${_apiService.baseUrl}). Pastikan backend .NET (dotnet run) dan PostgreSQL aktif.';
    }
  }

  /// Daftar Akun baru via Firebase Auth + otomatis kirim Email Verifikasi.
  Future<String?> registerWithFirebase({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final fbUser = await _firebaseService.registerWithEmail(
        name: name,
        email: email,
        password: password,
      );
      _isLoggedIn = true;
      _firebaseUid = fbUser.uid;
      _isEmailVerified = fbUser.emailVerified;
      _hrAdminId = 1;
      _hrAdminName = fbUser.name;
      _hrAdminEmail = fbUser.email;
      _hrAdminRole = 'HR Analytics Manager';
      _currentTabIndex = 0;
      _bindFirestoreStreams();
      notifyListeners();
      await syncWithBackend();
      return null;
    } catch (e) {
      return _friendlyFirebaseError(e);
    }
  }

  /// Login With Google menggunakan Firebase Authentication.
  Future<String?> loginWithGoogle() async {
    try {
      final fbUser = await _firebaseService.signInWithGoogle();
      _isLoggedIn = true;
      _firebaseUid = fbUser.uid;
      _isEmailVerified = fbUser.emailVerified;
      _hrAdminId = 1;
      _hrAdminName = fbUser.name;
      _hrAdminEmail = fbUser.email;
      _hrAdminRole = 'HR Analytics Manager';
      _currentTabIndex = 0;
      _bindFirestoreStreams();
      notifyListeners();
      await syncWithBackend();
      return null;
    } catch (e) {
      return _friendlyFirebaseError(e);
    }
  }

  /// Kirim email Lupa Password via Firebase Authentication.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _firebaseService.sendPasswordResetEmail(email);
      return null;
    } catch (e) {
      return _friendlyFirebaseError(e);
    }
  }

  /// Kirim ulang email verifikasi akun Firebase Auth.
  Future<String?> resendEmailVerification() async {
    try {
      await _firebaseService.resendEmailVerification();
      return null;
    } catch (e) {
      return _friendlyFirebaseError(e);
    }
  }

  /// Kirim notifikasi peringatan turnover ke Cloud Firestore (`notifications` + `mail`).
  Future<String?> sendTurnoverAlertNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _firebaseService.createNotification(
        title: title,
        body: body,
        type: 'turnover_alert',
        recipientEmail: _hrAdminEmail,
        sendEmailTrigger: true,
      );
      return null;
    } catch (e) {
      return _friendlyFirebaseError(e);
    }
  }

  /// Tambah catatan retensi HR ke Cloud Firestore (`retention_logs`).
  Future<String?> addRetentionLog({
    required String employeeName,
    required String department,
    required String actionType,
    required String note,
  }) async {
    try {
      await _firebaseService.addRetentionLog(
        employeeName: employeeName,
        department: department,
        actionType: actionType,
        note: note,
        createdBy: _hrAdminName.isEmpty ? 'HR Admin' : _hrAdminName,
      );
      return null;
    } catch (e) {
      return _friendlyFirebaseError(e);
    }
  }

  Future<bool> syncWithBackend() async {
    _isSyncing = true;
    notifyListeners();

    try {
      final healthy = await _apiService.checkHealth();
      if (!healthy) {
        _isBackendConnected = false;
        _lastSyncMessage = 'Database PostgreSQL belum merespons.';
        return false;
      }

      final results = await Future.wait<dynamic>([
        _apiService.fetchEmployees(),
        _apiService.fetchPredictionHistory(),
        _apiService.fetchDashboardAnalytics(),
        _apiService.fetchDepartments().catchError((_) => <DepartmentMaster>[]),
      ]);

      _employees = results[0] as List<Employee>;
      _predictionHistory = results[1] as List<PredictionResult>;
      final analytics = results[2] as DashboardAnalyticsPayload;
      _departmentMasters = results[3] as List<DepartmentMaster>;

      _monthlyTrends = analytics.monthlyTrends;
      _featureImportances = analytics.featureImportances;
      _modelMetadata = analytics.modelMetadata;
      _highRiskThreshold = analytics.highRiskThreshold.clamp(0.50, 0.85);
      _mediumRiskThreshold = analytics.mediumRiskThreshold
          .clamp(0.20, _highRiskThreshold - 0.10);

      _isBackendConnected = true;
      _lastSyncMessage =
          'Terhubung ke PostgreSQL (${_employees.length} karyawan dimuat)';
      return true;
    } catch (_) {
      _isBackendConnected = false;
      _lastSyncMessage = 'Gagal terhubung ke ${_apiService.baseUrl}';
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> updateApiBaseUrlAndSync(String newBaseUrl) async {
    if (newBaseUrl.trim().isEmpty) return false;
    _apiService.setBaseUrl(newBaseUrl);
    notifyListeners();
    return syncWithBackend();
  }

  Future<void> logout() async {
    await _firebaseService.signOut();
    await _notifSub?.cancel();
    await _logsSub?.cancel();
    _isLoggedIn = false;
    _hrAdminId = 0;
    _firebaseUid = null;
    _isEmailVerified = false;
    _hrAdminName = '';
    _hrAdminEmail = '';
    _hrAdminRole = 'HR Analytics Manager';
    _currentTabIndex = 0;
    _employeeRiskFilter = null;
    _simulationPrefill = null;
    _employees = <Employee>[];
    _predictionHistory = <PredictionResult>[];
    _monthlyTrends = <MonthlyTurnoverPoint>[];
    _featureImportances = <FeatureImportanceItem>[];
    _firebaseNotifications = <AppNotificationItem>[];
    _retentionLogs = <RetentionLogItem>[];
    notifyListeners();
  }

  void setTabIndex(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    notifyListeners();
  }

  void setEmployeeRiskFilter(RiskLevel? level) {
    if (_employeeRiskFilter == level) return;
    _employeeRiskFilter = level;
    notifyListeners();
  }

  void navigateToEmployeesWithFilter(RiskLevel? level) {
    _employeeRiskFilter = level;
    _currentTabIndex = 1;
    notifyListeners();
  }

  void openWhatIfSimulation(Employee employee) {
    _simulationPrefill = employee;
    _simulationVersion++;
    _currentTabIndex = 2;
    notifyListeners();
  }

  void clearSimulationPrefill() {
    _simulationPrefill = null;
    _simulationVersion++;
    notifyListeners();
  }

  Future<void> updateThresholds({
    required double highThreshold,
    required double mediumThreshold,
  }) async {
    _highRiskThreshold = highThreshold.clamp(0.50, 0.85);
    _mediumRiskThreshold =
        mediumThreshold.clamp(0.20, _highRiskThreshold - 0.10);
    notifyListeners();

    try {
      await _apiService.updateSettings(
        highRiskThreshold: _highRiskThreshold,
        mediumRiskThreshold: _mediumRiskThreshold,
      );
      _isBackendConnected = true;
    } catch (_) {
      _isBackendConnected = false;
    }
    notifyListeners();
  }

  PredictionResult predictForEmployee(Employee employee) {
    return RandomForestService.predict(
      employee,
      highThreshold: _highRiskThreshold,
      mediumThreshold: _mediumRiskThreshold,
    );
  }

  Future<PredictionResult> predictTurnoverAsync(Employee employee) async {
    final result = await _apiService.predictTurnover(
      employee: employee,
      highThreshold: _highRiskThreshold,
      mediumThreshold: _mediumRiskThreshold,
      saveToHistory: false,
    );
    _isBackendConnected = true;
    notifyListeners();
    return result;
  }

  List<({Employee employee, PredictionResult prediction})>
      get evaluatedEmployees {
    return _employees
        .map(
          (emp) => (employee: emp, prediction: predictForEmployee(emp)),
        )
        .toList();
  }

  Future<void> savePredictionAsync(PredictionResult result) async {
    final saved = await _apiService.savePrediction(result);
    _predictionHistory.insert(0, saved);
    if (_predictionHistory.length > 20) {
      _predictionHistory.removeLast();
    }
    if (_firebaseService.isReady && result.riskLevel == RiskLevel.high) {
      await _firebaseService.createNotification(
        title: 'Peringatan Turnover Risiko Tinggi',
        body:
            '${result.employeeName} (${result.department}) diprediksi memiliki risiko ${(result.probability * 100).round()}%.',
        type: 'turnover_alert',
        recipientEmail: _hrAdminEmail,
        sendEmailTrigger: true,
      );
    }
    _isBackendConnected = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // MODUL ADMIN — CRUD DATA MASTER & DATA TRANSAKSI
  // ---------------------------------------------------------------------------

  Future<void> createEmployeeAsync(Employee employee) async {
    final created = await _apiService.createEmployee(employee);
    _employees.add(created);
    notifyListeners();
  }

  Future<void> updateEmployeeAsync(Employee employee) async {
    final updated = await _apiService.updateEmployee(employee);
    final idx = _employees.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _employees[idx] = updated;
    }
    notifyListeners();
  }

  Future<void> deleteEmployeeAsync(String id) async {
    await _apiService.deleteEmployee(id);
    _employees.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  Future<void> createDepartmentAsync({
    required String name,
    required String description,
  }) async {
    final created = await _apiService.createDepartment(
      name: name,
      description: description,
    );
    _departmentMasters.add(created);
    notifyListeners();
  }

  Future<void> deleteDepartmentAsync(int id) async {
    await _apiService.deleteDepartment(id);
    _departmentMasters.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  Future<void> deletePredictionAsync(String id) async {
    await _apiService.deletePrediction(id);
    _predictionHistory.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  Future<void> createTrendAsync({
    required String monthLabel,
    required double turnoverRate,
  }) async {
    final created = await _apiService.createTrend(
      monthLabel: monthLabel,
      turnoverRate: turnoverRate,
    );
    _monthlyTrends.add(created);
    notifyListeners();
  }

  Future<void> deleteTrendAsync(int id) async {
    await _apiService.deleteTrend(id);
    _monthlyTrends.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  List<DepartmentRiskStat> get departmentRiskStats {
    final evaluated = evaluatedEmployees;
    return departments.map((dept) {
      final inDept =
          evaluated.where((item) => item.employee.department == dept).toList();
      if (inDept.isEmpty) {
        return DepartmentRiskStat(
          department: dept,
          totalEmployees: 0,
          highRiskCount: 0,
          avgTurnoverRisk: 0,
        );
      }
      final highCount = inDept
          .where((item) => item.prediction.riskLevel == RiskLevel.high)
          .length;
      final avgRisk = inDept.fold<double>(
            0,
            (acc, item) => acc + item.prediction.probability,
          ) /
          inDept.length;
      return DepartmentRiskStat(
        department: dept,
        totalEmployees: inDept.length,
        highRiskCount: highCount,
        avgTurnoverRisk: avgRisk,
      );
    }).toList();
  }

  String _friendlyFirebaseError(Object error) {
    final msg = error.toString();
    if (msg.contains('firebase_options.dart')) {
      return 'Konfigurasi Firebase belum diisi di lib/firebase_options.dart. Jalankan "flutterfire configure" untuk mengaktifkan Firebase Auth & Firestore.';
    }
    return msg.replaceFirst('Exception: ', '').replaceFirst('Bad state: ', '');
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _logsSub?.cancel();
    super.dispose();
  }
}

/// InheritedNotifier agar seluruh widget dapat membaca & bereaksi terhadap [AppState].
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState appState,
    required super.child,
  }) : super(notifier: appState);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope tidak ditemukan dalam widget tree.');
    return scope!.notifier!;
  }
}
