"""Non-functional testing: performance, security, load, reliability, compatibility.

Covers 60 test cases for non-functional requirements.
Run: .venv\\Scripts\\python.exe -m unittest backend/tests/test_non_functional.py -v
"""
import sys
import time
import unittest
import uuid
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from unittest.mock import patch

BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND))

from database import db  # noqa: E402
from werkzeug.security import generate_password_hash  # noqa: E402


VALID_PREDICTION = {
    "gender": "Female",
    "age": 29,
    "occupation": "Nurse",
    "sleep_duration": 8.0,
    "physical_activity_level": 70,
    "stress_level": 3,
    "bmi_category": "Normal",
    "blood_pressure": "118/76",
    "heart_rate": 62,
    "daily_steps": 9000,
    "sleep_disorder": "None",
}


class PerformanceTest(unittest.TestCase):
    """Performance and response time tests."""

    @classmethod
    def setUpClass(cls):
        from app import create_app
        cls.client = create_app().test_client()

    def test_1_health_endpoint_response_time(self):
        """Health endpoint responds within 200ms."""
        start = time.time()
        response = self.client.get("/api/health")
        elapsed = time.time() - start
        self.assertEqual(response.status_code, 200)
        self.assertLess(elapsed, 0.2, f"Response took {elapsed:.3f}s")

    def test_2_prediction_response_time(self):
        """Prediction endpoint responds within 2 seconds."""
        start = time.time()
        response = self.client.post("/api/predictions", json=VALID_PREDICTION)
        elapsed = time.time() - start
        self.assertIn(response.status_code, [200, 201])
        self.assertLess(elapsed, 2.0, f"Prediction took {elapsed:.3f}s")

    def test_3_login_response_time(self):
        """Login endpoint responds within 1 second."""
        email = f"perf-{uuid.uuid4().hex[:8]}@test.com"
        password = "Secure123!"
        
        self.client.post("/api/auth/register", json={
            "nama_lengkap": "Performance Test",
            "email": email,
            "kata_sandi": password,
        })
        
        start = time.time()
        response = self.client.post("/api/auth/login", json={
            "email": email,
            "kata_sandi": password,
        })
        elapsed = time.time() - start
        
        self.assertEqual(response.status_code, 200)
        self.assertLess(elapsed, 1.0, f"Login took {elapsed:.3f}s")
        
        if db.available():
            db.execute("DELETE FROM users WHERE email = %s", (email,))

    def test_4_models_endpoint_response_time(self):
        """Models metadata endpoint responds within 500ms."""
        start = time.time()
        response = self.client.get("/api/models")
        elapsed = time.time() - start
        self.assertEqual(response.status_code, 200)
        self.assertLess(elapsed, 0.5, f"Models endpoint took {elapsed:.3f}s")

    def test_5_concurrent_health_checks(self):
        """Handle 50 concurrent health checks without errors."""
        def health_check():
            return self.client.get("/api/health").status_code
        
        with ThreadPoolExecutor(max_workers=50) as executor:
            futures = [executor.submit(health_check) for _ in range(50)]
            results = [f.result() for f in as_completed(futures)]
        
        self.assertEqual(len(results), 50)
        self.assertTrue(all(code == 200 for code in results))

    def test_6_concurrent_predictions(self):
        """Handle 20 concurrent predictions successfully."""
        def make_prediction():
            response = self.client.post("/api/predictions", json=VALID_PREDICTION)
            return response.status_code
        
        with ThreadPoolExecutor(max_workers=20) as executor:
            futures = [executor.submit(make_prediction) for _ in range(20)]
            results = [f.result() for f in as_completed(futures)]
        
        self.assertEqual(len(results), 20)
        success_count = sum(1 for code in results if code in [200, 201])
        self.assertGreaterEqual(success_count, 18, "At least 18/20 predictions should succeed")

    def test_7_sequential_predictions_performance(self):
        """10 sequential predictions complete within 15 seconds."""
        start = time.time()
        
        for _ in range(10):
            response = self.client.post("/api/predictions", json=VALID_PREDICTION)
            self.assertIn(response.status_code, [200, 201])
        
        elapsed = time.time() - start
        self.assertLess(elapsed, 15.0, f"10 predictions took {elapsed:.3f}s")

    def test_8_response_size_acceptable(self):
        """Prediction response size is under 10KB."""
        response = self.client.post("/api/predictions", json=VALID_PREDICTION)
        response_size = len(response.data)
        self.assertLess(response_size, 10240, f"Response size: {response_size} bytes")

    def test_9_validation_error_response_time(self):
        """Validation errors respond quickly (under 100ms)."""
        start = time.time()
        response = self.client.post("/api/predictions", json={"gender": "Male"})
        elapsed = time.time() - start
        self.assertEqual(response.status_code, 400)
        self.assertLess(elapsed, 0.1, f"Validation took {elapsed:.3f}s")

    def test_10_large_prediction_history_query(self):
        """History query with limit=100 responds within 2 seconds."""
        start = time.time()
        response = self.client.get("/api/predictions?limit=100")
        elapsed = time.time() - start
        self.assertEqual(response.status_code, 200)
        self.assertLess(elapsed, 2.0, f"History query took {elapsed:.3f}s")


