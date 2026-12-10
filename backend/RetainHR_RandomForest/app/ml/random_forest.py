"""RandomForestService: prediksi turnover dengan model scikit-learn terlatih.

Model dibuat oleh scripts/train_random_forest.py dan dimuat dari
models/random_forest_ibm_hr_v2.joblib.

- risk_score   : probabilitas kelas turnover (rata-rata probabilitas 100 pohon).
- votes        : jumlah pohon yang, secara individual, memilih kelas turnover.
- factors      : kontribusi fitur untuk karyawan ini, dihitung dengan
                 dekomposisi jalur keputusan (Saabas / tree interpreter):
                 setiap percabangan yang dilalui mengubah probabilitas
                 turnover, dan perubahan itu diatribusikan ke fitur yang
                 dipakai untuk membelah. Jumlah semua kontribusi + bias
                 = risk_score, sehingga penjelasannya konsisten dengan skor.
"""
from __future__ import annotations

import logging
from functools import lru_cache
from pathlib import Path

import joblib
import numpy as np
import sklearn

from app.ml.features import FEATURE_LABELS, FEATURE_NAMES, vector_from_app

logger = logging.getLogger(__name__)

MODEL_PATH = Path(__file__).resolve().parents[2] / "models" / "random_forest_ibm_hr_v2.joblib"


class ModelNotReady(RuntimeError):
    pass


@lru_cache
def load_bundle() -> dict:
    if not MODEL_PATH.exists():
        raise ModelNotReady(
            "Model belum dilatih. Jalankan: python -m scripts.train_random_forest"
        )
    bundle = joblib.load(MODEL_PATH)
    if bundle["feature_names"] != FEATURE_NAMES:
        raise ModelNotReady("Fitur model tidak cocok dengan app/ml/features.py, latih ulang model")
    trained_with = bundle["info"]["sklearn_version"]
    if trained_with != sklearn.__version__:
        logger.warning("Model dilatih dengan scikit-learn %s, runtime %s", trained_with, sklearn.__version__)
    return bundle


def model_status() -> dict:
    try:
        info = load_bundle()["info"]
        return {"status": "loaded", "file": info["file"], "trained_at": info["trained_at"], "roc_auc": info["roc_auc"]}
    except ModelNotReady as error:
        return {"status": "missing", "detail": str(error)}


def _contributions(model, x: np.ndarray) -> np.ndarray:
    """Rata-rata kontribusi setiap fitur terhadap probabilitas turnover."""
    total = np.zeros(x.shape[1])
    for tree in model.estimators_:
        t = tree.tree_
        values = t.value[:, 0, :]
        proba = values[:, 1] / values.sum(axis=1)
        path = tree.decision_path(x).indices  # urut dari akar ke daun
        for parent, child in zip(path[:-1], path[1:]):
            total[t.feature[parent]] += proba[child] - proba[parent]
    return total / len(model.estimators_)


def _rupiah(value: float) -> str:
    return "Rp" + f"{round(value):,}".replace(",", ".")


def _display_value(name: str, data: dict) -> str:
    return {
        "OverTime": "Ya (Aktif)" if data["overtime"] else "Tidak",
        "MonthlyIncome": _rupiah(data["monthly_income"]),
        "Age": f"{data['age']} tahun",
        "YearsAtCompany": f"{data['years_at_company']} tahun",
        "JobLevel": f"Level {data['job_level']}/5",
        "JobSatisfaction": f"{data['job_satisfaction']}/4",
        "EnvironmentSatisfaction": f"{data['environment_satisfaction']}/4",
        "WorkLifeBalance": f"{data['work_life_balance']}/4",
        "DistanceFromHome": f"{data['distance_from_home']} km",
        "BusinessTravel": data["business_travel"],
        "YearsSinceLastPromotion": f"{data['years_since_last_promotion']} tahun",
        "NumCompaniesWorked": f"{data['num_companies_worked']} perusahaan",
        "MaritalStatus": data["marital_status"],
    }[name]


