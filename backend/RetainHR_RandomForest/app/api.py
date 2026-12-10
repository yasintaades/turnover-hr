"""HTTP API ringan (zero extra dependencies) untuk model Random Forest RetainHR.

Jalankan dari folder `backend/RetainHR_RandomForest`:
    python -m app.api

Endpoint:
- GET  /health   -> status model .joblib
- POST /predict  -> inferensi scikit-learn RandomForestClassifier (100 trees)
"""
from __future__ import annotations

import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from app.ml.random_forest import model_status, predict

TRAVEL_MAP = {
    "nonTravel": "Tidak Pernah",
    "travelRarely": "Jarang",
    "travelFrequently": "Sering",
    "Tidak Pernah": "Tidak Pernah",
    "Jarang": "Jarang",
    "Sering": "Sering",
}


class MlRequestHandler(BaseHTTPRequestHandler):
    def _send_json(self, status_code: int, payload: dict) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self) -> None:  # noqa: N802
        self._send_json(200, {"ok": True})

    def do_GET(self) -> None:  # noqa: N802
        if self.path.rstrip("/") == "/health":
            self._send_json(200, model_status())
            return
        self._send_json(404, {"error": "Endpoint tidak ditemukan"})

    def do_POST(self) -> None:  # noqa: N802
        if self.path.rstrip("/") != "/predict":
            self._send_json(404, {"error": "Endpoint tidak ditemukan"})
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(length) if length > 0 else b"{}"
            req = json.loads(raw.decode("utf-8"))

            emp = req.get("employee", req)
            high = float(req.get("highThreshold", 0.65)) * 100.0
            medium = float(req.get("mediumThreshold", 0.35)) * 100.0

            data = {
                "overtime": bool(emp.get("overTime", emp.get("overtime", False))),
                "monthly_income": float(emp.get("monthlyIncome", emp.get("monthly_income", 9000000))),
                "age": int(emp.get("age", 28)),
                "years_at_company": int(emp.get("yearsAtCompany", emp.get("years_at_company", 2))),
                "job_level": int(emp.get("jobLevel", emp.get("job_level", 2))),
                "job_satisfaction": int(emp.get("jobSatisfaction", emp.get("job_satisfaction", 3))),
                "environment_satisfaction": int(
                    emp.get("environmentSatisfaction", emp.get("environment_satisfaction", 3))
                ),
                "work_life_balance": int(emp.get("workLifeBalance", emp.get("work_life_balance", 3))),
                "distance_from_home": float(emp.get("distanceFromHome", emp.get("distance_from_home", 10))),
                "business_travel": TRAVEL_MAP.get(
                    str(emp.get("businessTravel", emp.get("business_travel", "Jarang"))),
                    "Jarang",
                ),
                "years_since_last_promotion": int(
                    emp.get("yearsSinceLastPromotion", emp.get("years_since_last_promotion", 1))
                ),
                "num_companies_worked": int(
                    emp.get("numCompaniesWorked", emp.get("num_companies_worked", 1))
                ),
                "marital_status": str(emp.get("maritalStatus", emp.get("marital_status", "Menikah"))),
            }

            result = predict(data, high=high, medium=medium)
            self._send_json(200, result)
        except Exception as exc:
            self._send_json(400, {"error": str(exc)})


def main() -> None:
    host = os.environ.get("ML_HOST", "0.0.0.0")
    port = int(os.environ.get("ML_PORT", "8000"))
    server = ThreadingHTTPServer((host, port), MlRequestHandler)
    print(f"RetainHR Random Forest ML Service aktif di http://{host}:{port}")
    print(f"Status model: {model_status()}")
    server.serve_forever()


if __name__ == "__main__":
    main()
