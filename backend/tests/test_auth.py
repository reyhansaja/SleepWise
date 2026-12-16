"""Test autentikasi: register (role user), login, token, dan gerbang role admin.

Jalankan: .venv\\Scripts\\python.exe -m unittest discover -s backend/tests -v
"""
import sys
import unittest
import uuid
from pathlib import Path
from urllib.parse import parse_qs, urlsplit
from unittest.mock import patch

BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND))

from database import db  # noqa: E402
from werkzeug.security import generate_password_hash  # noqa: E402


class AuthApiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from app import create_app

        cls.client = create_app().test_client()
        if not db.available():
            raise unittest.SkipTest("MySQL tidak aktif")
        cls.email = f"uji-{uuid.uuid4().hex[:8]}@sleepwise.test"
        cls.admin_email = f"admin-{uuid.uuid4().hex[:8]}@sleepwise.test"
        cls.sandi = "Rahasia123!"

    @classmethod
    def tearDownClass(cls):
        db.execute("DELETE FROM users WHERE email IN (%s, %s)", (cls.email, cls.admin_email))

    def test_1_register_then_login(self):
        response = self.client.post("/api/auth/register", json={
            "nama_lengkap": "Budi Uji", "email": self.email, "kata_sandi": self.sandi,
        })
        self.assertEqual(response.status_code, 201, response.get_json())
        data = response.get_json()["data"]
        self.assertEqual(data["role"], "user")
        self.assertEqual(data["email"], self.email)
        self.assertTrue(data["token"])

        login = self.client.post("/api/auth/login", json={"email": self.email, "kata_sandi": self.sandi})
        self.assertEqual(login.status_code, 200, login.get_json())
        self.assertEqual(login.get_json()["data"]["role"], "user")

    def test_2_register_validation(self):
        body = self.client.post(
            "/api/auth/register", json={"nama_lengkap": "Al"}
        ).get_json()
        self.assertIn("nama lengkap minimal 3 karakter", body["details"])
        self.assertIn("format email tidak valid", body["details"])
        self.assertIn("kata sandi minimal 8 karakter", body["details"])
        self.assertIn(
            "kata sandi harus mengandung minimal 1 huruf besar", body["details"]
        )
        self.assertIn("kata sandi harus mengandung minimal 1 angka", body["details"])
        self.assertIn(
            "kata sandi harus mengandung minimal 1 karakter khusus", body["details"]
        )

    def test_weak_password_rejected(self):
        response = self.client.post(
            "/api/auth/register",
            json={
                "nama_lengkap": "Budi Uji",
                "email": f"weak-{uuid.uuid4().hex[:8]}@sleepwise.test",
                "kata_sandi": "lowercase123",
            },
        )
        self.assertEqual(response.status_code, 400)
        details = response.get_json()["details"]
        self.assertIn(
            "kata sandi harus mengandung minimal 1 huruf besar", details
        )
        self.assertIn(
            "kata sandi harus mengandung minimal 1 karakter khusus", details
        )

    def test_3_duplicate_email_rejected(self):
        payload = {"nama_lengkap": "Budi Uji", "email": self.email, "kata_sandi": self.sandi}
        self.assertEqual(self.client.post("/api/auth/register", json=payload).status_code, 409)

    def test_4_wrong_password_rejected(self):
        response = self.client.post(
            "/api/auth/login", json={"email": self.email, "kata_sandi": "salahsekali"}
        )
        self.assertEqual(response.status_code, 401)

    def test_5_token_protects_endpoints(self):
        token = self.client.post(
            "/api/auth/login", json={"email": self.email, "kata_sandi": self.sandi}
        ).get_json()["data"]["token"]

        me = self.client.get("/api/auth/me", headers={"Authorization": f"Bearer {token}"})
        self.assertEqual(me.status_code, 200)
        self.assertEqual(me.get_json()["data"]["email"], self.email)

        self.assertEqual(self.client.get("/api/auth/me").status_code, 401)
        self.assertEqual(
            self.client.get("/api/auth/me", headers={"Authorization": "Bearer palsu"}).status_code, 401
        )
        # user biasa tidak boleh melihat daftar user
        self.assertEqual(
            self.client.get("/api/admin/users", headers={"Authorization": f"Bearer {token}"}).status_code, 403
        )

    def test_change_password_requires_current_and_valid_new_password(self):
        email = f"password-{uuid.uuid4().hex[:8]}@sleepwise.test"
        registration = self.client.post(
            "/api/auth/register",
            json={"nama_lengkap": "Uji Sandi", "email": email, "kata_sandi": self.sandi},
        )
        self.assertEqual(registration.status_code, 201, registration.get_json())
        token = registration.get_json()["data"]["token"]
        headers = {"Authorization": f"Bearer {token}"}
        try:
            wrong = self.client.post(
                "/api/auth/change-password",
                headers=headers,
                json={"current_password": "salah", "new_password": "Baru12345!"},
            )
            self.assertEqual(wrong.status_code, 401)

            weak = self.client.post(
                "/api/auth/change-password",
                headers=headers,
                json={"current_password": self.sandi, "new_password": "lemah"},
            )
            self.assertEqual(weak.status_code, 400)

            changed = self.client.post(
                "/api/auth/change-password",
                headers=headers,
                json={"current_password": self.sandi, "new_password": "Baru12345!"},
            )
            self.assertEqual(changed.status_code, 200, changed.get_json())
            self.assertEqual(
                self.client.post(
                    "/api/auth/login",
                    json={"email": email, "kata_sandi": "Baru12345!"},
                ).status_code,
                200,
            )
        finally:
            db.execute("DELETE FROM users WHERE email = %s", (email,))

    def test_6_admin_can_list_users(self):
        db.execute(
            "INSERT INTO users (full_name, email, password_hash, role) VALUES (%s, %s, %s, 'admin')",
            ("Admin Uji", self.admin_email, generate_password_hash(self.sandi)),
        )
        token = self.client.post(
            "/api/auth/login", json={"email": self.admin_email, "kata_sandi": self.sandi}
        ).get_json()["data"]["token"]

        response = self.client.get("/api/admin/users", headers={"Authorization": f"Bearer {token}"})
        self.assertEqual(response.status_code, 200)
        self.assertIn(self.email, {row["email"] for row in response.get_json()["data"]})

    @patch("routes.auth_routes._send_password_reset_email")
    def test_7_password_reset_link_is_one_time(self, send_email):
        if db.query_one("SELECT id FROM users WHERE email = %s", (self.email,)) is None:
            db.execute(
                "INSERT INTO users (full_name, email, password_hash, role) "
                "VALUES (%s, %s, %s, 'user')",
                ("Budi Uji", self.email, generate_password_hash(self.sandi)),
            )

        with patch.multiple(
            "routes.auth_routes.Config",
            MAIL_HOST="smtp.test",
            MAIL_PORT=587,
            MAIL_USERNAME="smtp-user",
            MAIL_PASSWORD="smtp-password",
            MAIL_FROM="SleepWise <reset@example.com>",
            PUBLIC_BASE_URL="https://sleepwise.example",
            PASSWORD_RESET_TOKEN_TTL_SECONDS=1800,
        ):
            response = self.client.post(
                "/api/auth/forgot-password", json={"email": self.email}
            )
            self.assertEqual(response.status_code, 202, response.get_json())
            self.assertIn("jika email terdaftar", response.get_json()["message"].lower())

            sent_email, reset_url = send_email.call_args.args
            self.assertEqual(sent_email, self.email)
            token = parse_qs(urlsplit(reset_url).query)["token"][0]

            self.assertEqual(
                self.client.get("/api/auth/reset-password", query_string={"token": token}).status_code,
                200,
            )
            weak_reset = self.client.post(
                "/api/auth/reset-password",
                data={
                    "token": token,
                    "password": "weakpassword",
                    "confirm_password": "weakpassword",
                },
            )
            self.assertEqual(weak_reset.status_code, 400)

            reset = self.client.post(
                "/api/auth/reset-password",
                data={
                    "token": token,
                    "password": "Baru12345!",
                    "confirm_password": "Baru12345!",
                },
            )
            self.assertEqual(reset.status_code, 200)
            self.assertIn("berhasil diperbarui", reset.get_data(as_text=True))

            replay = self.client.post(
                "/api/auth/reset-password",
                data={
                    "token": token,
                    "password": "Baru12345!",
                    "confirm_password": "Baru12345!",
                },
            )
            self.assertEqual(replay.status_code, 400)
            login = self.client.post(
                "/api/auth/login",
                json={"email": self.email, "kata_sandi": "Baru12345!"},
            )
            self.assertEqual(login.status_code, 200)

    def test_profile_update_persists_profile_fields(self):
        email = f"profile-{uuid.uuid4().hex[:8]}@sleepwise.test"
        registration = self.client.post(
            "/api/auth/register",
            json={
                "nama_lengkap": "Profil Uji",
                "email": email,
                "kata_sandi": self.sandi,
            },
        )
        self.assertEqual(registration.status_code, 201, registration.get_json())
        token = registration.get_json()["data"]["token"]
        headers = {"Authorization": f"Bearer {token}"}

        try:
            response = self.client.post(
                "/api/auth/profile",
                headers=headers,
                json={
                    "full_name": "Profil Diperbarui",
                    "username": "profil-uji",
                    "email": email,
                    "birth_date": "2000-01-02",
                    "gender": "Perempuan",
                    "occupation": "Mahasiswa",
                    "avatar_id": "avatar-2",
                },
            )
            self.assertEqual(response.status_code, 200, response.get_json())
            self.assertEqual(response.get_json()["data"]["username"], "profil-uji")
            self.assertEqual(response.get_json()["data"]["birth_date"], "2000-01-02")
            self.assertEqual(response.get_json()["data"]["avatar_id"], "avatar-2")

            profile = self.client.get("/api/auth/profile", headers=headers)
            self.assertEqual(profile.status_code, 200, profile.get_json())
            self.assertEqual(
                profile.get_json()["data"]["occupation"], "Mahasiswa"
            )
        finally:
            db.execute("DELETE FROM users WHERE email = %s", (email,))


if __name__ == "__main__":
    unittest.main()
