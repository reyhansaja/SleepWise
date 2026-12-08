"""Uji endpoint login Google tanpa menghubungi Google atau MySQL."""
import sys
import unittest
from pathlib import Path
from unittest.mock import ANY, patch

from flask import Flask

BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND))

from routes.auth_routes import auth_bp  # noqa: E402


class GoogleAuthApiTest(unittest.TestCase):
    def setUp(self):
        app = Flask(__name__)
        app.register_blueprint(auth_bp)
        self.client = app.test_client()

    def test_verified_google_user_is_registered_and_logged_in(self):
        claims = {
            "sub": "google-user-123",
            "email": "new.user@gmail.com",
            "email_verified": True,
            "name": "New User",
        }
        user = {
            "id": 24,
            "full_name": "New User",
            "email": "new.user@gmail.com",
            "role": "user",
        }
        with (
            patch("routes.auth_routes.Config.GOOGLE_CLIENT_ID", "web-client-id"),
            patch(
                "routes.auth_routes.google_id_token.verify_oauth2_token",
                return_value=claims,
            ) as verify,
            patch("routes.auth_routes.db.query_one", side_effect=[None, user]),
            patch("routes.auth_routes.db.execute", return_value=24) as execute,
        ):
            response = self.client.post(
                "/api/auth/google", json={"id_token": "valid-google-token"}
            )

        self.assertEqual(response.status_code, 200)
        data = response.get_json()["data"]
        self.assertEqual(data["email"], "new.user@gmail.com")
        self.assertEqual(data["role"], "user")
        self.assertTrue(data["token"])
        verify.assert_called_once_with("valid-google-token", ANY, "web-client-id")
        self.assertEqual(execute.call_count, 1)

    def test_unverified_google_email_is_rejected(self):
        claims = {
            "sub": "google-user-123",
            "email": "unverified@example.com",
            "email_verified": False,
        }
        with (
            patch("routes.auth_routes.Config.GOOGLE_CLIENT_ID", "web-client-id"),
            patch(
                "routes.auth_routes.google_id_token.verify_oauth2_token",
                return_value=claims,
            ),
            patch("routes.auth_routes.db.query_one") as query,
        ):
            response = self.client.post(
                "/api/auth/google", json={"id_token": "valid-google-token"}
            )

        self.assertEqual(response.status_code, 401)
        query.assert_not_called()

    def test_missing_google_client_id_reports_configuration_error(self):
        with (
            patch("routes.auth_routes.Config.GOOGLE_CLIENT_ID", ""),
            patch("routes.auth_routes.google_id_token.verify_oauth2_token") as verify,
        ):
            response = self.client.post(
                "/api/auth/google", json={"id_token": "valid-google-token"}
            )

        self.assertEqual(response.status_code, 503)
        verify.assert_not_called()


if __name__ == "__main__":
    unittest.main()
