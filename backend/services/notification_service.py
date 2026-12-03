"""Layanan notifikasi cerdas untuk SleepWise:
- Batas Waktu Penggunaan Layar (Digital Sunset)
- Streak Tidur Tepat Waktu (Gamifikasi & Kebiasaan)
- Pencapaian Target Sirkadian (Milestones)
"""
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
from database import db


DEFAULT_NOTIFICATIONS = [
    {
        "id": 1,
        "title": "Batas Waktu Penggunaan Layar (Digital Sunset)",
        "message": "Waktu paparan layar malam tersisa 15 menit. Yuk simpan ponselmu agar produksi melatonin tidak terganggu.",
        "category": "digital_sunset",
        "category_label": "Digital Sunset",
        "trigger_reason": "Target Layar Pra-Tidur (Maks 30 Menit)",
        "is_read": False,
        "created_at": datetime.now(timezone.utc).isoformat(),
    },
    {
        "id": 2,
        "title": "Streak Tidur Tepat Waktu",
        "message": "Keren! Kamu sudah tidur tepat waktu selama 5 hari berturut-turut. Pertahankan streak-mu malam ini!",
        "category": "bedtime_streak",
        "category_label": "Gamifikasi & Kebiasaan",
        "trigger_reason": "Konsistensi tidur tepat waktu 5 hari berturut-turut",
        "is_read": False,
        "created_at": datetime.now(timezone.utc).isoformat(),
    },
    {
        "id": 3,
        "title": "Pencapaian Target Sirkadian",
        "message": "Selamat! Kualitas tidurmu masuk kategori 'Baik' selama 7 hari berturut-turut.",
        "category": "circadian_milestone",
        "category_label": "Milestone Sirkadian",
        "trigger_reason": "Kategori kualitas tidur 'Baik' 7 hari berturut-turut",
        "is_read": True,
        "created_at": datetime.now(timezone.utc).isoformat(),
    },
]


def list_notifications(user_id: Optional[int] = None) -> List[Dict[str, Any]]:
    """Ambil daftar notifikasi untuk pengguna (fallback ke default jika database kosong/offline)."""
    try:
        if user_id is not None:
            rows = db.query(
                """
                SELECT id, user_id, title, message, category, trigger_reason, is_read, created_at
                FROM notifications
                WHERE user_id = %s OR user_id IS NULL
                ORDER BY created_at DESC
                LIMIT 50
                """,
                (user_id,),
            )
        else:
            rows = db.query(
                """
                SELECT id, user_id, title, message, category, trigger_reason, is_read, created_at
                FROM notifications
                ORDER BY created_at DESC
                LIMIT 50
                """
            )
        if rows:
            return [
                {
                    "id": r["id"],
                    "title": r["title"],
                    "message": r["message"],
                    "category": r["category"],
                    "category_label": _get_category_label(r["category"]),
                    "trigger_reason": r.get("trigger_reason"),
                    "is_read": bool(r["is_read"]),
                    "created_at": r["created_at"].isoformat() if hasattr(r["created_at"], "isoformat") else str(r["created_at"]),
                }
                for r in rows
            ]
    except Exception:
        pass
    return DEFAULT_NOTIFICATIONS


def mark_as_read(notification_id: int, user_id: Optional[int] = None) -> bool:
    try:
        if user_id is not None:
            db.execute(
                "UPDATE notifications SET is_read = 1 WHERE id = %s AND (user_id = %s OR user_id IS NULL)",
                (notification_id, user_id),
            )
        else:
            db.execute("UPDATE notifications SET is_read = 1 WHERE id = %s", (notification_id,))
        return True
    except Exception:
        return False


def mark_all_as_read(user_id: Optional[int] = None) -> bool:
    try:
        if user_id is not None:
            db.execute("UPDATE notifications SET is_read = 1 WHERE user_id = %s OR user_id IS NULL", (user_id,))
        else:
            db.execute("UPDATE notifications SET is_read = 1")
        return True
    except Exception:
        return False


def get_user_settings(user_id: int) -> Dict[str, Any]:
    default_settings = {
        "digital_sunset_enabled": True,
        "bedtime_streak_enabled": True,
        "circadian_milestone_enabled": True,
        "push_notification_enabled": True,
    }
    try:
        row = db.query_one(
            """
            SELECT digital_sunset_enabled, bedtime_streak_enabled,
                   circadian_milestone_enabled, push_notification_enabled
            FROM user_notification_settings
            WHERE user_id = %s
            """,
            (user_id,),
        )
        if row:
            return {
                "digital_sunset_enabled": bool(row["digital_sunset_enabled"]),
                "bedtime_streak_enabled": bool(row["bedtime_streak_enabled"]),
                "circadian_milestone_enabled": bool(row["circadian_milestone_enabled"]),
                "push_notification_enabled": bool(row["push_notification_enabled"]),
            }
    except Exception:
        pass
    return default_settings


def update_user_settings(user_id: int, payload: Dict[str, Any]) -> Dict[str, Any]:
    digital_sunset = int(bool(payload.get("digital_sunset_enabled", True)))
    bedtime_streak = int(bool(payload.get("bedtime_streak_enabled", True)))
    circadian_milestone = int(bool(payload.get("circadian_milestone_enabled", True)))
    push_enabled = int(bool(payload.get("push_notification_enabled", True)))

    try:
        db.execute(
            """
            INSERT INTO user_notification_settings
                (user_id, digital_sunset_enabled, bedtime_streak_enabled, circadian_milestone_enabled, push_notification_enabled)
            VALUES (%s, %s, %s, %s, %s)
            ON DUPLICATE KEY UPDATE
                digital_sunset_enabled = VALUES(digital_sunset_enabled),
                bedtime_streak_enabled = VALUES(bedtime_streak_enabled),
                circadian_milestone_enabled = VALUES(circadian_milestone_enabled),
                push_notification_enabled = VALUES(push_notification_enabled)
            """,
            (user_id, digital_sunset, bedtime_streak, circadian_milestone, push_enabled),
        )
    except Exception:
        pass

    return {
        "digital_sunset_enabled": bool(digital_sunset),
        "bedtime_streak_enabled": bool(bedtime_streak),
        "circadian_milestone_enabled": bool(circadian_milestone),
        "push_notification_enabled": bool(push_enabled),
    }


def _get_category_label(category: str) -> str:
    labels = {
        "digital_sunset": "Digital Sunset",
        "bedtime_streak": "Gamifikasi & Kebiasaan",
        "circadian_milestone": "Milestone Sirkadian",
    }
    return labels.get(category, "Notifikasi")
