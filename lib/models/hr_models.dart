/// Tingkat risiko turnover hasil klasifikasi Random Forest.
enum RiskLevel {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case RiskLevel.low:
        return 'Rendah';
      case RiskLevel.medium:
        return 'Sedang';
      case RiskLevel.high:
        return 'Tinggi';
    }
  }

  String get description {
    switch (this) {
      case RiskLevel.low:
        return 'Karyawan cenderung bertahan dan stabil.';
      case RiskLevel.medium:
        return 'Perlu pemantauan berkala dan evaluasi keterlibatan.';
      case RiskLevel.high:
        return 'Prioritas intervensi retensi HR segera.';
    }
  }

  static RiskLevel fromJson(String? value) {
    switch (value?.toLowerCase()) {
      case 'high':
        return RiskLevel.high;
      case 'medium':
        return RiskLevel.medium;
      default:
        return RiskLevel.low;
    }
  }
}

/// Frekuensi perjalanan dinas (standar dataset IBM HR Attrition).
enum BusinessTravel {
  nonTravel,
  travelRarely,
  travelFrequently;

  String get label {
    switch (this) {
      case BusinessTravel.nonTravel:
        return 'Tidak Pernah';
      case BusinessTravel.travelRarely:
        return 'Jarang';
      case BusinessTravel.travelFrequently:
        return 'Sering';
    }
  }

  static BusinessTravel fromJson(String? value) {
    switch (value) {
      case 'nonTravel':
        return BusinessTravel.nonTravel;
      case 'travelFrequently':
        return BusinessTravel.travelFrequently;
      default:
        return BusinessTravel.travelRarely;
    }
  }
}

/// Model data karyawan berbasis atribut dataset IBM HR Attrition.
class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.age,
    required this.monthlyIncome,
    required this.overTime,
    required this.jobSatisfaction,
    required this.environmentSatisfaction,
    required this.workLifeBalance,
    required this.yearsAtCompany,
    required this.yearsSinceLastPromotion,
    required this.distanceFromHome,
    required this.numCompaniesWorked,
    required this.jobLevel,
    required this.educationLevel,
    required this.maritalStatus,
    required this.businessTravel,
    required this.performanceRating,
  });

  final String id;
  final String name;
  final String role;
  final String department;
  final int age;
  final int monthlyIncome; // Dalam IDR
  final bool overTime;
  final int jobSatisfaction; // 1 (Rendah) - 4 (Sangat Tinggi)
  final int environmentSatisfaction; // 1 - 4
  final int workLifeBalance; // 1 (Buruk) - 4 (Sangat Baik)
  final int yearsAtCompany;
  final int yearsSinceLastPromotion;
  final int distanceFromHome; // Dalam km
  final int numCompaniesWorked;
  final int jobLevel; // 1 - 5
  final String educationLevel; // SMA/SMK, D3, S1, S2, S3
  final String maritalStatus; // Lajang, Menikah, Cerai
  final BusinessTravel businessTravel;
  final int performanceRating; // 1 - 4

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'KR';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      department: (json['department'] ?? 'Engineering').toString(),
      age: (json['age'] as num?)?.toInt() ?? 28,
      monthlyIncome: (json['monthlyIncome'] as num?)?.toInt() ?? 9000000,
      overTime: json['overTime'] == true,
      jobSatisfaction: (json['jobSatisfaction'] as num?)?.toInt() ?? 3,
      environmentSatisfaction:
          (json['environmentSatisfaction'] as num?)?.toInt() ?? 3,
      workLifeBalance: (json['workLifeBalance'] as num?)?.toInt() ?? 3,
      yearsAtCompany: (json['yearsAtCompany'] as num?)?.toInt() ?? 2,
      yearsSinceLastPromotion:
          (json['yearsSinceLastPromotion'] as num?)?.toInt() ?? 1,
      distanceFromHome: (json['distanceFromHome'] as num?)?.toInt() ?? 10,
      numCompaniesWorked: (json['numCompaniesWorked'] as num?)?.toInt() ?? 1,
      jobLevel: (json['jobLevel'] as num?)?.toInt() ?? 2,
      educationLevel: (json['educationLevel'] ?? 'S1').toString(),
      maritalStatus: (json['maritalStatus'] ?? 'Menikah').toString(),
      businessTravel: BusinessTravel.fromJson(json['businessTravel'] as String?),
      performanceRating: (json['performanceRating'] as num?)?.toInt() ?? 3,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'role': role,
      'department': department,
      'age': age,
      'monthlyIncome': monthlyIncome,
      'overTime': overTime,
      'jobSatisfaction': jobSatisfaction,
      'environmentSatisfaction': environmentSatisfaction,
      'workLifeBalance': workLifeBalance,
      'yearsAtCompany': yearsAtCompany,
      'yearsSinceLastPromotion': yearsSinceLastPromotion,
      'distanceFromHome': distanceFromHome,
      'numCompaniesWorked': numCompaniesWorked,
      'jobLevel': jobLevel,
      'educationLevel': educationLevel,
      'maritalStatus': maritalStatus,
      'businessTravel': businessTravel.name,
      'performanceRating': performanceRating,
    };
  }

  Employee copyWith({
    String? id,
    String? name,
    String? role,
    String? department,
    int? age,
    int? monthlyIncome,
    bool? overTime,
    int? jobSatisfaction,
    int? environmentSatisfaction,
    int? workLifeBalance,
    int? yearsAtCompany,
    int? yearsSinceLastPromotion,
    int? distanceFromHome,
    int? numCompaniesWorked,
    int? jobLevel,
    String? educationLevel,
    String? maritalStatus,
    BusinessTravel? businessTravel,
    int? performanceRating,
  }) {
    return Employee(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      department: department ?? this.department,
      age: age ?? this.age,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      overTime: overTime ?? this.overTime,
      jobSatisfaction: jobSatisfaction ?? this.jobSatisfaction,
      environmentSatisfaction:
          environmentSatisfaction ?? this.environmentSatisfaction,
      workLifeBalance: workLifeBalance ?? this.workLifeBalance,
      yearsAtCompany: yearsAtCompany ?? this.yearsAtCompany,
      yearsSinceLastPromotion:
          yearsSinceLastPromotion ?? this.yearsSinceLastPromotion,
      distanceFromHome: distanceFromHome ?? this.distanceFromHome,
      numCompaniesWorked: numCompaniesWorked ?? this.numCompaniesWorked,
      jobLevel: jobLevel ?? this.jobLevel,
      educationLevel: educationLevel ?? this.educationLevel,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      businessTravel: businessTravel ?? this.businessTravel,
      performanceRating: performanceRating ?? this.performanceRating,
    );
  }
}

