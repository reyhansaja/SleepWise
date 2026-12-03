import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_repository.dart';

class LocalNotificationRepository implements NotificationRepository {
  static const _notificationsKey = 'sleepwise_notifications_v1';
  static const _settingsKey = 'sleepwise_notification_settings_v1';

  List<AppNotification> _memoryNotifications = _seedDefaults();
  NotificationSettings _memorySettings = const NotificationSettings();
  bool _loaded = false;

  static List<AppNotification> _seedDefaults() => [
        AppNotification(
          id: 'notif_1',
          title: 'Batas Waktu Penggunaan Layar (Digital Sunset)',
          message:
              'Waktu paparan layar malam tersisa 15 menit. Yuk simpan ponselmu agar produksi melatonin tidak terganggu.',
          type: NotificationType.digitalSunset,
          categoryLabel: 'Digital Sunset',
          triggerReason: 'Target Layar Pra-Tidur (Maks 30 Menit)',
          createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
          isRead: false,
        ),
        AppNotification(
          id: 'notif_2',
          title: 'Streak Tidur Tepat Waktu',
          message:
              'Keren! Kamu sudah tidur tepat waktu selama 5 hari berturut-turut. Pertahankan streak-mu malam ini!',
          type: NotificationType.bedtimeStreak,
          categoryLabel: 'Gamifikasi & Kebiasaan',
          triggerReason: 'Konsistensi tidur tepat waktu 5 hari berturut-turut',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          isRead: false,
        ),
        AppNotification(
          id: 'notif_3',
          title: 'Pencapaian Target Sirkadian',
          message:
              'Selamat! Kualitas tidurmu masuk kategori \'Baik\' selama 7 hari berturut-turut.',
          type: NotificationType.circadianMilestone,
          categoryLabel: 'Milestone Sirkadian',
          triggerReason: 'Kategori kualitas tidur \'Baik\' 7 hari berturut-turut',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          isRead: true,
        ),
      ];

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;

    final prefs = await _prefs();
    if (prefs == null) return;

    final rawNotifs = prefs.getString(_notificationsKey);
    if (rawNotifs != null) {
      try {
        final decoded = jsonDecode(rawNotifs) as List<dynamic>;
        _memoryNotifications = decoded
            .whereType<Map<String, dynamic>>()
            .map(AppNotification.fromJson)
            .toList();
      } catch (_) {
        _memoryNotifications = _seedDefaults();
      }
    } else {
      await _persistNotifications(prefs);
    }

    final rawSettings = prefs.getString(_settingsKey);
    if (rawSettings != null) {
      try {
        final decoded = jsonDecode(rawSettings) as Map<String, dynamic>;
        _memorySettings = NotificationSettings.fromJson(decoded);
      } catch (_) {
        _memorySettings = const NotificationSettings();
      }
    } else {
      await _persistSettings(prefs);
    }
  }

  Future<void> _persistNotifications([SharedPreferences? prefs]) async {
    final target = prefs ?? await _prefs();
    if (target == null) return;
    final encoded = jsonEncode(
      _memoryNotifications.map((e) => e.toJson()).toList(),
    );
    await target.setString(_notificationsKey, encoded);
  }

  Future<void> _persistSettings([SharedPreferences? prefs]) async {
    final target = prefs ?? await _prefs();
    if (target == null) return;
    await target.setString(_settingsKey, jsonEncode(_memorySettings.toJson()));
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    await _ensureLoaded();
    return List.unmodifiable(_memoryNotifications);
  }

  @override
  Future<void> markAsRead(String id) async {
    await _ensureLoaded();
    _memoryNotifications = _memoryNotifications.map((n) {
      if (n.id == id) return n.copyWith(isRead: true);
      return n;
    }).toList();
    await _persistNotifications();
  }

  @override
  Future<void> markAllAsRead() async {
    await _ensureLoaded();
    _memoryNotifications =
        _memoryNotifications.map((n) => n.copyWith(isRead: true)).toList();
    await _persistNotifications();
  }

  @override
  Future<void> deleteNotification(String id) async {
    await _ensureLoaded();
    _memoryNotifications =
        _memoryNotifications.where((n) => n.id != id).toList();
    await _persistNotifications();
  }

  @override
  Future<void> clearAll() async {
    await _ensureLoaded();
    _memoryNotifications = [];
    await _persistNotifications();
  }

  @override
  Future<void> addNotification(AppNotification notification) async {
    await _ensureLoaded();
    _memoryNotifications = [notification, ..._memoryNotifications];
    await _persistNotifications();
  }

  @override
  Future<NotificationSettings> getSettings() async {
    await _ensureLoaded();
    return _memorySettings;
  }

  @override
  Future<void> updateSettings(NotificationSettings settings) async {
    await _ensureLoaded();
    _memorySettings = settings;
    await _persistSettings();
  }
}
