import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/hr_models.dart';

/// Exception khusus untuk respons error dari backend .NET API (mis. 401 Unauthorized).
class ApiHttpException implements Exception {
  const ApiHttpException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Hasil autentikasi dari endpoint `POST /api/v1/auth/login`.
class AuthUserResult {
  const AuthUserResult({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final String role;

  factory AuthUserResult.fromJson(Map<String, dynamic> json) {
    return AuthUserResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
    );
  }
}

/// Hasil data dashboard & model analitik dari endpoint `GET /api/v1/analytics/dashboard`.
class DashboardAnalyticsPayload {
  const DashboardAnalyticsPayload({
    required this.monthlyTrends,
    required this.modelMetadata,
    required this.featureImportances,
    required this.highRiskThreshold,
    required this.mediumRiskThreshold,
  });

  final List<MonthlyTurnoverPoint> monthlyTrends;
  final ModelMetadata modelMetadata;
  final List<FeatureImportanceItem> featureImportances;
  final double highRiskThreshold;
  final double mediumRiskThreshold;
}

/// Klien HTTP untuk menghubungkan Flutter RetainHR ke ASP.NET Core 8 Web API + PostgreSQL.
class RetainHrApiService {
  RetainHrApiService({String? baseUrl})
      : baseUrl = _normalizeBaseUrl(baseUrl ?? defaultBaseUrl);

  String baseUrl;

  static const Duration _timeout = Duration(seconds: 5);

  /// Default URL adaptif:
  /// - Android Emulator: `http://10.0.2.2:5000/api/v1`
  /// - Chrome Web / Windows / iOS Simulator: `http://localhost:5000/api/v1`
  static String get defaultBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api/v1';
    }
    return 'http://localhost:5000/api/v1';
  }

  static String _normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void setBaseUrl(String raw) {
    baseUrl = _normalizeBaseUrl(raw);
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> get _headers => const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<bool> checkHealth() async {
    final res = await http.get(_uri('/health'), headers: _headers).timeout(_timeout);
    if (res.statusCode == 200) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return map['connected'] == true;
    }
    return false;
  }

  Future<AuthUserResult> login({
    required String email,
    required String password,
  }) async {
    final res = await http
        .post(
          _uri('/auth/login'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'email': email,
            'password': password,
          }),
        )
        .timeout(_timeout);

