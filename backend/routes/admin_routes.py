"""Endpoint khusus admin: melihat daftar user, ban/unban, dan hapus akun."""
from flask import Blueprint, jsonify, request

from database import db
from routes.auth_routes import current_user

admin_bp = Blueprint("admin", __name__, url_prefix="/api/admin")


def _error(message: str, code: int):
    return jsonify({"status": "error", "error": message}), code


def _require_admin():
    """Validasi bahwa pemanggil endpoint sudah login dan memiliki role admin."""
    admin = current_user()
    if admin is None:
        return None, _error("token tidak valid atau kedaluwarsa", 401)
    if admin["role"] != "admin":
        return None, _error("akses ditolak: khusus admin", 403)
    return admin, None


@admin_bp.get("/users")
def get_all_users():
    """Mengambil seluruh daftar user beserta jumlah riwayat prediksinya."""
    _, err = _require_admin()
    if err:
        return err

    rows = db.query_all(
        """
        SELECT
            u.id,
            u.full_name,
            u.email,
            u.role,
            u.is_banned,
            u.banned_at,
            u.ban_reason,
            u.created_at,
            COUNT(p.id) AS total_predictions
        FROM users u
        LEFT JOIN predictions p ON p.user_id = u.id
        GROUP BY u.id
        ORDER BY u.created_at DESC
        """
    )

    for row in rows:
        row["is_banned"] = bool(row["is_banned"])
        if row.get("banned_at"):
            row["banned_at"] = row["banned_at"].isoformat()
        if row.get("created_at"):
            row["created_at"] = row["created_at"].isoformat()

    return jsonify({"status": "success", "count": len(rows), "data": rows})


@admin_bp.patch("/users/<int:user_id>/ban")
def toggle_ban_user(user_id: int):
    """Memblokir (ban) atau membuka blokir (unban) akun user."""
    admin, err = _require_admin()
    if err:
        return err

    if user_id == admin["id"]:
        return _error("Anda tidak dapat memblokir akun Anda sendiri", 400)

    target = db.query_one("SELECT id, full_name, role FROM users WHERE id = %s", (user_id,))
    if target is None:
        return _error("user tidak ditemukan", 404)
    if target["role"] == "admin":
        return _error("sesama akun admin tidak dapat diblokir", 403)

    payload = request.get_json(silent=True) or {}
    should_ban = bool(payload.get("is_banned", True))
    reason = str(payload.get("ban_reason") or "").strip()

    if should_ban:
        final_reason = reason if reason else "Melanggar ketentuan penggunaan aplikasi."
        res = db.execute(
            """
            UPDATE users
            SET is_banned = 1, banned_at = NOW(), ban_reason = %s
            WHERE id = %s
            """,
            (final_reason, user_id),
        )
        action_msg = f"Akun {target['full_name']} berhasil diblokir."
    else:
        res = db.execute(
            """
            UPDATE users
            SET is_banned = 0, banned_at = NULL, ban_reason = NULL
            WHERE id = %s
            """,
            (user_id,),
        )
        action_msg = f"Blokir akun {target['full_name']} berhasil dibuka."

    if res is None:
        return _error("database tidak tersedia", 503)

    return jsonify({"status": "success", "message": action_msg})


@admin_bp.delete("/users/<int:user_id>")
def delete_user(user_id: int):
    """Menghapus akun user dan seluruh data riwayatnya secara permanen."""
    admin, err = _require_admin()
    if err:
        return err

    if user_id == admin["id"]:
        return _error("Anda tidak dapat menghapus akun Anda sendiri", 400)

    target = db.query_one("SELECT id, full_name, role FROM users WHERE id = %s", (user_id,))
    if target is None:
        return _error("user tidak ditemukan", 404)
    if target["role"] == "admin":
        return _error("sesama akun admin tidak dapat dihapus", 403)

    # 1. Hapus riwayat prediksi milik user (karena tabel predictions tidak memakai ON DELETE CASCADE)
    db.execute("DELETE FROM predictions WHERE user_id = %s", (user_id,))

    # 2. Hapus akun user (notifikasi & pengaturan notifikasi otomatis terhapus via CASCADE)
    res = db.execute("DELETE FROM users WHERE id = %s", (user_id,))
    if res is None:
        return _error("database tidak tersedia", 503)

    return jsonify({
        "status": "success",
        "message": f"Akun {target['full_name']} berhasil dihapus permanen.",
    })