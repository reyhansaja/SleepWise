"""Siapkan database untuk E2E: kolom profil users + akun admin seed.

Dijalankan otomatis oleh Playwright `globalSetup` sebelum test pertama.
Idempoten: aman dijalankan berulang, dan menyelamatkan suite ketika database
dibuat ulang dari schema.sql lama (yang belum punya kolom profil).

Pemakaian manual:  ../.venv/Scripts/python.exe scripts/ensure_db.py
"""
import os
import sys
from pathlib import Path

from werkzeug.security import generate_password_hash

ROOT = Path(__file__).resolve().parents[2]  # repo root
sys.path.insert(0, str(ROOT / "backend"))

from database import db  # noqa: E402

ADMIN_EMAIL = os.getenv("E2E_ADMIN_EMAIL", "admin-e2e@sleepwise.test")
ADMIN_PASSWORD = os.getenv("E2E_ADMIN_PASSWORD", "AdminE2e123!")
ADMIN_NAME = "Admin E2E"

# Diambil dari backend/database/schema.sql; ditambahkan manual bila DB lama.
USER_COLUMNS = {
    "username": "VARCHAR(50) NULL",
    "birth_date": "DATE NULL",
    "gender": "VARCHAR(20) NULL",
    "occupation": "VARCHAR(100) NULL",
    "avatar_id": "VARCHAR(50) NULL DEFAULT 'default-1'",
    "is_banned": "TINYINT(1) NOT NULL DEFAULT 0",
    "banned_at": "TIMESTAMP NULL DEFAULT NULL",
    "ban_reason": "VARCHAR(500) NULL DEFAULT NULL",
}


def ensure_columns() -> None:
    existing = {row["Field"] for row in db.query_all("SHOW COLUMNS FROM users")}
    for name, ddl in USER_COLUMNS.items():
        if name not in existing:
            db.execute(f"ALTER TABLE users ADD COLUMN {name} {ddl}")
            print(f"[e2e] kolom users.{name} ditambahkan")


def ensure_admin() -> None:
    password_hash = generate_password_hash(ADMIN_PASSWORD)
    row = db.query_one("SELECT id FROM users WHERE email = %s", (ADMIN_EMAIL,))
    if row is None:
        db.execute(
            "INSERT INTO users (full_name, email, password_hash, role) VALUES (%s, %s, %s, %s)",
            (ADMIN_NAME, ADMIN_EMAIL, password_hash, "admin"),
        )
        print(f"[e2e] akun admin {ADMIN_EMAIL} dibuat")
        return
    db.execute(
        "UPDATE users SET full_name = %s, password_hash = %s, role = 'admin', "
        "is_banned = 0, banned_at = NULL, ban_reason = NULL WHERE id = %s",
        (ADMIN_NAME, password_hash, row["id"]),
    )
    print(f"[e2e] akun admin {ADMIN_EMAIL} disiapkan ulang (id {row['id']})")


def main() -> int:
    if not db.available():
        print("[e2e] MySQL tidak tersedia; persiapan DB dilewati")
        return 0
    ensure_columns()
    ensure_admin()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
