"""Autentikasi: register (role user), login email+kata sandi, profil, daftar user (admin)."""
import hashlib
import hmac
import re
import secrets
import smtplib
import ssl
from email.message import EmailMessage
from urllib.parse import urlencode, urlsplit
from datetime import datetime

from google.auth.exceptions import TransportError
from google.auth.transport.requests import Request as GoogleAuthRequest
from google.oauth2 import id_token as google_id_token
from flask import Blueprint, current_app, jsonify, render_template, request
from itsdangerous import BadSignature, SignatureExpired, URLSafeTimedSerializer
from werkzeug.security import check_password_hash, generate_password_hash

from config import Config
from database import db

auth_bp = Blueprint("auth", __name__, url_prefix="/api/auth")

_EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$")
_signer = URLSafeTimedSerializer(Config.SECRET_KEY, salt="sleepwise-auth")
_reset_signer = URLSafeTimedSerializer(
    Config.SECRET_KEY, salt="sleepwise-password-reset"
)


def _error(message: str, code: int):
    return jsonify({"status": "error", "error": message}), code


def make_token(user: dict) -> str:
    return _signer.dumps({"uid": user["id"], "role": user["role"]})


def read_token(token: str):
    try:
        data = _signer.loads(token, max_age=Config.TOKEN_TTL_SECONDS)
    except (BadSignature, SignatureExpired):
        return None
    return data if isinstance(data, dict) and "uid" in data else None


def public_user(user: dict) -> dict:
    return {
        "id": user["id"],
        "nama_lengkap": user["full_name"],
        "email": user["email"],
        "role": user["role"],
    }


def current_user():
    """User dari header `Authorization: Bearer <token>`, atau None."""
    header = request.headers.get("Authorization", "")
    token = header[7:].strip() if header.lower().startswith("bearer ") else ""
    payload = read_token(token) if token else None
    if payload is None:
        return None
    user = db.query_one(
        "SELECT id, full_name, email, role, is_banned FROM users WHERE id = %s",
        (payload["uid"],),
    )
    # Jika user tidak ada atau baru saja di-ban admin, anggap token tidak sah
    if user is None or user.get("is_banned"):
        return None
    return user


def _clean(payload: dict, *keys):
    for key in keys:
        value = payload.get(key)
        if isinstance(value, str) and value.strip():
            return value.strip()
    return ""


def _password_errors(password: str) -> list[str]:
    errors = []
    if len(password) < 8:
        errors.append("kata sandi minimal 8 karakter")
    if not re.search(r"[A-Z]", password):
        errors.append("kata sandi harus mengandung minimal 1 huruf besar")
    if not re.search(r"[0-9]", password):
        errors.append("kata sandi harus mengandung minimal 1 angka")
    if not re.search(r"[^A-Za-z0-9\s]", password):
        errors.append("kata sandi harus mengandung minimal 1 karakter khusus")
    return errors


