import 'dart:math' as math;
import '../models/hr_models.dart';

/// Layanan prediksi turnover menggunakan simulasi ensemble Random Forest (100 trees)
/// berbasis pola fitur dataset IBM HR Attrition.
///
/// Catatan integrasi backend:
/// Method [predict] dapat langsung diganti atau dibungkus dengan panggilan HTTP
/// ke backend ML (mis. FastAPI/Flask `POST /api/v1/predict/turnover`) tanpa
/// mengubah UI layer.
class RandomForestService {
  RandomForestService._();

  static PredictionResult predict(
    Employee emp, {
    double highThreshold = 0.65,
    double mediumThreshold = 0.35,
  }) {
    // 10 rule decision trees berbobot (total 100 suara proporsional)
    // yang merepresentasikan pola pemisahan (Gini splits) Random Forest pada IBM HR.
    final treeVotes = <double>[
      // Tree 1: Lembur + Kepuasan Kerja
      emp.overTime
          ? (emp.jobSatisfaction <= 2 ? 0.92 : 0.64)
          : (emp.jobSatisfaction <= 1 ? 0.45 : 0.14),

      // Tree 2: Kompensasi relatif terhadap Level Jabatan
      _incomeTreeVote(emp.monthlyIncome, emp.jobLevel),

      // Tree 3: Masa Kerja & Stagnasi Promosi
      emp.yearsAtCompany <= 2
          ? (emp.overTime ? 0.85 : 0.56)
          : (emp.yearsSinceLastPromotion >= 4 ? 0.62 : 0.18),

      // Tree 4: Work-Life Balance & Perjalanan Dinas
      emp.workLifeBalance <= 2
          ? (emp.businessTravel == BusinessTravel.travelFrequently ? 0.88 : 0.62)
          : (emp.businessTravel == BusinessTravel.travelFrequently ? 0.42 : 0.16),

      // Tree 5: Usia & Mobilitas Karier
      emp.age < 28
          ? (emp.numCompaniesWorked >= 3 ? 0.78 : 0.48)
          : (emp.age >= 40 ? 0.15 : 0.30),

      // Tree 6: Kepuasan Lingkungan & Jarak Rumah
      emp.environmentSatisfaction <= 2
          ? (emp.distanceFromHome >= 15 ? 0.82 : 0.58)
          : (emp.distanceFromHome >= 22 ? 0.46 : 0.17),

      // Tree 7: Kombinasi Lembur + Work-Life Balance + Gaji
      (emp.overTime && emp.workLifeBalance <= 2 && emp.monthlyIncome < 9000000)
          ? 0.94
          : (!emp.overTime && emp.monthlyIncome >= 14000000 ? 0.12 : 0.38),

      // Tree 8: Job Level & Tenure Stability
      emp.jobLevel == 1
          ? (emp.yearsAtCompany <= 3 ? 0.72 : 0.42)
          : (emp.jobLevel >= 4 ? 0.14 : 0.28),

      // Tree 9: Riwayat Pindah Perusahaan + Kepuasan Kerja
      emp.numCompaniesWorked >= 4
          ? (emp.jobSatisfaction <= 2 ? 0.84 : 0.52)
          : (emp.jobSatisfaction == 4 ? 0.12 : 0.28),

      // Tree 10: Departemen Sales/Operations pressure + OverTime
      (emp.department == 'Sales' || emp.department == 'Operations')
          ? (emp.overTime ? 0.78 : 0.36)
          : (emp.overTime ? 0.58 : 0.20),
    ];

    final rawProbability =
        treeVotes.reduce((a, b) => a + b) / treeVotes.length;
    final probability = rawProbability.clamp(0.05, 0.96);
    final treesVotingTurnover = (probability * 100).round().clamp(1, 99);

    final RiskLevel riskLevel;
    if (probability >= highThreshold) {
      riskLevel = RiskLevel.high;
    } else if (probability >= mediumThreshold) {
      riskLevel = RiskLevel.medium;
    } else {
      riskLevel = RiskLevel.low;
    }

    final factors = _computeTopFactors(emp);
    final recommendations = _buildRecommendations(emp, riskLevel);

    return PredictionResult(
      id: 'PRED-${emp.id}-${DateTime.now().millisecondsSinceEpoch % 10000}',
      employeeName: emp.name.trim().isEmpty ? 'Kandidat Simulasi' : emp.name,
      department: emp.department,
      probability: probability,
      treesVotingTurnover: treesVotingTurnover,
      riskLevel: riskLevel,
      topFactors: factors,
      recommendations: recommendations,
      timestamp: DateTime.now(),
      inputSnapshot: emp,
    );
  }

  static double _incomeTreeVote(int monthlyIncome, int jobLevel) {
    final expectedBase = 5500000 + (jobLevel - 1) * 4500000;
    final ratio = monthlyIncome / expectedBase;
    if (ratio < 0.75) return 0.86;
    if (ratio < 0.95) return 0.54;
    if (ratio < 1.2) return 0.28;
    return 0.12;
  }

