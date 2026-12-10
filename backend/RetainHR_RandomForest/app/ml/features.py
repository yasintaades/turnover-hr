"""Definisi fitur model Random Forest RetainHR.

Modul ini dipakai bersama oleh skrip pelatihan (scripts/train_random_forest.py)
dan oleh layanan prediksi (app/ml/random_forest.py), sehingga urutan dan cara
encoding fitur saat pelatihan dijamin sama dengan saat inferensi.

Dataset acuan: IBM HR Analytics Employee Attrition (1.470 baris). Satuan di
dataset berbeda dengan satuan di aplikasi, sehingga dikonversi di sini:
- MonthlyIncome (USD/bulan)  <- monthly_income (Rupiah) / INCOME_IDR_PER_UNIT
- DistanceFromHome (mil)     <- distance_from_home (km) / KM_PER_MILE
"""
from __future__ import annotations

import numpy as np
import pandas as pd

# Skala kesetaraan gaji: rentang gaji IBM (1.009–19.999) dipetakan ke rentang
# gaji aplikasi (± Rp1,5 jt – Rp30 jt). Ini skala daya beli, bukan kurs harian.
INCOME_IDR_PER_UNIT = 1500
KM_PER_MILE = 1.609

TRAVEL_CODES = {"Tidak Pernah": 0, "Jarang": 1, "Sering": 2}
IBM_TRAVEL = {"Non-Travel": 0, "Travel_Rarely": 1, "Travel_Frequently": 2}
IBM_MARITAL = {"Single": "Lajang", "Married": "Menikah", "Divorced": "Cerai"}

# (nama kolom model, label tampilan, catatan untuk HR)
FEATURES: list[tuple[str, str, str]] = [
    ("OverTime", "Status Lembur (OverTime)", "Intensitas kerja lembur, pemicu utama kelelahan."),
    ("MonthlyIncome", "Gaji Bulanan", "Kesesuaian kompensasi terhadap level jabatan & pasar."),
    ("Age", "Usia", "Karyawan muda cenderung lebih aktif mencari peluang baru."),
    ("YearsAtCompany", "Masa Kerja", "Karyawan dengan masa kerja singkat lebih mudah berpindah."),
    ("JobLevel", "Level Jabatan", "Level jabatan rendah berkorelasi dengan turnover lebih tinggi."),
    ("JobSatisfaction", "Kepuasan Kerja", "Skor kepuasan terhadap peran & tanggung jawab harian."),
    ("EnvironmentSatisfaction", "Kepuasan Lingkungan", "Kenyamanan lingkungan dan budaya kerja."),
    ("WorkLifeBalance", "Work-Life Balance", "Keseimbangan beban kerja dan kehidupan pribadi."),
    ("DistanceFromHome", "Jarak ke Kantor", "Jarak tempuh komuter harian."),
    ("BusinessTravel", "Perjalanan Dinas", "Frekuensi perjalanan dinas."),
    ("YearsSinceLastPromotion", "Jeda Promosi", "Stagnasi jenjang karier."),
    ("NumCompaniesWorked", "Jumlah Perusahaan Sebelumnya", "Riwayat berpindah kerja."),
    ("MaritalSingle", "Status Lajang", "Karyawan lajang memiliki mobilitas lebih tinggi."),
    ("MaritalDivorced", "Status Cerai", "Status pernikahan cerai."),
]
FEATURE_NAMES = [f[0] for f in FEATURES]
FEATURE_LABELS = {f[0]: f[1] for f in FEATURES}
FEATURE_NOTES = {f[0]: f[2] for f in FEATURES}

TARGET = "Attrition"


def frame_from_ibm(df: pd.DataFrame) -> tuple[pd.DataFrame, pd.Series]:
    """Mengubah dataset IBM mentah menjadi matriks fitur + label (1 = keluar)."""
    x = pd.DataFrame({
        "OverTime": (df["OverTime"] == "Yes").astype(int),
        "MonthlyIncome": df["MonthlyIncome"].astype(float),
        "Age": df["Age"].astype(float),
        "YearsAtCompany": df["YearsAtCompany"].astype(float),
        "JobLevel": df["JobLevel"].astype(float),
        "JobSatisfaction": df["JobSatisfaction"].astype(float),
        "EnvironmentSatisfaction": df["EnvironmentSatisfaction"].astype(float),
        "WorkLifeBalance": df["WorkLifeBalance"].astype(float),
        "DistanceFromHome": df["DistanceFromHome"].astype(float),
        "BusinessTravel": df["BusinessTravel"].map(IBM_TRAVEL).astype(float),
        "YearsSinceLastPromotion": df["YearsSinceLastPromotion"].astype(float),
        "NumCompaniesWorked": df["NumCompaniesWorked"].astype(float),
        "MaritalSingle": (df["MaritalStatus"] == "Single").astype(int),
        "MaritalDivorced": (df["MaritalStatus"] == "Divorced").astype(int),
    })[FEATURE_NAMES]
    if x.isna().any().any():
        raise ValueError("Dataset mengandung nilai kategori yang tidak dikenal")
    y = (df[TARGET] == "Yes").astype(int)
    return x, y


def vector_from_app(data: dict) -> np.ndarray:
    """Mengubah atribut karyawan dari aplikasi menjadi satu baris fitur model."""
    row = {
        "OverTime": 1.0 if data["overtime"] else 0.0,
        "MonthlyIncome": data["monthly_income"] / INCOME_IDR_PER_UNIT,
        "Age": float(data["age"]),
        "YearsAtCompany": float(data["years_at_company"]),
        "JobLevel": float(data["job_level"]),
        "JobSatisfaction": float(data["job_satisfaction"]),
        "EnvironmentSatisfaction": float(data["environment_satisfaction"]),
        "WorkLifeBalance": float(data["work_life_balance"]),
        "DistanceFromHome": data["distance_from_home"] / KM_PER_MILE,
        "BusinessTravel": float(TRAVEL_CODES[data["business_travel"]]),
        "YearsSinceLastPromotion": float(data["years_since_last_promotion"]),
        "NumCompaniesWorked": float(data["num_companies_worked"]),
        "MaritalSingle": 1.0 if data["marital_status"] == "Lajang" else 0.0,
        "MaritalDivorced": 1.0 if data["marital_status"] == "Cerai" else 0.0,
    }
    return np.array([[row[name] for name in FEATURE_NAMES]], dtype=np.float64)