/// Kontribusi satu fitur terhadap prediksi turnover (positif = meningkatkan risiko).
class RiskFactorContribution {
  const RiskFactorContribution({
    required this.featureName,
    required this.displayValue,
    required this.impactScore,
    required this.isRiskIncreasing,
  });

  final String featureName;
  final String displayValue;
  final double impactScore; // Rentang -1.0 s.d. +1.0
  final bool isRiskIncreasing;

  factory RiskFactorContribution.fromJson(Map<String, dynamic> json) {
    return RiskFactorContribution(
      featureName: (json['featureName'] ?? '').toString(),
      displayValue: (json['displayValue'] ?? '').toString(),
      impactScore: (json['impactScore'] as num?)?.toDouble() ?? 0.0,
      isRiskIncreasing: json['isRiskIncreasing'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'featureName': featureName,
      'displayValue': displayValue,
      'impactScore': impactScore,
      'isRiskIncreasing': isRiskIncreasing,
    };
  }
}

/// Hasil prediksi lengkap dari model Random Forest.
class PredictionResult {
  const PredictionResult({
    required this.id,
    required this.employeeName,
    required this.department,
    required this.probability,
    required this.treesVotingTurnover,
    required this.riskLevel,
    required this.topFactors,
    required this.recommendations,
    required this.timestamp,
    required this.inputSnapshot,
  });

  final String id;
  final String employeeName;
  final String department;
  final double probability; // 0.0 - 1.0
  final int treesVotingTurnover; // 0 - 100 dari 100 decision trees
  final RiskLevel riskLevel;
  final List<RiskFactorContribution> topFactors;
  final List<String> recommendations;
  final DateTime timestamp;
  final Employee inputSnapshot;

  double get retentionProbability => (1.0 - probability).clamp(0.0, 1.0);

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    final factorsRaw = (json['topFactors'] as List<dynamic>?) ?? const [];
    final recsRaw = (json['recommendations'] as List<dynamic>?) ?? const [];
    final snapshotRaw = json['inputSnapshot'] as Map<String, dynamic>?;