def _factors(contrib: np.ndarray, data: dict, top: int = 5) -> list[dict]:
    by_name = dict(zip(FEATURE_NAMES, contrib))
    # Dua kolom dummy status pernikahan digabung menjadi satu faktor.
    by_name["MaritalStatus"] = by_name.pop("MaritalSingle") + by_name.pop("MaritalDivorced")
    ranked = sorted(by_name.items(), key=lambda kv: -abs(kv[1]))[:top]
    largest = max((abs(v) for _, v in ranked), default=0) or 1.0
    return [
        {
            "feature": name,
            "label": "Status Pernikahan" if name == "MaritalStatus" else FEATURE_LABELS[name],
            "value": _display_value(name, data),
            "direction": "up" if value > 0 else "down",
            "impact": round(float(value) * 100, 1),
            "weight": round(abs(float(value)) / largest, 3),
        }
        for name, value in ranked
    ]


_RECOMMENDATIONS = {
    "OverTime": "Redistribusi beban kerja dan batasi jam lembur berlebih untuk menekan kelelahan (burnout).",
    "MonthlyIncome": "Lakukan peninjauan kompensasi (salary benchmarking) atau skema insentif berbasis kinerja.",
    "JobLevel": "Susun jalur karier yang jelas dan evaluasi kelayakan kenaikan level jabatan.",
    "YearsSinceLastPromotion": "Susun rencana pengembangan karier dan evaluasi kelayakan promosi pada siklus berikutnya.",
    "JobSatisfaction": "Jadwalkan sesi 1-on-1 stay interview dengan manajer & HRBP untuk menggali hambatan kepuasan kerja.",
    "EnvironmentSatisfaction": "Evaluasi lingkungan dan dinamika tim melalui survei keterlibatan.",
    "WorkLifeBalance": "Pertimbangkan kebijakan kerja hybrid/fleksibel (WFH 2 hari/minggu) untuk menjaga work-life balance.",
    "DistanceFromHome": "Pertimbangkan kerja hybrid atau tunjangan transportasi untuk meringankan beban komuter.",
    "BusinessTravel": "Kurangi frekuensi perjalanan dinas atau rotasikan penugasannya dalam tim.",
    "YearsAtCompany": "Perkuat program onboarding, mentoring, dan pendampingan karyawan baru.",
    "Age": "Tawarkan program pengembangan dan pelatihan untuk karyawan di awal karier.",
    "NumCompaniesWorked": "Bangun keterikatan melalui proyek bermakna dan pengakuan kinerja rutin.",
    "MaritalStatus": "Libatkan karyawan dalam program komunitas dan pengembangan diri di luar pekerjaan.",
}


def _recommendations(factors: list[dict]) -> list[str]:
    recs = [_RECOMMENDATIONS[f["feature"]] for f in factors if f["direction"] == "up"][:4]
    return recs or ["Pertahankan keterlibatan melalui program pengakuan kinerja dan evaluasi berkala."]


def categorize(percent: float, high: float = 65, medium: float = 35) -> str:
    if percent >= high:
        return "Tinggi"
    if percent >= medium:
        return "Sedang"
    return "Rendah"


def predict(data: dict, high: float = 65, medium: float = 35) -> dict:
    bundle = load_bundle()
    model = bundle["model"]
    x = vector_from_app(data)
    tree_proba = np.array([tree.predict_proba(x)[0, 1] for tree in model.estimators_])
    score = float(tree_proba.mean())
    percent = round(score * 100)
    factors = _factors(_contributions(model, x), data)
    return {
        "risk_score": round(score, 3),
        "risk_percent": percent,
        "votes": int((tree_proba >= 0.5).sum()),
        "total_trees": len(model.estimators_),
        "retention_probability": round(1 - score, 3),
        "category": categorize(percent, high, medium),
        "predicted_turnover": score >= bundle["threshold"],
        "factors": factors,
        "recommendations": _recommendations(factors),
        "model": f"{bundle['info']['file']} (v{bundle['info']['version']})",
    }