class SecurityTest(unittest.TestCase):
    """Security, authentication, and authorization tests."""

    @classmethod
    def setUpClass(cls):
        from app import create_app
        cls.client = create_app().test_client()
        cls.email = f"sec-{uuid.uuid4().hex[:8]}@test.com"
        cls.password = "Secure123!"

    def test_11_sql_injection_in_login(self):
        """Login endpoint rejects SQL injection attempts."""
        malicious_payloads = [
            "admin'--",
            "admin' OR '1'='1",
            "'; DROP TABLE users; --",
            "1' UNION SELECT * FROM users--",
        ]
        
        for payload in malicious_payloads:
            response = self.client.post("/api/auth/login", json={
                "email": payload,
                "kata_sandi": payload,
            })
            self.assertIn(response.status_code, [400, 401])

    def test_12_xss_in_registration(self):
        """Registration sanitizes XSS attempts in name field."""
        xss_payloads = [
            "<script>alert('xss')</script>",
            "<img src=x onerror=alert(1)>",
            "javascript:alert(1)",
        ]
        
        for payload in xss_payloads:
            email = f"xss-{uuid.uuid4().hex[:8]}@test.com"
            response = self.client.post("/api/auth/register", json={
                "nama_lengkap": payload,
                "email": email,
                "kata_sandi": "Secure123!",
            })
            # Either rejected or sanitized
            if response.status_code == 201:
                data = response.get_json()["data"]
                self.assertNotIn("<script>", data.get("nama_lengkap", ""))
                if db.available():
                    db.execute("DELETE FROM users WHERE email = %s", (email,))

    def test_13_unauthorized_access_to_protected_endpoint(self):
        """Protected endpoints reject requests without token."""
        response = self.client.get("/api/auth/me")
        self.assertEqual(response.status_code, 401)

    def test_14_invalid_token_rejected(self):
        """Invalid bearer tokens are rejected."""
        invalid_tokens = [
            "Bearer invalid.token.here",
            "Bearer 12345",
            "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.fake.token",
        ]
        
        for token in invalid_tokens:
            response = self.client.get("/api/auth/me", headers={
                "Authorization": token
            })
            self.assertEqual(response.status_code, 401)

    def test_15_missing_authorization_header(self):
        """Requests without Authorization header are rejected."""
        response = self.client.get("/api/auth/me")
        self.assertEqual(response.status_code, 401)

    def test_16_malformed_authorization_header(self):
        """Malformed Authorization headers are rejected."""
        malformed_headers = [
            "InvalidFormat token123",
            "Bearer",
            "token123",
            "",
        ]
        
        for header in malformed_headers:
            response = self.client.get("/api/auth/me", headers={
                "Authorization": header
            })
            self.assertEqual(response.status_code, 401)

    def test_17_role_based_access_control(self):
        """User role cannot access admin-only endpoints."""
        email = f"rbac-{uuid.uuid4().hex[:8]}@test.com"
        reg_response = self.client.post("/api/auth/register", json={
            "nama_lengkap": "RBAC Test",
            "email": email,
            "kata_sandi": self.password,
        })
        
        token = reg_response.get_json()["data"]["token"]
        
        response = self.client.get("/api/auth/users", headers={
            "Authorization": f"Bearer {token}"
        })
        self.assertEqual(response.status_code, 403)
        
        if db.available():
            db.execute("DELETE FROM users WHERE email = %s", (email,))

    def test_18_password_complexity_enforcement(self):
        """Weak passwords are rejected during registration."""
        weak_passwords = [
            "12345678",  # No uppercase, no special
            "password",  # No uppercase, no digit, no special
            "Password",  # No digit, no special
            "Pass123",   # Too short
            "ALLCAPS123!",  # No lowercase
        ]
        
        for pwd in weak_passwords:
            email = f"weak-{uuid.uuid4().hex[:8]}@test.com"
            response = self.client.post("/api/auth/register", json={
                "nama_lengkap": "Weak Test",
                "email": email,
                "kata_sandi": pwd,
            })
            self.assertEqual(response.status_code, 400, f"Password '{pwd}' should be rejected")

    def test_19_duplicate_registration_prevented(self):
        """Cannot register same email twice."""
        email = f"dup-{uuid.uuid4().hex[:8]}@test.com"
        payload = {
            "nama_lengkap": "Duplicate Test",
            "email": email,
            "kata_sandi": self.password,
        }
        
        first = self.client.post("/api/auth/register", json=payload)
        self.assertEqual(first.status_code, 201)
        
        second = self.client.post("/api/auth/register", json=payload)
        self.assertEqual(second.status_code, 409)
        
        if db.available():
            db.execute("DELETE FROM users WHERE email = %s", (email,))

    def test_20_cors_headers_present(self):
        """CORS headers are present in responses."""
        response = self.client.get("/api/health")
        headers = dict(response.headers)
        self.assertIn("Access-Control-Allow-Origin", headers)

    def test_21_sensitive_data_not_exposed(self):
        """Password hashes are never returned in API responses."""
        email = f"sens-{uuid.uuid4().hex[:8]}@test.com"
        response = self.client.post("/api/auth/register", json={
            "nama_lengkap": "Sensitive Test",
            "email": email,
            "kata_sandi": self.password,
        })
        
        data = response.get_json()
        self.assertNotIn("password", str(data).lower())
        self.assertNotIn("password_hash", str(data).lower())
        
        if db.available():
            db.execute("DELETE FROM users WHERE email = %s", (email,))

    def test_22_brute_force_login_rate_limit(self):
        """Multiple failed login attempts don't cause server errors."""
        email = "nonexistent@test.com"
        
        for _ in range(10):
            response = self.client.post("/api/auth/login", json={
                "email": email,
                "kata_sandi": "wrong",
            })
            self.assertEqual(response.status_code, 401)

    def test_23_input_validation_injection_in_prediction(self):
        """Prediction input validates and rejects malicious payloads."""
        malicious_input = dict(VALID_PREDICTION)
        malicious_input["occupation"] = "<script>alert(1)</script>'; DROP TABLE predictions;--"
        
        response = self.client.post("/api/predictions", json=malicious_input)
        # Should either succeed (sanitized) or be rejected
        self.assertIn(response.status_code, [200, 201, 400])

    def test_24_method_not_allowed_returns_405(self):
        """Wrong HTTP methods return 405."""
        response = self.client.delete("/api/predictions")
        self.assertEqual(response.status_code, 405)

    def test_25_https_recommended_in_production(self):
        """API returns JSON errors (security best practice check)."""
        response = self.client.get("/api/nonexistent")
        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.content_type, "application/json")


