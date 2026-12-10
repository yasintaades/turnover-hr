# RetainHR – Model Random Forest Prediksi Turnover

Model Random Forest Classifier (scikit-learn) untuk memprediksi risiko karyawan keluar, dilatih pada dataset **IBM HR Analytics Employee Attrition** (1.470 karyawan, 237 keluar / 16,1%).

## Isi

| File | Fungsi |
|---|---|
| `scripts/train_random_forest.py` | Melatih, mengevaluasi, dan menyimpan model |
| `app/ml/features.py` | Definisi 13 fitur + konversi satuan aplikasi (Rupiah, km) ke dataset (USD, mil). Dipakai bersama oleh training dan prediksi |
| `app/ml/random_forest.py` | Memuat model, prediksi, jumlah suara pohon, dan penjelasan faktor per karyawan |
| `models/random_forest_ibm_hr_v2.joblib` | Model hasil training (siap pakai) |
| `models/random_forest_ibm_hr_v2.metrics.json` | Metrik evaluasi lengkap |
| `data/ibm_hr_attrition.csv` | Dataset |
| `tests/test_model.py` | 20 test otomatis |

## Cara pakai

```
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
.venv\Scripts\python -m scripts.train_random_forest --no-firestore   # latih ulang (opsional)
.venv\Scripts\python -m pytest -q tests                              # jalankan test
```

Contoh prediksi:

```python
from app.ml.random_forest import predict
hasil = predict({
    "monthly_income": 7_500_000, "overtime": True, "age": 26, "job_level": 2,
    "job_satisfaction": 1, "environment_satisfaction": 2, "work_life_balance": 1,
    "years_at_company": 1, "distance_from_home": 24, "business_travel": "Jarang",
    "years_since_last_promotion": 1, "marital_status": "Lajang", "num_companies_worked": 3,
})
print(hasil["risk_percent"], hasil["votes"], hasil["category"], hasil["factors"])
```

Jalankan perintah dari folder ini (folder yang berisi `app/` dan `scripts/`).

## Metodologi

1. Split 80/20 *stratified* (`random_state=42`): 1.176 data latih, 294 data uji.
2. Hyperparameter: 100 pohon, `max_depth=12`, Gini, `min_samples_leaf=2`, `max_features="sqrt"`, `class_weight="balanced_subsample"` (data tidak seimbang).
3. Validasi silang 5-fold pada data latih. Ambang keputusan (0,370) dipilih dari prediksi *out-of-fold* (F1 maksimum), bukan dari data uji, agar tidak bocor.
4. Evaluasi akhir pada data uji. *Feature importance* memakai *permutation importance* (ROC-AUC).
5. Penjelasan per karyawan memakai dekomposisi jalur keputusan pohon (*tree interpreter*): nilai dasar + jumlah kontribusi = probabilitas model (diuji otomatis).

## Hasil (data uji, 294 sampel)

| Metrik | Nilai |
|---|---|
| ROC-AUC | 0,823 |
| CV ROC-AUC (5-fold) | 0,787 ± 0,04 |
| Akurasi | 82,7% |
| Precision / Recall / F1 (kelas keluar) | 45,5% / 42,6% / 44,0% |
| Confusion matrix | TN 223, FP 24, FN 27, TP 20 |
| Pembanding Logistic Regression | ROC-AUC 0,813 |

Fitur terpenting: OverTime 39,7%, status lajang 10,7%, masa kerja 7,1%, kepuasan kerja 7,0%, gaji 6,9%, level jabatan 6,8%.

Catatan: ROC-AUC data latih 0,999 jauh di atas data uji, artinya pohon menghafal data latih (*overfitting*). Angka yang dilaporkan adalah angka data uji. Bisa dicoba menurunkan `max_depth` (mis. 6–8) atau menaikkan `min_samples_leaf` lalu bandingkan CV ROC-AUC-nya.
