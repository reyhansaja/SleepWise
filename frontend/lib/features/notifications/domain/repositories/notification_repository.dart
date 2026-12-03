import '../entities/app_notification.dart';
import '../entities/notification_settings.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> deleteNotification(String id);
  Future<void> clearAll();
  Future<void> addNotification(AppNotification notification);
  Future<NotificationSettings> getSettings();
  Future<void> updateSettings(NotificationSettings settings);
}
