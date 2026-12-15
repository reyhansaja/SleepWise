"""Smoke test backend: health, validasi input, prediksi, rekomendasi, dan alur API->MySQL.

Jalankan: .venv\\Scripts\\python.exe -m unittest discover -s backend/tests -v
"""
import io
import sys
import unittest
from pathlib import Path

BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND))

from database import db  # noqa: E402

VALID = {
    "gender": "Female",
    "age": 29,
    "sleep_duration": 8.0,
    "stress_level": 3,
    "bmi_category": "Normal",
    "heart_rate": 62,
    "daily_steps": 9000,
}

POOR = {
    "gender": "Male",
    "age": 41,
    "sleep_duration": 5.5,
    "stress_level": 9,
    "bmi_category": "Overweight",
    "heart_rate": 82,
    "daily_steps": 3000,
}


class PredictionApiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from app import create_app

        cls.client = create_app().test_client()

    def test_health(self):
        body = self.client.get("/api/health").get_json()
        self.assertEqual(body["service"], "SleepWise Backend")
        self.assertTrue(body["models"], body.get("model_error"))

    def test_models_endpoint(self):
        body = self.client.get("/api/models").get_json()
        self.assertIn("metadata", body)
        self.assertIn(body["metadata"].get("selection_metric"), {"f1_weighted", "cv_f1_weighted"})

    def test_missing_required_field(self):
        response = self.client.post("/api/predictions", json={"gender": "Male"})
        self.assertEqual(response.status_code, 400)
        self.assertIn("details", response.get_json())

    def test_invalid_range(self):
        payload = dict(VALID, stress_level=99)
        response = self.client.post("/api/predictions", json=payload)
        self.assertEqual(response.status_code, 400)
        self.assertTrue(any("stress_level" in d for d in response.get_json()["details"]))

    def test_invalid_bmi(self):
        payload = dict(VALID, bmi_category="Gemuk")
        self.assertEqual(self.client.post("/api/predictions", json=payload).status_code, 400)

    def test_prediction_and_recommendations(self):
        response = self.client.post("/api/predictions", json=VALID)
        self.assertEqual(response.status_code, 201, response.get_json())
        body = response.get_json()
        self.assertIn(body["prediction"], {"Good", "Average", "Poor"})
        self.assertGreater(body["confidence"], 0)
        self.assertTrue(body["recommendations"])
        self.assertEqual(body["recommendations"][-1]["category"], "disclaimer")

        poor = self.client.post("/api/predictions", json=POOR).get_json()
        self.assertTrue(any(r["category"] == "stres" for r in poor["recommendations"]))

    def test_out_of_range_warning(self):
        payload = dict(VALID, sleep_duration=3.0, stress_level=10, heart_rate=108)
        response = self.client.post("/api/predictions", json=payload)
        self.assertEqual(response.status_code, 201, response.get_json())
        body = response.get_json()
        notes = " ".join(body["out_of_range"])
        for field in ("sleep_duration", "stress_level", "heart_rate"):
            self.assertIn(field, notes)

    def test_clinical_guardrail_lowers_label(self):
        payload = dict(VALID, sleep_duration=3.0, stress_level=10, heart_rate=108)
        body = self.client.post("/api/predictions", json=payload).get_json()
        self.assertEqual(body["prediction"], "Poor")
        self.assertIn(body["model_prediction"], {"Good", "Average", "Poor"})
        self.assertTrue(body["guardrail"]["reasons"])
        categories = [r["category"] for r in body["recommendations"]]
        self.assertIn("peringatan_klinis", categories)

    def test_guardrail_green_on_healthy_input(self):
        body = self.client.post("/api/predictions", json=VALID).get_json()
        self.assertEqual(body["guardrail"]["applied"], False)
        self.assertEqual(body["guardrail"]["reasons"], [])
        self.assertNotIn("peringatan_klinis", [r["category"] for r in body["recommendations"]])

    def test_seven_features_only_succeeds(self):
        response = self.client.post("/api/predictions", json=VALID)
        self.assertEqual(response.status_code, 201, response.get_json())
        self.assertIn(response.get_json()["prediction"], {"Good", "Average", "Poor"})

    def test_prediction_persisted_to_mysql(self):
        if not db.available():
            self.skipTest("MySQL tidak aktif")
        response = self.client.post("/api/predictions", json=POOR)
        body = response.get_json()
        self.assertTrue(body["stored"], "prediksi harus tersimpan di MySQL")
        self.assertIsNotNone(body["id"])

        row = db.query_one("SELECT * FROM predictions WHERE id = %s", (body["id"],))
        self.assertIsNotNone(row)
        self.assertEqual(row["predicted_quality"], body["prediction"])
        self.assertEqual(row["model_name"], body["model"])

        recs = db.query_all(
            "SELECT category, message FROM prediction_recommendations WHERE prediction_id = %s",
            (body["id"],),
        )
        self.assertEqual(len(recs), len(body["recommendations"]))

        detail = self.client.get(f"/api/predictions/{body['id']}").get_json()
        self.assertEqual(detail["id"], body["id"])
        self.assertTrue(detail["recommendations"])

        history = self.client.get("/api/predictions?limit=5").get_json()
        self.assertIn(body["id"], [r["id"] for r in history["data"]])

        log_count = db.query_one(
            "SELECT COUNT(*) AS n FROM api_request_log WHERE endpoint = 'POST /api/predictions'"
        )
        self.assertGreater(log_count["n"], 0)