    return PredictionResult(
      id: (json['id'] ?? '').toString(),
      employeeName: (json['employeeName'] ?? 'Kandidat Simulasi').toString(),
      department: (json['department'] ?? 'Engineering').toString(),
      probability: (json['probability'] as num?)?.toDouble() ?? 0.0,
      treesVotingTurnover:
          (json['treesVotingTurnover'] as num?)?.toInt() ?? 0,
      riskLevel: RiskLevel.fromJson(json['riskLevel'] as String?),
      topFactors: factorsRaw
          .whereType<Map<String, dynamic>>()
          .map(RiskFactorContribution.fromJson)
          .toList(),
      recommendations: recsRaw.map((e) => e.toString()).toList(),
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
          DateTime.now(),
      inputSnapshot: snapshotRaw != null
          ? Employee.fromJson(snapshotRaw)
          : const Employee(
              id: 'SIM',
              name: 'Kandidat Simulasi',
              role: 'Simulasi',
              department: 'Engineering',
              age: 28,
              monthlyIncome: 9000000,
              overTime: false,
              jobSatisfaction: 3,
              environmentSatisfaction: 3,
              workLifeBalance: 3,
              yearsAtCompany: 2,
              yearsSinceLastPromotion: 1,
              distanceFromHome: 10,
              numCompaniesWorked: 1,
              jobLevel: 2,
              educationLevel: 'S1',
              maritalStatus: 'Menikah',
              businessTravel: BusinessTravel.travelRarely,
              performanceRating: 3,
            ),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'employeeId': inputSnapshot.id.startsWith('SIM-') ? null : inputSnapshot.id,
      'employeeName': employeeName,
      'department': department,
      'probability': probability,
      'treesVotingTurnover': treesVotingTurnover,
      'riskLevel': riskLevel.name,
      'topFactors': topFactors.map((e) => e.toJson()).toList(),
      'recommendations': recommendations,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'inputSnapshot': inputSnapshot.toJson(),
    };
  }
}

/// Titik data bulanan untuk grafik tren retensi vs turnover.
class MonthlyTurnoverPoint {
  const MonthlyTurnoverPoint({
    this.id = 0,
    this.monthOrder = 0,
    required this.monthLabel,
    required this.turnoverRate,
    required this.retentionRate,
  });

  final int id;
  final int monthOrder;
  final String monthLabel;
  final double turnoverRate;
  final double retentionRate;