def _password_fingerprint(password_hash: str) -> str:
    return hmac.new(
        Config.SECRET_KEY.encode("utf-8"),
        password_hash.encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()


def _send_password_reset_email(email: str, reset_url: str) -> None:
    message = EmailMessage()
    message["Subject"] = "Atur ulang kata sandi SleepWise"
    message["From"] = Config.MAIL_FROM
    message["To"] = email
    message.set_content(
        "Kami menerima permintaan untuk mengatur ulang kata sandi SleepWise.\n\n"
        f"Buka tautan berikut untuk membuat kata sandi baru:\n{reset_url}\n\n"
        f"Tautan berlaku selama "
        f"{max(1, (Config.PASSWORD_RESET_TOKEN_TTL_SECONDS + 59) // 60)} menit. "
        "Jika Anda tidak meminta reset, abaikan email ini."
    )

    with smtplib.SMTP(Config.MAIL_HOST, Config.MAIL_PORT, timeout=10) as smtp:
        smtp.ehlo()
        smtp.starttls(context=ssl.create_default_context())
        smtp.ehlo()
        smtp.login(Config.MAIL_USERNAME, Config.MAIL_PASSWORD)
        smtp.send_message(message)


def _reset_user_from_token(token: str):
    try:
        claims = _reset_signer.loads(
            token, max_age=Config.PASSWORD_RESET_TOKEN_TTL_SECONDS
        )
    except (BadSignature, SignatureExpired):
        return None

    if (
        not isinstance(claims, dict)
        or type(claims.get("uid")) is not int
        or not isinstance(claims.get("fingerprint"), str)
    ):
        return None

    user = db.query_one(
        "SELECT id, password_hash FROM users WHERE id = %s", (claims["uid"],)
    )
    if user is None:
        return None
    if not hmac.compare_digest(
        _password_fingerprint(user["password_hash"]), claims["fingerprint"]
    ):
        return None
    return user


@auth_bp.post("/register")
def register():
    payload = request.get_json(silent=True) or {}
    nama = _clean(payload, "nama_lengkap", "full_name", "nama")
    email = _clean(payload, "email").lower()
    sandi = str(payload.get("kata_sandi") or payload.get("password") or "")

    errors = []
    if len(nama) < 3:
        errors.append("nama lengkap minimal 3 karakter")
    if not _EMAIL_RE.match(email):
        errors.append("format email tidak valid")
    errors.extend(_password_errors(sandi))
    if errors:
        return jsonify({"status": "error", "error": "validasi gagal", "details": errors}), 400

    if db.query_one("SELECT id FROM users WHERE email = %s", (email,)):
        return _error("email sudah terdaftar", 409)

    user_id = db.execute(
        "INSERT INTO users (full_name, email, password_hash, role) VALUES (%s, %s, %s, %s)",
        (nama, email, generate_password_hash(sandi), "user"),
    )
    if user_id is None:
        return _error("database tidak tersedia", 503)

    user = {"id": user_id, "full_name": nama, "email": email, "role": "user"}
    return jsonify({
        "status": "success",
        "message": "registrasi berhasil",
        "data": {**public_user(user), "token": make_token(user)},
    }), 201


@auth_bp.post("/forgot-password")
def forgot_password():
    payload = request.get_json(silent=True) or {}
    email = _clean(payload, "email").lower()
    if not _EMAIL_RE.match(email):
        return _error("format email tidak valid", 400)

    mail_settings = (
        Config.MAIL_HOST,
        Config.MAIL_USERNAME,
        Config.MAIL_PASSWORD,
        Config.MAIL_FROM,
        Config.PUBLIC_BASE_URL,
    )
    public_url = urlsplit(Config.PUBLIC_BASE_URL)
    if (
        not all(mail_settings)
        or public_url.scheme not in {"http", "https"}
        or not public_url.netloc
    ):
        return _error("Layanan reset kata sandi belum dikonfigurasi.", 503)
    if not db.available():
        return _error("database tidak tersedia", 503)

    user = db.query_one(
        "SELECT id, password_hash FROM users WHERE email = %s", (email,)
    )
    if user is None:
        if not db.available():
            return _error("database tidak tersedia", 503)
        return jsonify({
            "status": "success",
            "message": "Jika email terdaftar, tautan reset akan dikirim.",
        }), 202

    token = _reset_signer.dumps({
        "uid": user["id"],
        "fingerprint": _password_fingerprint(user["password_hash"]),
    })
    reset_url = (
        f"{Config.PUBLIC_BASE_URL}/api/auth/reset-password?"
        f"{urlencode({'token': token})}"
    )
    try:
        _send_password_reset_email(email, reset_url)
    except (OSError, smtplib.SMTPException) as exc:
        current_app.logger.error(
            "Password reset email delivery failed: %s", type(exc).__name__
        )
        return _error("Email reset tidak dapat dikirim saat ini. Coba lagi nanti.", 503)

    return jsonify({
        "status": "success",
        "message": "Jika email terdaftar, tautan reset akan dikirim.",
    }), 202


@auth_bp.post("/change-password")
def change_password():
    user = current_user()
    if user is None:
        return _error("token tidak valid atau kedaluwarsa", 401)

    payload = request.get_json(silent=True) or {}
    current_password = payload.get("current_password")
    new_password = payload.get("new_password")
    if not isinstance(current_password, str) or not current_password:
        return _error("kata sandi saat ini wajib diisi", 400)
    if not isinstance(new_password, str):
        return _error("kata sandi baru wajib diisi", 400)
    errors = _password_errors(new_password)
    if errors:
        return jsonify({"status": "error", "error": "validasi gagal", "details": errors}), 400

    stored = db.query_one(
        "SELECT password_hash FROM users WHERE id = %s", (user["id"],)
    )
    if stored is None:
        return _error("akun tidak ditemukan", 404)
    if not check_password_hash(stored["password_hash"], current_password):
        return _error("kata sandi saat ini salah", 401)
    if check_password_hash(stored["password_hash"], new_password):
        return _error("kata sandi baru harus berbeda", 400)
    if db.execute(
        "UPDATE users SET password_hash = %s WHERE id = %s",
        (generate_password_hash(new_password), user["id"]),
    ) is None:
        return _error("database tidak tersedia", 503)
    return jsonify({"status": "success", "message": "kata sandi berhasil diubah"})


@auth_bp.route("/reset-password", methods=["GET", "POST"])
def reset_password():
    if not db.available():
        return render_template(
            "reset_password.html",
            valid=False,
            error="Layanan reset kata sandi sedang tidak tersedia.",
        ), 503

    token = request.args.get("token", "") if request.method == "GET" else request.form.get("token", "")
    user = _reset_user_from_token(token) if token else None
    if user is None:
        return render_template(
            "reset_password.html",
            valid=False,
            error="Tautan tidak valid atau sudah kedaluwarsa. Minta tautan reset baru.",
        ), 400

    expires_minutes = max(
        1, (Config.PASSWORD_RESET_TOKEN_TTL_SECONDS + 59) // 60
    )
    if request.method == "GET":
        return render_template(
            "reset_password.html",
            valid=True,
            token=token,
            expires_minutes=expires_minutes,
        )

    password = request.form.get("password", "")
    confirm_password = request.form.get("confirm_password", "")
    errors = _password_errors(password)
    if password != confirm_password:
        errors.append("konfirmasi kata sandi tidak sama")
    if errors:
        return render_template(
            "reset_password.html",
            valid=True,
            token=token,
            expires_minutes=expires_minutes,
            errors=errors,
        ), 400

    if db.execute(
        "UPDATE users SET password_hash = %s WHERE id = %s",
        (generate_password_hash(password), user["id"]),
    ) is None:
        return render_template(
            "reset_password.html",
            valid=False,
            error="Database tidak tersedia. Coba lagi nanti.",
        ), 503

    return render_template("reset_password.html", success=True)


@auth_bp.post("/google")
def google_login():
    if not Config.GOOGLE_CLIENT_ID:
        return _error("Google sign-in belum dikonfigurasi di backend", 503)

    payload = request.get_json(silent=True) or {}
    credential = payload.get("id_token")
    if not isinstance(credential, str) or not credential.strip() or len(credential) > 8192:
        return _error("id_token Google wajib diisi", 400)

    try:
        claims = google_id_token.verify_oauth2_token(
            credential.strip(), GoogleAuthRequest(), Config.GOOGLE_CLIENT_ID
        )
    except ValueError:
        return _error("token Google tidak valid", 401)
    except TransportError:
        return _error("layanan verifikasi Google sedang tidak tersedia", 503)

    email = claims.get("email")
    if (
        not isinstance(email, str)
        or len(email) > 191
        or not _EMAIL_RE.match(email)
        or claims.get("email_verified") is not True
        or not claims.get("sub")
    ):
        return _error("akun Google harus memiliki email terverifikasi", 401)
    email = email.lower()

    user = db.query_one(
        "SELECT id, full_name, email, role FROM users WHERE email = %s", (email,)
    )
    if user is None:
        name = claims.get("name")
        name = name.strip() if isinstance(name, str) else ""
        if not name:
            name = email.split("@", 1)[0]
        name = name[:100]
        password_hash = generate_password_hash(secrets.token_urlsafe(32))
        user_id = db.execute(
            "INSERT INTO users (full_name, email, password_hash, role) "
            "VALUES (%s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE id = LAST_INSERT_ID(id)",
            (name, email, password_hash, "user"),
        )
        if user_id is None:
            return _error("database tidak tersedia", 503)
        user = db.query_one(
            "SELECT id, full_name, email, role FROM users WHERE id = %s", (user_id,)
        )
        if user is None:
            return _error("database tidak tersedia", 503)

    return jsonify({
        "status": "success",
        "message": "login Google berhasil",
        "data": {**public_user(user), "token": make_token(user)},
    })


@auth_bp.post("/login")
def login():
    payload = request.get_json(silent=True) or {}
    email = _clean(payload, "email").lower()
    sandi = str(payload.get("kata_sandi") or payload.get("password") or "")

    if not email or not sandi:
        return jsonify({
            "status": "error",
            "error": "validasi gagal",
            "details": ["email wajib diisi", "kata sandi wajib diisi"],
        }), 400

    user = db.query_one(
        """SELECT id, full_name, email, role, password_hash, is_banned, ban_reason
           FROM users WHERE email = %s""",
        (email,),
    )
    if user is None:
        return _error("email atau kata sandi salah", 401)
    if not check_password_hash(user["password_hash"], sandi):
        return _error("email atau kata sandi salah", 401)

    # Tolak akses jika akun sedang diblokir oleh admin
    if user.get("is_banned"):
        alasan = user.get("ban_reason") or "Melanggar ketentuan penggunaan SleepWise."
        return _error(f"Akun Anda telah diblokir oleh admin. Alasan: {alasan}", 403)

    return jsonify({
        "status": "success",
        "message": "login berhasil",
        "data": {**public_user(user), "token": make_token(user)},
    })


@auth_bp.get("/me")
def me():
    user = current_user()
    if user is None:
        return _error("token tidak valid atau kedaluwarsa", 401)
    return jsonify({"status": "success", "data": public_user(user)})


@auth_bp.post("/profile")
def update_profile():
    user = current_user()
    if user is None:
        return _error("token tidak valid atau kedaluwarsa", 401)
    
    payload = request.get_json(silent=True) or {}
    
    # Fields allowed to update
    full_name = _clean(payload, "full_name", "nama_lengkap")
    username = _clean(payload, "username")
    email = _clean(payload, "email").lower()
    birth_date_raw = _clean(payload, "birth_date")
    gender = _clean(payload, "gender", "jenis_kelamin")
    occupation = _clean(payload, "occupation", "pekerjaan")
    avatar_id = _clean(payload, "avatar_id", "avatar")
    
    # Validate required fields
    if not full_name or len(full_name) < 3:
        return _error("nama lengkap minimal 3 karakter", 400)

    if email:
        if not _EMAIL_RE.match(email):
            return _error("format email tidak valid", 400)
        existing = db.query_one(
            "SELECT id FROM users WHERE email = %s AND id != %s",
            (email, user["id"]),
        )
        if existing:
            return _error("email sudah digunakan akun lain", 409)
    
    # Parse birth date
    birth_date = None
    if birth_date_raw:
        try:
            birth_date = datetime.strptime(birth_date_raw, "%Y-%m-%d").date()
        except ValueError:
            return _error("format tanggal lahir tidak valid (gunakan YYYY-MM-DD)", 400)
    
    # Validate gender
    valid_genders = ["Laki-laki", "Perempuan", "Lainnya"]
    if gender and gender not in valid_genders:
        return _error(f"jenis kelamin harus salah satu dari {valid_genders}", 400)
    
    # Build update fields
    updates = []
    params = []
    
    if full_name:
        updates.append("full_name = %s")
        params.append(full_name)
    
    if username:
        updates.append("username = %s")
        params.append(username)

    if email:
        updates.append("email = %s")
        params.append(email)
    
    if birth_date:
        updates.append("birth_date = %s")
        params.append(birth_date)
    
    if gender:
        updates.append("gender = %s")
        params.append(gender)
    
    if occupation:
        updates.append("occupation = %s")
        params.append(occupation)
    
    if avatar_id:
        updates.append("avatar_id = %s")
        params.append(avatar_id)
    
    if not updates:
        return _error("tidak ada data yang diubah", 400)
    
    # Add user ID for WHERE clause
    params.append(user["id"])
    
    sql = f"""
        UPDATE users 
        SET {", ".join(updates)}
        WHERE id = %s
    """
    
    success = db.execute(sql, tuple(params)) is not None
    if not success:
        return _error("database tidak tersedia", 503)
    
    # Fetch updated user data
    updated = db.query_one(
        "SELECT id, full_name, email, username, birth_date, gender, occupation, avatar_id, role FROM users WHERE id = %s",
        (user["id"],)
    )
    
    if updated is None:
        return _error("data pengguna tidak ditemukan", 404)
    
    # Format response
    raw_bd = updated.get("birth_date")
    birth_date_iso = (
        raw_bd.isoformat()
        if hasattr(raw_bd, "isoformat")
        else (str(raw_bd) if raw_bd else None)
    )
    profile_data = {
        "id": updated["id"],
        "nama_lengkap": updated["full_name"],
        "email": updated["email"],
        "username": updated.get("username") or "",
        "birth_date": birth_date_iso,
        "gender": updated.get("gender") or "",
        "occupation": updated.get("occupation") or "",
        "avatar_id": updated.get("avatar_id") or "default-1",
        "role": updated["role"]
    }
    
    return jsonify({
        "status": "success",
        "message": "profil berhasil diperbarui",
        "data": profile_data
    })


@auth_bp.get("/profile")
def get_profile():
    user = current_user()
    if user is None:
        return _error("token tidak valid atau kedaluwarsa", 401)
    
    profile = db.query_one(
        "SELECT id, full_name, email, username, birth_date, gender, occupation, avatar_id, role FROM users WHERE id = %s",
        (user["id"],)
    )
    
    if profile is None:
        return _error("profil tidak ditemukan", 404)
    
    raw_bd = profile.get("birth_date")
    birth_date_iso = (
        raw_bd.isoformat()
        if hasattr(raw_bd, "isoformat")
        else (str(raw_bd) if raw_bd else None)
    )
    profile_data = {
        "id": profile["id"],
        "nama_lengkap": profile["full_name"],
        "email": profile["email"],
        "username": profile.get("username") or "",
        "birth_date": birth_date_iso,
        "gender": profile.get("gender") or "",
        "occupation": profile.get("occupation") or "",
        "avatar_id": profile.get("avatar_id") or "default-1",
        "role": profile["role"]
    }
    
    return jsonify({
        "status": "success",
        "data": profile_data
    })