    if (res.statusCode == 200) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return AuthUserResult.fromJson(map);
    }

    String message = 'Gagal masuk ke server (${res.statusCode}).';
    try {
      final err = jsonDecode(res.body) as Map<String, dynamic>;
      if (err['message'] != null) {
        message = err['message'].toString();
      }
    } catch (_) {}
    throw ApiHttpException(res.statusCode, message);
  }

  Future<List<Employee>> fetchEmployees() async {
    final res = await http.get(_uri('/employees'), headers: _headers).timeout(_timeout);
    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal memuat daftar karyawan.');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(Employee.fromJson)
        .toList();
  }

  Future<PredictionResult> predictTurnover({
    required Employee employee,
    double? highThreshold,
    double? mediumThreshold,
    bool saveToHistory = false,
  }) async {
    final res = await http
        .post(
          _uri('/predict/turnover'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'employee': employee.toJson(),
            'saveToHistory': saveToHistory,
            'highThreshold': highThreshold,
            'mediumThreshold': mediumThreshold,
          }),
        )
        .timeout(_timeout);

    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal menghitung prediksi dari API.');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    return PredictionResult.fromJson(map);
  }

  Future<List<PredictionResult>> fetchPredictionHistory() async {
    final res =
        await http.get(_uri('/predictions'), headers: _headers).timeout(_timeout);
    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal memuat riwayat prediksi.');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(PredictionResult.fromJson)
        .toList();
  }

  Future<PredictionResult> savePrediction(PredictionResult result) async {
    final res = await http
        .post(
          _uri('/predictions'),
          headers: _headers,
          body: jsonEncode(result.toJson()),
        )
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiHttpException(res.statusCode, 'Gagal menyimpan riwayat prediksi.');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    return PredictionResult.fromJson(map);
  }

  Future<DashboardAnalyticsPayload> fetchDashboardAnalytics() async {
    final res = await http
        .get(_uri('/analytics/dashboard'), headers: _headers)
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal memuat analitik dashboard.');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final trendsRaw = (map['monthlyTrends'] as List<dynamic>?) ?? const [];
    final importancesRaw =
        (map['featureImportances'] as List<dynamic>?) ?? const [];
    final metaRaw = map['modelMetadata'] as Map<String, dynamic>?;
    final settingsRaw = map['settings'] as Map<String, dynamic>?;

    return DashboardAnalyticsPayload(
      monthlyTrends: trendsRaw
          .whereType<Map<String, dynamic>>()
          .map(MonthlyTurnoverPoint.fromJson)
          .toList(),
      modelMetadata:
          metaRaw != null ? ModelMetadata.fromJson(metaRaw) : const ModelMetadata(),
      featureImportances: importancesRaw
          .whereType<Map<String, dynamic>>()
          .map(FeatureImportanceItem.fromJson)
          .toList(),
      highRiskThreshold:
          (settingsRaw?['highRiskThreshold'] as num?)?.toDouble() ?? 0.65,
      mediumRiskThreshold:
          (settingsRaw?['mediumRiskThreshold'] as num?)?.toDouble() ?? 0.35,
    );
  }

  Future<void> updateSettings({
    required double highRiskThreshold,
    required double mediumRiskThreshold,
  }) async {
    final res = await http
        .put(
          _uri('/settings'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'highRiskThreshold': highRiskThreshold,
            'mediumRiskThreshold': mediumRiskThreshold,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal menyimpan ambang batas.');
    }
  }

  // ---------------------------------------------------------------------------
  // MODUL ADMIN — CRUD DATA MASTER & DATA TRANSAKSI (.NET 8 API + POSTGRESQL)
  // ---------------------------------------------------------------------------

  Future<Employee> createEmployee(Employee employee) async {
    final res = await http
        .post(
          _uri('/employees'),
          headers: _headers,
          body: jsonEncode(employee.toJson()),
        )
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiHttpException(res.statusCode, 'Gagal menambah karyawan.');
    }
    return Employee.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Employee> updateEmployee(Employee employee) async {
    final res = await http
        .put(
          _uri('/employees/${employee.id}'),
          headers: _headers,
          body: jsonEncode(employee.toJson()),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal memperbarui karyawan.');
    }
    return Employee.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> deleteEmployee(String id) async {
    final res = await http
        .delete(_uri('/employees/$id'), headers: _headers)
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiHttpException(res.statusCode, 'Gagal menghapus karyawan.');
    }
  }

  Future<List<DepartmentMaster>> fetchDepartments() async {
    final res =
        await http.get(_uri('/departments'), headers: _headers).timeout(_timeout);
    if (res.statusCode != 200) {
      throw ApiHttpException(res.statusCode, 'Gagal memuat master departemen.');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(DepartmentMaster.fromJson)
        .toList();
  }

  Future<DepartmentMaster> createDepartment({
    required String name,
    required String description,
  }) async {
    final res = await http
        .post(
          _uri('/departments'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'name': name,
            'description': description,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiHttpException(res.statusCode, 'Gagal menambah departemen.');
    }
    return DepartmentMaster.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<void> deleteDepartment(int id) async {
    final res = await http
        .delete(_uri('/departments/$id'), headers: _headers)
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiHttpException(res.statusCode, 'Gagal menghapus departemen.');
    }
  }

  Future<void> deletePrediction(String id) async {
    final res = await http
        .delete(_uri('/predictions/$id'), headers: _headers)
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiHttpException(res.statusCode, 'Gagal menghapus riwayat prediksi.');
    }
  }

  Future<MonthlyTurnoverPoint> createTrend({
    required String monthLabel,
    required double turnoverRate,
  }) async {
    final res = await http
        .post(
          _uri('/trends'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'monthLabel': monthLabel,
            'turnoverRate': turnoverRate,
            'retentionRate': (100.0 - turnoverRate).clamp(0.0, 100.0),
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiHttpException(res.statusCode, 'Gagal menambah data tren bulanan.');
    }
    return MonthlyTurnoverPoint.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<void> deleteTrend(int id) async {
    final res = await http
        .delete(_uri('/trends/$id'), headers: _headers)
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiHttpException(res.statusCode, 'Gagal menghapus data tren.');
    }
  }
}