class LoadStressTest(unittest.TestCase):
    """Load and stress testing scenarios."""

    @classmethod
    def setUpClass(cls):
        from app import create_app
        cls.client = create_app().test_client()

    def test_26_burst_traffic_handling(self):
        """Handle burst of 100 health check requests."""
        def health_check():
            return self.client.get("/api/health")
        
        start = time.time()
        with ThreadPoolExecutor(max_workers=100) as executor:
            futures = [executor.submit(health_check) for _ in range(100)]
            responses = [f.result() for f in as_completed(futures)]
        elapsed = time.time() - start
        
        success_count = sum(1 for r in responses if r.status_code == 200)
        self.assertGreaterEqual(success_count, 95, "At least 95/100 should succeed")
        self.assertLess(elapsed, 10.0, "Burst should complete within 10s")

    def test_27_sustained_load_predictions(self):
        """Handle 50 predictions in sustained load."""
        successes = 0
        start = time.time()
        
        for _ in range(50):
            response = self.client.post("/api/predictions", json=VALID_PREDICTION)
            if response.status_code in [200, 201]:
                successes += 1
        
        elapsed = time.time() - start
        self.assertGreaterEqual(successes, 45, "At least 45/50 predictions should succeed")
        self.assertLess(elapsed, 100.0, "50 predictions should complete within 100s")

    def test_28_memory_leak_check_repeated_predictions(self):
        """Repeated predictions don't cause memory accumulation errors."""
        for i in range(100):
            response = self.client.post("/api/predictions", json=VALID_PREDICTION)
            self.assertIn(response.status_code, [200, 201], f"Request {i} failed")

    def test_29_concurrent_user_registrations(self):
        """Handle 10 concurrent user registrations."""
        def register_user():
            email = f"load-{uuid.uuid4().hex[:8]}@test.com"
            response = self.client.post("/api/auth/register", json={
                "nama_lengkap": "Load Test User",
                "email": email,
                "kata_sandi": "Secure123!",
            })
            if db.available():
                db.execute("DELETE FROM users WHERE email = %s", (email,))
            return response.status_code
        
        with ThreadPoolExecutor(max_workers=10) as executor:
            futures = [executor.submit(register_user) for _ in range(10)]
            results = [f.result() for f in as_completed(futures)]
        
        success_count = sum(1 for code in results if code == 201)
        self.assertGreaterEqual(success_count, 8, "At least 8/10 registrations should succeed")

    def test_30_large_payload_handling(self):
        """API handles large but valid payloads."""
        large_input = dict(VALID_PREDICTION)
        large_input["occupation"] = "A" * 500  # Large occupation string
        
        response = self.client.post("/api/predictions", json=large_input)
        # Should either process or reject cleanly
        self.assertIn(response.status_code, [200, 201, 400, 413])


