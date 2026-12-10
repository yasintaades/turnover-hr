import numpy as np
import pandas as pd
import pytest

from app.ml.features import FEATURE_NAMES, frame_from_ibm, vector_from_app
from app.ml.random_forest import _contributions, categorize, load_bundle, predict
from app.ml.sample_data import employee_dicts

EMPLOYEES = employee_dicts()


def test_vector_matches_feature_order():
    x = vector_from_app(EMPLOYEES[0])
    assert x.shape == (1, len(FEATURE_NAMES))
    row = dict(zip(FEATURE_NAMES, x[0]))
    assert row["OverTime"] == 1.0
    assert row["MonthlyIncome"] == pytest.approx(7_500_000 / 1500)
    assert row["MaritalSingle"] == 1.0 and row["MaritalDivorced"] == 0.0


def test_ibm_encoding_has_no_unknown_categories():
    df = pd.read_csv("data/ibm_hr_attrition.csv", encoding="utf-8-sig")
    x, y = frame_from_ibm(df)
    assert list(x.columns) == FEATURE_NAMES
    assert len(x) == 1470 and int(y.sum()) == 237


def test_model_bundle_metadata():
    bundle = load_bundle()
    info = bundle["info"]
    assert bundle["feature_names"] == FEATURE_NAMES
    assert len(bundle["model"].estimators_) == 100
    cm = info["confusion_matrix"]
    assert cm["tn"] + cm["fp"] + cm["fn"] + cm["tp"] == info["test_samples"] == 294
    assert 0.5 < info["roc_auc"] <= 1.0


@pytest.mark.parametrize("employee", EMPLOYEES, ids=[e["employee_code"] for e in EMPLOYEES])
def test_contributions_sum_to_score(employee):
    model = load_bundle()["model"]
    x = vector_from_app(employee)
    bias = np.mean([t.tree_.value[0, 0, 1] / t.tree_.value[0, 0].sum() for t in model.estimators_])
    score = model.predict_proba(x)[0, 1]
    assert bias + _contributions(model, x).sum() == pytest.approx(score, abs=1e-9)


def test_predict_output_is_consistent():
    result = predict(EMPLOYEES[0])
    assert 0 <= result["risk_score"] <= 1
    assert result["risk_percent"] == round(result["risk_score"] * 100)
    assert 0 <= result["votes"] <= result["total_trees"] == 100
    assert result["retention_probability"] == pytest.approx(1 - result["risk_score"], abs=1e-3)
    assert 1 <= len(result["factors"]) <= 5 and result["recommendations"]
    assert predict(EMPLOYEES[0]) == result  # deterministik


def test_categorize_boundaries():
    assert categorize(65) == "Tinggi"
    assert categorize(64.9) == "Sedang"
    assert categorize(35) == "Sedang"
    assert categorize(34.9) == "Rendah"
    assert categorize(70, high=75, medium=40) == "Sedang"
