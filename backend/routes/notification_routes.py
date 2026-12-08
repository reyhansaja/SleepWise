"""Endpoint API Notifikasi SleepWise."""
from flask import Blueprint, jsonify, request
from routes.auth_routes import current_user
from services import notification_service

notification_bp = Blueprint("notifications", __name__, url_prefix="/api/notifications")


@notification_bp.get("")
def get_notifications():
    user = current_user()
    user_id = user["id"] if user else None
    notifs = notification_service.list_notifications(user_id=user_id)
    return jsonify({"count": len(notifs), "data": notifs})


@notification_bp.post("/<int:notif_id>/read")
def mark_read(notif_id: int):
    user = current_user()
    user_id = user["id"] if user else None
    ok = notification_service.mark_as_read(notif_id, user_id=user_id)
    return jsonify({"success": ok, "id": notif_id})


@notification_bp.post("/read-all")
def mark_all_read():
    user = current_user()
    user_id = user["id"] if user else None
    ok = notification_service.mark_all_as_read(user_id=user_id)
    return jsonify({"success": ok})


@notification_bp.get("/settings")
def get_settings():
    user = current_user()
    user_id = user["id"] if user else 0
    settings = notification_service.get_user_settings(user_id)
    return jsonify(settings)


@notification_bp.put("/settings")
def update_settings():
    user = current_user()
    user_id = user["id"] if user else 0
    payload = request.get_json(silent=True) or {}
    updated = notification_service.update_user_settings(user_id, payload)
    return jsonify(updated)