  static List<RiskFactorContribution> _computeTopFactors(Employee emp) {
    final expectedBase = 5500000 + (emp.jobLevel - 1) * 4500000;
    final incomeRatio = emp.monthlyIncome / expectedBase;
    final incomeImpact = ((1.0 - incomeRatio) * 0.65).clamp(-0.45, 0.55);

    final candidates = <RiskFactorContribution>[
      RiskFactorContribution(
        featureName: 'Status Lembur (OverTime)',
        displayValue: emp.overTime ? 'Ya (Aktif)' : 'Tidak',
        impactScore: emp.overTime ? 0.52 : -0.28,
        isRiskIncreasing: emp.overTime,
      ),
      RiskFactorContribution(
        featureName: 'Pendapatan Bulanan',
        displayValue: 'Rp ${_formatMillions(emp.monthlyIncome)}',
        impactScore: incomeImpact,
        isRiskIncreasing: incomeImpact > 0.05,
      ),
      RiskFactorContribution(
        featureName: 'Kepuasan Kerja',
        displayValue: '${emp.jobSatisfaction} / 4',
        impactScore: ((2.6 - emp.jobSatisfaction) * 0.24).clamp(-0.38, 0.45),
        isRiskIncreasing: emp.jobSatisfaction <= 2,
      ),
      RiskFactorContribution(
        featureName: 'Work-Life Balance',
        displayValue: '${emp.workLifeBalance} / 4',
        impactScore: ((2.5 - emp.workLifeBalance) * 0.22).clamp(-0.32, 0.42),
        isRiskIncreasing: emp.workLifeBalance <= 2,
      ),
      RiskFactorContribution(
        featureName: 'Masa Kerja',
        displayValue: '${emp.yearsAtCompany} tahun',
        impactScore: emp.yearsAtCompany <= 2
            ? 0.30
            : (emp.yearsAtCompany >= 6 ? -0.30 : -0.08),
        isRiskIncreasing: emp.yearsAtCompany <= 2,
      ),
      RiskFactorContribution(
        featureName: 'Kepuasan Lingkungan',
        displayValue: '${emp.environmentSatisfaction} / 4',
        impactScore:
            ((2.5 - emp.environmentSatisfaction) * 0.18).clamp(-0.28, 0.36),
        isRiskIncreasing: emp.environmentSatisfaction <= 2,
      ),
      RiskFactorContribution(
        featureName: 'Jarak ke Kantor',
        displayValue: '${emp.distanceFromHome} km',
        impactScore: emp.distanceFromHome >= 18
            ? 0.28
            : (emp.distanceFromHome <= 6 ? -0.15 : 0.05),
        isRiskIncreasing: emp.distanceFromHome >= 15,
      ),
      RiskFactorContribution(
        featureName: 'Jeda Promosi Terakhir',
        displayValue: '${emp.yearsSinceLastPromotion} tahun',
        impactScore: emp.yearsSinceLastPromotion >= 4 ? 0.27 : -0.10,
        isRiskIncreasing: emp.yearsSinceLastPromotion >= 4,
      ),
    ];

    candidates.sort(
      (a, b) => b.impactScore.abs().compareTo(a.impactScore.abs()),
    );
    return candidates.take(5).toList();
  }

  static List<String> _buildRecommendations(Employee emp, RiskLevel riskLevel) {
    final recs = <String>[];

    if (emp.overTime) {
      recs.add(
        'Redistribusi beban kerja dan batasi jam lembur berlebih untuk menekan kelelahan (burnout).',
      );
    }

    final expectedBase = 5500000 + (emp.jobLevel - 1) * 4500000;
    if (emp.monthlyIncome < expectedBase * 0.92) {
      recs.add(
        'Lakukan peninjauan kompensasi (salary benchmarking) atau skema insentif berbasis kinerja.',
      );
    }

    if (emp.jobSatisfaction <= 2 || emp.environmentSatisfaction <= 2) {
      recs.add(
        'Jadwalkan sesi 1-on-1 stay interview dengan manajer & HRBP untuk menggali hambatan kepuasan kerja.',
      );
    }

    if (emp.workLifeBalance <= 2 || emp.distanceFromHome >= 18) {
      recs.add(
        'Pertimbangkan kebijakan kerja hybrid/fleksibel (WFH 2 hari/minggu) untuk meringankan beban komuter.',
      );
    }

    if (emp.yearsSinceLastPromotion >= 3) {
      recs.add(
        'Susun rencana pengembangan karier (Individual Development Plan) dan evaluasi kesiapan promosi.',
      );
    }

    if (recs.isEmpty) {
      if (riskLevel == RiskLevel.low) {
        recs.add(
          'Pertahankan keterlibatan melalui program apresiasi berkala dan peluang mentoring lintas tim.',
        );
        recs.add(
          'Lakukan check-in kepuasan triwulanan untuk menjaga stabilitas retensi tetap tinggi.',
        );
      } else {
        recs.add(
          'Pantau beban proyek dan lakukan survei keterlibatan (pulse survey) dalam 30 hari ke depan.',
        );
      }
    }

    return recs.take(4).toList();
  }

  static String _formatMillions(int amount) {
    final jt = amount / 1000000.0;
    return '${jt.toStringAsFixed(jt == jt.roundToDouble() ? 0 : 1)} jt';
  }

  /// Menghitung rata-rata akurasi/stat yang konsisten dari daftar karyawan.
  static double averageProbability(List<PredictionResult> results) {
    if (results.isEmpty) return 0;
    final sum = results.fold<double>(0, (acc, item) => acc + item.probability);
    return math.min(1.0, math.max(0.0, sum / results.length));
  }
}