  factory MonthlyTurnoverPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyTurnoverPoint(
      id: (json['id'] as num?)?.toInt() ?? 0,
      monthOrder: (json['monthOrder'] as num?)?.toInt() ?? 0,
      monthLabel: (json['monthLabel'] ?? '').toString(),
      turnoverRate: (json['turnoverRate'] as num?)?.toDouble() ?? 0.0,
      retentionRate: (json['retentionRate'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Data Master Departemen dari tabel `departments` PostgreSQL.
class DepartmentMaster {
  const DepartmentMaster({
    required this.id,
    required this.name,
    required this.description,
  });

  final int id;
  final String name;
  final String description;

  factory DepartmentMaster.fromJson(Map<String, dynamic> json) {
    return DepartmentMaster(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

/// Item feature importance global dari model Random Forest.
class FeatureImportanceItem {
  const FeatureImportanceItem({
    required this.featureName,
    required this.importancePercent,
    required this.description,
  });

  final String featureName;
  final double importancePercent;
  final String description;

  factory FeatureImportanceItem.fromJson(Map<String, dynamic> json) {
    return FeatureImportanceItem(
      featureName: (json['featureName'] ?? '').toString(),
      importancePercent: (json['importancePercent'] as num?)?.toDouble() ?? 0.0,
      description: (json['description'] ?? '').toString(),
    );
  }
}

/// Metadata & metrik evaluasi model Random Forest (disinkronkan dari PostgreSQL).
class ModelMetadata {
  const ModelMetadata({
    this.modelName = 'Random Forest Classifier',
    this.version = 'v2.1',
    this.nEstimators = 100,
    this.maxDepth = 12,
    this.criterion = 'Gini Impurity',
    this.datasetName = 'IBM HR Attrition (Split 80/20)',
    this.totalSamples = 1470,
    this.accuracy = 89.5,
    this.precisionScore = 84.2,
    this.recallScore = 81.6,
    this.f1Score = 82.9,
    this.rocAuc = 0.91,
    this.confusionTn = 238,
    this.confusionFp = 14,
    this.confusionFn = 17,
    this.confusionTp = 25,
  });

  final String modelName;
  final String version;
  final int nEstimators;
  final int maxDepth;
  final String criterion;
  final String datasetName;
  final int totalSamples;
  final double accuracy;
  final double precisionScore;
  final double recallScore;
  final double f1Score;
  final double rocAuc;
  final int confusionTn;
  final int confusionFp;
  final int confusionFn;
  final int confusionTp;

  int get testSampleCount => confusionTn + confusionFp + confusionFn + confusionTp;

  factory ModelMetadata.fromJson(Map<String, dynamic> json) {
    return ModelMetadata(
      modelName: (json['modelName'] ?? 'Random Forest Classifier').toString(),
      version: (json['version'] ?? 'v2.1').toString(),
      nEstimators: (json['nEstimators'] as num?)?.toInt() ?? 100,
      maxDepth: (json['maxDepth'] as num?)?.toInt() ?? 12,
      criterion: (json['criterion'] ?? 'Gini Impurity').toString(),
      datasetName:
          (json['datasetName'] ?? 'IBM HR Attrition (Split 80/20)').toString(),
      totalSamples: (json['totalSamples'] as num?)?.toInt() ?? 1470,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 89.5,
      precisionScore: (json['precisionScore'] as num?)?.toDouble() ?? 84.2,
      recallScore: (json['recallScore'] as num?)?.toDouble() ?? 81.6,
      f1Score: (json['f1Score'] as num?)?.toDouble() ?? 82.9,
      rocAuc: (json['rocAuc'] as num?)?.toDouble() ?? 0.91,
      confusionTn: (json['confusionTn'] as num?)?.toInt() ?? 238,
      confusionFp: (json['confusionFp'] as num?)?.toInt() ?? 14,
      confusionFn: (json['confusionFn'] as num?)?.toInt() ?? 17,
      confusionTp: (json['confusionTp'] as num?)?.toInt() ?? 25,
    );
  }
}

/// Statistik risiko agregat per departemen.
class DepartmentRiskStat {
  const DepartmentRiskStat({
    required this.department,
    required this.totalEmployees,
    required this.highRiskCount,
    required this.avgTurnoverRisk,
  });

  final String department;
  final int totalEmployees;
  final int highRiskCount;
  final double avgTurnoverRisk;
}

/// Model notifikasi Firebase (disimpan di Cloud Firestore collection `notifications`
/// dan diterima via Firebase Cloud Messaging / FCM).
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.recipientEmail,
  });

  final String id;
  final String title;
  final String body;
  final String type; // 'turnover_alert', 'auth_email', 'system'
  final bool isRead;
  final DateTime createdAt;
  final String? recipientEmail;

  factory AppNotificationItem.fromMap(String id, Map<String, dynamic> map) {
    final rawTime = map['createdAt'];
    DateTime parsedTime = DateTime.now();
    if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else if (rawTime != null && rawTime.runtimeType.toString() == 'Timestamp') {
      try {
        parsedTime = (rawTime as dynamic).toDate() as DateTime;
      } catch (_) {}
    }

    return AppNotificationItem(
      id: id,
      title: (map['title'] ?? 'Notifikasi HRIS').toString(),
      body: (map['body'] ?? '').toString(),
      type: (map['type'] ?? 'system').toString(),
      isRead: map['isRead'] == true,
      createdAt: parsedTime,
      recipientEmail: map['recipientEmail']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'title': title,
      'body': body,
      'type': type,
      'isRead': isRead,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'recipientEmail': recipientEmail,
    };
  }
}

/// Model catatan tindak lanjut retensi HR yang disimpan di Cloud Firestore
/// (`retention_logs`) dan ditampilkan sebagai output real-time di aplikasi mobile.
class RetentionLogItem {
  const RetentionLogItem({
    required this.id,
    required this.employeeName,
    required this.department,
    required this.actionType,
    required this.note,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String employeeName;
  final String department;
  final String actionType;
  final String note;
  final String createdBy;
  final DateTime createdAt;

  factory RetentionLogItem.fromMap(String id, Map<String, dynamic> map) {
    final rawTime = map['createdAt'];
    DateTime parsedTime = DateTime.now();
    if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else if (rawTime != null && rawTime.runtimeType.toString() == 'Timestamp') {
      try {
        parsedTime = (rawTime as dynamic).toDate() as DateTime;
      } catch (_) {}
    }

    return RetentionLogItem(
      id: id,
      employeeName: (map['employeeName'] ?? '').toString(),
      department: (map['department'] ?? '').toString(),
      actionType: (map['actionType'] ?? 'Stay Interview').toString(),
      note: (map['note'] ?? '').toString(),
      createdBy: (map['createdBy'] ?? 'HR Admin').toString(),
      createdAt: parsedTime,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'employeeName': employeeName,
      'department': department,
      'actionType': actionType,
      'note': note,
      'createdBy': createdBy,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }
}