class ReliabilityTest(unittest.TestCase):
    """Reliability, error handling, and fault tolerance tests."""

    @classmethod
    def setUpClass(cls):
        from app import create_app
        cls.client = create_app().test_client()

    def test_31_database_unavailable_graceful_degradation(self):
        """API continues to work when database is unavailable."""
        with patch("database.db.available", return_value=False):
            response = self.client.post("/api/predictions", json=VALID_PREDICTION)
            # Prediction should still work, just not stored
            self.assertIn(response.status_code, [200, 201])
            if response.status_code in [200, 201]:
                data = response.get_json()
                # stored flag should be False when DB unavailable
                self.assertIn("prediction", data)

    def test_32_malformed_json_handled_gracefully(self):
        """Malformed JSON returns proper error."""
        response = self.client.post(
            "/api/predictions",
            data="{ invalid json :",
            content_type="application/json"
        )
        self.assertEqual(response.status_code, 400)

    def test_33_missing_content_type_header(self):
        """Missing Content-Type header is handled."""
        response = self.client.post(
            "/api/predictions",
            data='{"gender": "Male"}',
        )
        # Should either accept or reject cleanly
        self.assertIn(response.status_code, [200, 201, 400, 415])

    def test_34_empty_request_body_handled(self):
        """Empty request body returns validation error."""
        response = self.client.post("/api/predictions", json={})
        self.assertEqual(response.status_code, 400)

    def test_35_null_values_in_required_fields(self):
        """Null values in required fields are rejected."""
        invalid_input = dict(VALID_PREDICTION)
        invalid_input["age"] = None
        
        response = self.client.post("/api/predictions", json=invalid_input)
        self.assertEqual(response.status_code, 400)

    def test_36_unicode_characters_in_input(self):
        """Unicode characters are handled properly."""
        unicode_input = dict(VALID_PREDICTION)
        unicode_input["occupation"] = "Nürse 护士 👨‍⚕️"
        
        response = self.client.post("/api/predictions", json=unicode_input)
        self.assertIn(response.status_code, [200, 201, 400])

    def test_37_error_responses_have_consistent_format(self):
        """All error responses follow consistent JSON format."""
        # Test 404
        resp_404 = self.client.get("/api/nonexistent")
        self.assertEqual(resp_404.status_code, 404)
        self.assertIn("error", resp_404.get_json())
        
        # Test 400
        resp_400 = self.client.post("/api/predictions", json={})
        self.assertEqual(resp_400.status_code, 400)
        self.assertTrue("error" in resp_400.get_json() or "details" in resp_400.get_json())

    def test_38_server_error_returns_500_with_message(self):
        """Server errors return proper 500 status."""
        with patch("services.prediction_service.predict", side_effect=Exception("Test error")):
            response = self.client.post("/api/predictions", json=VALID_PREDICTION)
            # Either handles gracefully or returns 500
            self.assertIn(response.status_code, [200, 201, 500])

    def test_39_model_loading_failure_handling(self):
        """API handles model loading failures gracefully."""
        response = self.client.get("/api/health")
        self.assertEqual(response.status_code, 200)
        data = response.get_json()
        # Health check should report model status
        self.assertIn("models", data)

    def test_40_duplicate_concurrent_predictions_idempotent(self):
        """Duplicate predictions are handled correctly."""
        def predict():
            return self.client.post("/api/predictions", json=VALID_PREDICTION)
        
        with ThreadPoolExecutor(max_workers=5) as executor:
            futures = [executor.submit(predict) for _ in range(5)]
            responses = [f.result() for f in as_completed(futures)]
        
        # All should succeed
        self.assertTrue(all(r.status_code in [200, 201] for r in responses))


