import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:retain_hr/main.dart';
import 'package:retain_hr/models/hr_models.dart';
import 'package:retain_hr/screens/login_screen.dart';
import 'package:retain_hr/screens/prediction_screen.dart';
import 'package:retain_hr/services/api_service.dart';
import 'package:retain_hr/services/random_forest_simulator.dart';
import 'package:retain_hr/state/app_state.dart';
import 'package:retain_hr/theme/app_theme.dart';

/// Fake API Service khusus unit/widget test (tidak ikut di kode produksi `lib/`).
class _FakeRetainHrApiService extends RetainHrApiService {
  _FakeRetainHrApiService() : super(baseUrl: 'http://localhost:5000/api/v1');

  final List<Employee> _dbEmployees = const <Employee>[
    Employee(
      id: 'EMP-101',
      name: 'Dimas Pratama',
      role: 'Backend Engineer',
      department: 'Engineering',
      age: 26,
      monthlyIncome: 7500000,
      overTime: true,
      jobSatisfaction: 1,
      environmentSatisfaction: 2,
      workLifeBalance: 1,
      yearsAtCompany: 1,
      yearsSinceLastPromotion: 1,
      distanceFromHome: 24,
      numCompaniesWorked: 3,
      jobLevel: 2,
      educationLevel: 'S1',
      maritalStatus: 'Lajang',
      businessTravel: BusinessTravel.travelRarely,
      performanceRating: 3,
    ),
    Employee(
      id: 'EMP-104',
      name: 'Siti Rahmawati',
      role: 'Senior Financial Analyst',
      department: 'Finance',
      age: 36,
      monthlyIncome: 16500000,
      overTime: false,
      jobSatisfaction: 4,
      environmentSatisfaction: 4,
      workLifeBalance: 3,
      yearsAtCompany: 7,
      yearsSinceLastPromotion: 2,
      distanceFromHome: 8,
      numCompaniesWorked: 1,
      jobLevel: 3,
      educationLevel: 'S2',
      maritalStatus: 'Menikah',
      businessTravel: BusinessTravel.nonTravel,
      performanceRating: 4,
    ),
  ];

  final List<PredictionResult> _dbHistory = <PredictionResult>[];

  @override
  Future<bool> checkHealth() async => true;

  @override
  Future<AuthUserResult> login({
    required String email,
    required String password,
  }) async {
    return AuthUserResult(
      id: 1,
      name: 'Yasinta Desty Natalia',
      email: email,
      role: 'HR Analytics Manager',
    );
  }

  @override
  Future<List<Employee>> fetchEmployees() async => _dbEmployees;

  @override
  Future<List<PredictionResult>> fetchPredictionHistory() async => _dbHistory;

  @override
  Future<PredictionResult> predictTurnover({
    required Employee employee,
    double? highThreshold,
    double? mediumThreshold,
    bool saveToHistory = false,
  }) async {
    return RandomForestService.predict(
      employee,
      highThreshold: highThreshold ?? 0.65,
      mediumThreshold: mediumThreshold ?? 0.35,
    );
  }

  @override
  Future<PredictionResult> savePrediction(PredictionResult result) async {
    _dbHistory.insert(0, result);
    return result;
  }

  @override
  Future<DashboardAnalyticsPayload> fetchDashboardAnalytics() async {
    return const DashboardAnalyticsPayload(
      monthlyTrends: <MonthlyTurnoverPoint>[
        MonthlyTurnoverPoint(
          monthLabel: 'Okt',
          turnoverRate: 13.5,
          retentionRate: 86.5,
        ),
        MonthlyTurnoverPoint(
          monthLabel: 'Nov',
          turnoverRate: 12.8,
          retentionRate: 87.2,
        ),
      ],
      modelMetadata: ModelMetadata(),
      featureImportances: <FeatureImportanceItem>[
        FeatureImportanceItem(
          featureName: 'OverTime (Lembur)',
          importancePercent: 21.4,
          description: 'Intensitas kerja lembur merupakan pemicu utama kelelahan.',
        ),
      ],
      highRiskThreshold: 0.65,
      mediumRiskThreshold: 0.35,
    );
  }

  @override
  Future<void> updateSettings({
    required double highRiskThreshold,
    required double mediumRiskThreshold,
  }) async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Alur lengkap RetainHR via API pada ukuran layar mobile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final appState = AppState(apiService: _FakeRetainHrApiService());
    await tester.pumpWidget(
      AppStateScope(
        appState: appState,
        child: Builder(
          builder: (context) {
            final state = AppStateScope.of(context);
            return MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: state.themeMode,
              home: const LoginScreen(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Login mengisi form dan mengirim ke API
    expect(find.text('Masuk ke Portal HR'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'harahapyasinta@student.esaunggul.ac.id',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'admin123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    // 2. Dashboard tampil dengan KPI dinamis dari DB
    expect(find.text('Indeks Retensi Perusahaan'), findsOneWidget);
    expect(find.text('Total Karyawan'), findsOneWidget);
    expect(find.text('2 departemen aktif'), findsOneWidget);

    // 3. Navigasi ke tab Karyawan dan buka detail karyawan
    await tester.tap(find.text('Karyawan'));
    await tester.pumpAndSettle();
    expect(find.text('Direktori Karyawan'), findsOneWidget);
    expect(find.text('Dimas Pratama'), findsOneWidget);

    await tester.tap(find.text('Dimas Pratama'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Karyawan'), findsOneWidget);

    // 4. What-If -> jalankan prediksi via API -> simpan ke PostgreSQL
    await tester.tap(find.text('What-If'));
    await tester.pumpAndSettle();
    expect(find.text('Prediksi Random Forest'), findsOneWidget);

    final predScrollable = find.descendant(
      of: find.byType(PredictionScreen),
      matching: find.byType(Scrollable),
    ).first;
    final calcButton = find.text('Hitung Prediksi Random Forest');
    await tester.scrollUntilVisible(
      calcButton,
      300,
      scrollable: predScrollable,
    );
    await tester.tap(calcButton);
    await tester.pumpAndSettle();

    expect(find.text('Hasil Klasifikasi Random Forest'), findsOneWidget);
    final saveButton = find.text('Simpan ke Riwayat Prediksi');
    await tester.scrollUntilVisible(
      saveButton,
      200,
      scrollable: predScrollable,
    );
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Tersimpan di Riwayat Prediksi'), findsOneWidget);

    // 5. Tab Model RF
    await tester.tap(find.text('Model RF'));
    await tester.pumpAndSettle();
    expect(find.text('Analitik Model Random Forest'), findsOneWidget);

    // 6. Tab Profil, Modul Admin & Dark Mode
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil & Pengaturan'), findsOneWidget);
    expect(find.text('Modul Admin (Data Master & Transaksi)'), findsOneWidget);

    await tester.tap(find.text('Mode Gelap (Dark Mode)'));
    await tester.pumpAndSettle();
    expect(appState.isDarkMode, isTrue);

    await tester.tap(find.text('Modul Admin (Data Master & Transaksi)'));
    await tester.pumpAndSettle();
    expect(find.text('Modul Admin'), findsOneWidget);
    expect(find.text('Master Karyawan'), findsOneWidget);
  });

  testWidgets('SplashScreen berpindah ke LoginScreen tanpa error',
      (tester) async {
    await tester.pumpWidget(const RetainHrRoot());
    expect(find.text('RetainHR'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Portal HR'), findsOneWidget);
  });
}