class TrainingApiTest(unittest.TestCase):
    """Alur ML Training: upload -> train -> riwayat -> promote."""

    RAW_CSV = Path(__file__).resolve().parents[2] / "ml" / "data" / "raw" / "Sleep_health_and_lifestyle_dataset.csv"

    @classmethod
    def setUpClass(cls):
        from app import create_app

        cls.client = create_app().test_client()
        # Endpoint /api/ml/* wajib header bila TRAINING_TOKEN diisi di .env
        from config import Config

        cls.auth = {"X-Training-Token": Config.TRAINING_TOKEN} if Config.TRAINING_TOKEN else {}
        if not cls.RAW_CSV.exists():
            raise unittest.SkipTest("dataset mentah tidak tersedia")
        with cls.RAW_CSV.open("rb") as handle:
            response = cls.client.post(
                "/api/ml/upload",
                data={"file": (io.BytesIO(handle.read()), cls.RAW_CSV.name)},
                content_type="multipart/form-data",
                headers=cls.auth,
            )
        assert response.status_code == 201, response.get_json()
        cls.dataset = response.get_json()

    def test_upload_preview(self):
        self.assertEqual(self.dataset["rows"], 374)
        self.assertTrue(self.dataset["project_schema"])
        self.assertEqual(len(self.dataset["preview"]), 8)
        self.assertIn("Quality of Sleep", self.dataset["columns"])

    def test_reject_non_csv(self):
        response = self.client.post(
            "/api/ml/upload",
            data={"file": (io.BytesIO(b"nope"), "data.txt")},
            content_type="multipart/form-data",
            headers=self.auth,
        )
        self.assertEqual(response.status_code, 400)

    def test_train_returns_fair_comparison(self):
        response = self.client.post(
            "/api/ml/train",
            json={"dataset_id": self.dataset["dataset_id"], "params": {"n_estimators": 60, "folds": 3}},
            headers=self.auth,
        )
        self.assertEqual(response.status_code, 201, response.get_json())
        body = response.get_json()
        self.assertEqual(set(body["target_column"] for _ in [0]), {"Sleep_Quality_Class"})
        self.assertTrue(body["servable"])
        self.assertEqual(set(body["models"]), {"decision_tree", "random_forest"})
        for model in body["models"].values():
            self.assertGreaterEqual(model["test"]["accuracy"], 0.5)
            self.assertEqual(len(model["test"]["confusion_matrix"]), len(body["classes"]))
            self.assertTrue(model["artifact_path"].endswith(".joblib"))
            self.assertEqual(model["cv"]["folds"], 3)

        if db.available():
            runs = self.client.get("/api/ml/runs").get_json()
            self.assertIn(body["run_id"], {row["run_id"] for row in runs["data"]})
        self.assertEqual(self.client.get(f"/api/ml/runs/{body['run_id']}").status_code, 200)

        promoted = self.client.post(
            f"/api/ml/runs/{body['run_id']}/promote", json={"model_key": "decision_tree"}, headers=self.auth
        )
        self.assertEqual(promoted.status_code, 200, promoted.get_json())
        self.assertEqual(promoted.get_json()["model_key"], "decision_tree")

        health = self.client.get("/api/health").get_json()
        self.assertEqual(health["selected_model"], "Decision Tree")
        prediction = self.client.post("/api/predictions", json=VALID)
        self.assertEqual(prediction.status_code, 201, prediction.get_json())

    def test_train_with_uploaded_test_dataset(self):
        test_csv = (
            "Gender,Age,Sleep Duration,Stress Level,BMI Category,Heart Rate,Daily Steps,Quality of Sleep\n"
            "Female,29,8.0,3,Normal,62,9000,8\n"
            "Male,41,5.5,9,Overweight,82,3000,4\n"
            "Male,35,6.5,6,Normal,70,8000,6\n"
            "Female,31,7.5,4,Normal,66,7500,8\n"
            "Male,45,5.8,8,Obese,85,3500,5\n"
        ).encode("utf-8")
        upload_resp = self.client.post(
            "/api/ml/upload",
            data={"file": (io.BytesIO(test_csv), "custom_test.csv"), "purpose": "test"},
            content_type="multipart/form-data",
            headers=self.auth,
        )
        self.assertEqual(upload_resp.status_code, 201, upload_resp.get_json())
        test_dataset_id = upload_resp.get_json()["dataset_id"]

        train_resp = self.client.post(
            "/api/ml/train",
            json={
                "dataset_id": self.dataset["dataset_id"],
                "test_dataset_id": test_dataset_id,
                "params": {"n_estimators": 60, "folds": 3},
            },
            headers=self.auth,
        )
        self.assertEqual(train_resp.status_code, 201, train_resp.get_json())
        body = train_resp.get_json()
        self.assertEqual(body["split"]["test_source"], "upload")
        self.assertEqual(body["split"]["test_dataset_id"], test_dataset_id)
        self.assertEqual(body["split"]["test_rows"], 5)
        self.assertEqual(
            set(body["categorical_features"] + body["numerical_features"]),
            {"Gender", "BMI Category", "Age", "Sleep Duration", "Stress Level", "Heart Rate", "Daily Steps"},
        )


if __name__ == "__main__":
    unittest.main()