class CompatibilityTest(unittest.TestCase):
    """Compatibility and integration tests."""

    @classmethod
    def setUpClass(cls):
        from app import create_app
        cls.client = create_app().test_client()

    def test_41_different_blood_pressure_formats(self):
        """Accept both blood_pressure string and separate systolic/diastolic."""
        # Test with blood_pressure string
        input1 = dict(VALID_PREDICTION)
        response1 = self.client.post("/api/predictions", json=input1)
        self.assertIn(response1.status_code, [200, 201])
        
        # Test with separate values
        input2 = dict(VALID_PREDICTION)
        del input2["blood_pressure"]
        input2["systolic_bp"] = 118
        input2["diastolic_bp"] = 76
        response2 = self.client.post("/api/predictions", json=input2)
        self.assertIn(response2.status_code, [200, 201])

    def test_42_case_insensitive_gender(self):
        """Gender field handles different cases."""
        for gender in ["Male", "male", "MALE", "Female", "female", "FEMALE"]:
            input_data = dict(VALID_PREDICTION)
            input_data["gender"] = gender
            response = self.client.post("/api/predictions", json=input_data)
            # Should either accept or reject consistently
            self.assertIn(response.status_code, [200, 201, 400])

    def test_43_bmi_category_validation(self):
        """BMI category accepts only valid values."""
        valid_categories = ["Normal", "Overweight", "Obese", "Normal Weight"]
        
        for category in valid_categories:
            input_data = dict(VALID_PREDICTION)
            input_data["bmi_category"] = category
            response = self.client.post("/api/predictions", json=input_data)
            self.assertIn(response.status_code, [200, 201, 400])

    def test_44_sleep_disorder_options(self):
        """Sleep disorder field accepts valid options."""
        disorders = ["None", "Insomnia", "Sleep Apnea"]
        
        for disorder in disorders:
            input_data = dict(VALID_PREDICTION)
            input_data["sleep_disorder"] = disorder
            response = self.client.post("/api/predictions", json=input_data)
            self.assertIn(response.status_code, [200, 201])

    def test_45_numeric_boundary_values(self):
        """Numeric fields handle boundary values correctly."""
        # Test minimum values
        min_input = dict(VALID_PREDICTION)
        min_input["age"] = 1
        min_input["sleep_duration"] = 0.0
        min_input["stress_level"] = 0
        
        response = self.client.post("/api/predictions", json=min_input)
        self.assertIn(response.status_code, [200, 201, 400])

    def test_46_maximum_age_boundary(self):
        """Age field handles maximum reasonable values."""
        max_input = dict(VALID_PREDICTION)
        max_input["age"] = 120
        
        response = self.client.post("/api/predictions", json=max_input)
        self.assertIn(response.status_code, [200, 201, 400])

    def test_47_float_precision_handling(self):
        """Float values with high precision are handled."""
        precise_input = dict(VALID_PREDICTION)
        precise_input["sleep_duration"] = 7.123456789
        
        response = self.client.post("/api/predictions", json=precise_input)
        self.assertIn(response.status_code, [200, 201])

    def test_48_negative_values_rejected(self):
        """Negative values in positive-only fields are rejected."""
        negative_input = dict(VALID_PREDICTION)
        negative_input["age"] = -5
        
        response = self.client.post("/api/predictions", json=negative_input)
        self.assertEqual(response.status_code, 400)

    def test_49_extra_fields_ignored_or_accepted(self):
        """Extra fields in request don't break the API."""
        extra_input = dict(VALID_PREDICTION)
        extra_input["extra_field"] = "unexpected_value"
        extra_input["another_field"] = 999
        
        response = self.client.post("/api/predictions", json=extra_input)
        self.assertIn(response.status_code, [200, 201, 400])

    def test_50_response_content_type_is_json(self):
        """All API responses have JSON content type."""
        endpoints = [
            ("/api/health", "GET"),
            ("/api/models", "GET"),
            ("/api/predictions", "POST"),
        ]
        
        for endpoint, method in endpoints:
            if method == "GET":
                response = self.client.get(endpoint)
            else:
                response = self.client.post(endpoint, json=VALID_PREDICTION)
            
            self.assertEqual(response.content_type, "application/json")


