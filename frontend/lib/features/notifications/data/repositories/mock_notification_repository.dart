import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_repository.dart';

class MockNotificationRepository implements NotificationRepository {
  List<AppNotification> _notifications = [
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

  NotificationSettings _settings = const NotificationSettings();

  @override
  Future<List<AppNotification>> getNotifications() async {
    return List.unmodifiable(_notifications);
  }

  @override
  Future<void> markAsRead(String id) async {
    _notifications = _notifications.map((n) {
      if (n.id == id) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();
  }

  @override
  Future<void> markAllAsRead() async {
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
  }

  @override
  Future<void> deleteNotification(String id) async {
    _notifications = _notifications.where((n) => n.id != id).toList();
  }

  @override
  Future<void> clearAll() async {
    _notifications = [];
  }

  @override
  Future<void> addNotification(AppNotification notification) async {
    _notifications = [notification, ..._notifications];
  }

  @override
  Future<NotificationSettings> getSettings() async {
    return _settings;
  }

  @override
  Future<void> updateSettings(NotificationSettings settings) async {
    _settings = settings;
  }
}
