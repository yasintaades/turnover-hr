r"""Melatih model Random Forest prediksi turnover dari dataset IBM HR Attrition.

Jalankan dari folder hris-be:
    .venv\Scripts\python -m scripts.train_random_forest            # latih + tulis ke Firestore
    .venv\Scripts\python -m scripts.train_random_forest --no-firestore

Keluaran:
    models/random_forest_ibm_hr_v2.joblib        bundel model + metadata
    models/random_forest_ibm_hr_v2.metrics.json  metrik evaluasi (mudah dibaca)
    Firestore model_info/random_forest_v2        metrik untuk tab Model RF

Metodologi:
1. Split 80/20 stratified (random_state=42). Data uji tidak dipakai sampai
   evaluasi akhir.
2. 5-fold stratified cross-validation pada data latih untuk ROC-AUC dan
   prediksi out-of-fold. Ambang keputusan dipilih dari prediksi out-of-fold
   (F1 kelas turnover maksimum), bukan dari data uji, agar tidak terjadi
   kebocoran data.
3. Model dilatih pada seluruh data latih lalu dievaluasi pada data uji.
4. Feature importance memakai permutation importance (ROC-AUC) pada data uji.
"""
from __future__ import annotations

import argparse
import json
from datetime import datetime, timezone
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import sklearn
from sklearn.ensemble import RandomForestClassifier
from sklearn.inspection import permutation_importance
from sklearn.metrics import (
    accuracy_score,
    confusion_matrix,
    f1_score,
    precision_recall_curve,
    precision_score,
    recall_score,
    roc_auc_score,
)
from sklearn.model_selection import StratifiedKFold, cross_val_predict, train_test_split

from app.ml.features import FEATURE_LABELS, FEATURE_NAMES, FEATURE_NOTES, frame_from_ibm

ROOT = Path(__file__).resolve().parents[1]
DATASET = ROOT / "data" / "ibm_hr_attrition.csv"
MODEL_DIR = ROOT / "models"
MODEL_NAME = "random_forest_ibm_hr_v2"
MODEL_VERSION = "2.1"
SEED = 42

PARAMS = {
    "n_estimators": 100,
    "max_depth": 12,
    "criterion": "gini",
    "min_samples_leaf": 2,
    "max_features": "sqrt",
    "class_weight": "balanced_subsample",
    "random_state": SEED,
    "n_jobs": -1,
}


def best_threshold(y_true: np.ndarray, proba: np.ndarray) -> float:
    precision, recall, thresholds = precision_recall_curve(y_true, proba)
    f1 = 2 * precision * recall / np.clip(precision + recall, 1e-12, None)
    # f1[i] berpasangan dengan thresholds[i]; elemen terakhir tidak punya ambang.
    return float(thresholds[int(np.argmax(f1[:-1]))])


def main(write_firestore: bool) -> None:
    df = pd.read_csv(DATASET, encoding="utf-8-sig")
    x_df, y_series = frame_from_ibm(df)
    x, y = x_df.to_numpy(dtype=np.float64), y_series.to_numpy()

    x_train, x_test, y_train, y_test = train_test_split(
        x, y, test_size=0.2, stratify=y, random_state=SEED
    )

    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=SEED)
    oof = cross_val_predict(RandomForestClassifier(**PARAMS), x_train, y_train, cv=cv, method="predict_proba")[:, 1]
    cv_auc = [
        roc_auc_score(y_train[val], oof[val]) for _, val in cv.split(x_train, y_train)
    ]
    threshold = best_threshold(y_train, oof)

    model = RandomForestClassifier(**PARAMS).fit(x_train, y_train)
    proba = model.predict_proba(x_test)[:, 1]
    pred = (proba >= threshold).astype(int)
    tn, fp, fn, tp = confusion_matrix(y_test, pred, labels=[0, 1]).ravel()

    metrics = {
        "accuracy": round(accuracy_score(y_test, pred) * 100, 1),
        "precision": round(precision_score(y_test, pred, zero_division=0) * 100, 1),
        "recall": round(recall_score(y_test, pred) * 100, 1),
        "f1": round(f1_score(y_test, pred) * 100, 1),
    }
    roc_auc = round(roc_auc_score(y_test, proba), 3)

    perm = permutation_importance(model, x_test, y_test, scoring="roc_auc", n_repeats=20, random_state=SEED, n_jobs=-1)
    positive = np.clip(perm.importances_mean, 0, None)
    share = positive / positive.sum() * 100 if positive.sum() > 0 else positive
    importance = sorted(
        (
            {
                "feature": name,
                "label": FEATURE_LABELS[name],
                "value": round(float(share[i]), 1),
                "auc_drop": round(float(perm.importances_mean[i]), 4),
                "gini": round(float(model.feature_importances_[i]) * 100, 1),
                "note": FEATURE_NOTES[name],
            }
            for i, name in enumerate(FEATURE_NAMES)
        ),
        key=lambda item: -item["value"],
    )

    trained_at = datetime.now(timezone.utc).isoformat(timespec="seconds")
    info = {
        "name": "Random Forest Classifier",
        "version": MODEL_VERSION,
        "file": f"{MODEL_NAME}.joblib",
        "engine": f"scikit-learn {sklearn.__version__} • dilatih {trained_at[:10]}",
        "dataset": "IBM HR Analytics Employee Attrition",
        "samples": int(len(y)),
        "attrition_rate": round(float(y.mean()) * 100, 1),
        "split": "80/20",
        "train_samples": int(len(y_train)),
        "test_samples": int(len(y_test)),
        "n_estimators": PARAMS["n_estimators"],
        "max_depth": PARAMS["max_depth"],
        "criterion": "Gini Impurity",
        "class_weight": PARAMS["class_weight"],
        "decision_threshold": round(threshold, 3),
        "roc_auc": roc_auc,
        "cv_roc_auc_mean": round(float(np.mean(cv_auc)), 3),
        "cv_roc_auc_std": round(float(np.std(cv_auc)), 3),
        "metrics": metrics,
        "confusion_matrix": {"tn": int(tn), "fp": int(fp), "fn": int(fn), "tp": int(tp)},
        "feature_importance": importance[:8],
        "feature_importance_all": importance,
        "trained_at": trained_at,
        "sklearn_version": sklearn.__version__,
    }

    MODEL_DIR.mkdir(exist_ok=True)
    joblib.dump(
        {"model": model, "feature_names": FEATURE_NAMES, "threshold": threshold, "info": info},
        MODEL_DIR / f"{MODEL_NAME}.joblib",
        compress=3,
    )
    (MODEL_DIR / f"{MODEL_NAME}.metrics.json").write_text(json.dumps(info, indent=2, ensure_ascii=False), encoding="utf-8")

    print(f"Data: {len(y)} baris (turnover {info['attrition_rate']}%), latih {len(y_train)}, uji {len(y_test)}")
    print(f"CV ROC-AUC (5-fold, data latih): {info['cv_roc_auc_mean']} ± {info['cv_roc_auc_std']}")
    print(f"Ambang keputusan (out-of-fold, F1 maks): {threshold:.3f}")
    print(f"Data uji -> ROC-AUC {roc_auc}, {metrics}, CM tn={tn} fp={fp} fn={fn} tp={tp}")
    print("Top fitur:", ", ".join(f"{i['feature']} {i['value']}%" for i in importance[:8]))

    if write_firestore:
        from app import firestore as fs

        fs.get_firestore().collection(fs.MODEL_INFO).document("random_forest_v2").set(info)
        print("model_info disimpan ke Firestore")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--no-firestore", action="store_true")
    main(write_firestore=not parser.parse_args().no_firestore)