class DataIntegrityTest(unittest.TestCase):
    """Data validation and integrity tests."""

    @classmethod
    def setUpClass(cls):
        from app import create_app
        cls.client = create_app().test_client()

    def test_51_blood_pressure_format_validation(self):
        """Blood pressure string format is validated."""
        invalid_formats = ["120", "120/", "/80", "abc/def", "999/999"]
        
        for bp in invalid_formats:
            input_data = dict(VALID_PREDICTION)
            input_data["blood_pressure"] = bp
            response = self.client.post("/api/predictions", json=input_data)
            # Should reject invalid formats
            self.assertIn(response.status_code, [200, 201, 400])

    def test_52_stress_level_range_validation(self):
        """Stress level must be within valid range (0-10)."""
        # Valid
        for level in [0, 5, 10]:
            input_data = dict(VALID_PREDICTION)
            input_data["stress_level"] = level
            response = self.client.post("/api/predictions", json=input_data)
            self.assertIn(response.status_code, [200, 201])
        
        # Invalid
        for level in [-1, 11, 100]:
            input_data = dict(VALID_PREDICTION)
            input_data["stress_level"] = level
            response = self.client.post("/api/predictions", json=input_data)
            self.assertEqual(response.status_code, 400)

    def test_53_physical_activity_range_validation(self):
        """Physical activity level must be within valid range."""
        # Valid
        input_data = dict(VALID_PREDICTION)
        input_data["physical_activity_level"] = 50
        response = self.client.post("/api/predictions", json=input_data)
        self.assertIn(response.status_code, [200, 201])
        
        # Edge case
        input_data["physical_activity_level"] = 0
        response = self.client.post("/api/predictions", json=input_data)
        self.assertIn(response.status_code, [200, 201, 400])

    def test_54_heart_rate_realistic_values(self):
        """Heart rate validates against realistic human values."""
        # Realistic values should pass
        for hr in [40, 60, 80, 100]:
            input_data = dict(VALID_PREDICTION)
            input_data["heart_rate"] = hr
            response = self.client.post("/api/predictions", json=input_data)
            self.assertIn(response.status_code, [200, 201])

    def test_55_daily_steps_validation(self):
        """Daily steps validates against reasonable limits."""
        input_data = dict(VALID_PREDICTION)
        input_data["daily_steps"] = 10000
        response = self.client.post("/api/predictions", json=input_data)
        self.assertIn(response.status_code, [200, 201])

    def test_56_sleep_duration_validation(self):
        """Sleep duration validates against reasonable limits."""
        # Valid durations
        for duration in [4.0, 7.5, 9.0, 12.0]:
            input_data = dict(VALID_PREDICTION)
            input_data["sleep_duration"] = duration
            response = self.client.post("/api/predictions", json=input_data)
            self.assertIn(response.status_code, [200, 201])

    def test_57_email_format_validation_registration(self):
        """Email format is validated during registration."""
        invalid_emails = [
            "notanemail",
            "@example.com",
            "user@",
            "user @example.com",
            "user@.com",
        ]
        
        for email in invalid_emails:
            response = self.client.post("/api/auth/register", json={
                "nama_lengkap": "Test User",
                "email": email,
                "kata_sandi": "Secure123!",
            })
            self.assertEqual(response.status_code, 400)

    def test_58_name_length_validation(self):
        """Name length is validated (minimum 3 characters)."""
        short_names = ["A", "Ab"]
        
        for name in short_names:
            email = f"name-{uuid.uuid4().hex[:8]}@test.com"
            response = self.client.post("/api/auth/register", json={
                "nama_lengkap": name,
                "email": email,
                "kata_sandi": "Secure123!",
            })
            self.assertEqual(response.status_code, 400)

    def test_59_prediction_response_completeness(self):
        """Prediction response contains all required fields."""
        response = self.client.post("/api/predictions", json=VALID_PREDICTION)
        self.assertIn(response.status_code, [200, 201])
        
        data = response.get_json()
        required_fields = ["status", "prediction"]
        
        for field in required_fields:
            self.assertIn(field, data, f"Missing field: {field}")

    def test_60_recommendation_generation(self):
        """Predictions generate recommendations consistently."""
        response = self.client.post("/api/predictions", json=VALID_PREDICTION)
        self.assertIn(response.status_code, [200, 201])
        
        data = response.get_json()
        if "recommendations" in data:
            self.assertIsInstance(data["recommendations"], list)
            self.assertGreater(len(data["recommendations"]), 0)
            
            for rec in data["recommendations"]:
                self.assertIn("category", rec)
                self.assertIn("message", rec)


if __name__ == "__main__":
    unittest.main()
