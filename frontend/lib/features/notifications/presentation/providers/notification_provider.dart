import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/mock_notification_repository.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return MockNotificationRepository();
});

class NotificationListNotifier extends Notifier<List<AppNotification>> {
  late final NotificationRepository _repo;

  @override
  List<AppNotification> build() {
    _repo = ref.read(notificationRepositoryProvider);
    _init();
    return [];
  }

  Future<void> _init() async {
    final list = await _repo.getNotifications();
    state = list;
  }

  Future<void> markAsRead(String id) async {
    await _repo.markAsRead(id);
    state = [
      for (final n in state)
        if (n.id == id) n.copyWith(isRead: true) else n,
    ];
  }

  Future<void> markAllAsRead() async {
    await _repo.markAllAsRead();
    state = [for (final n in state) n.copyWith(isRead: true)];
  }

  Future<void> deleteNotification(String id) async {
    await _repo.deleteNotification(id);
    state = state.where((n) => n.id != id).toList();
  }

  Future<void> clearAll() async {
    await _repo.clearAll();
    state = [];
  }

  Future<void> triggerDigitalSunset() async {
    final notif = AppNotification(
      id: 'sunset_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Batas Waktu Penggunaan Layar (Digital Sunset)',
      message:
          'Waktu paparan layar malam tersisa 15 menit. Yuk simpan ponselmu agar produksi melatonin tidak terganggu.',
      type: NotificationType.digitalSunset,
      categoryLabel: 'Digital Sunset',
      triggerReason: 'Target Layar Pra-Tidur (Maks 30 Menit)',
      createdAt: DateTime.now(),
      isRead: false,
    );
    await _repo.addNotification(notif);
    state = [notif, ...state];
  }

  Future<void> triggerStreak() async {
    final notif = AppNotification(
      id: 'streak_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Streak Tidur Tepat Waktu',
      message:
          'Keren! Kamu sudah tidur tepat waktu selama 5 hari berturut-turut. Pertahankan streak-mu malam ini!',
      type: NotificationType.bedtimeStreak,
      categoryLabel: 'Gamifikasi & Kebiasaan',
      triggerReason: 'Konsistensi tidur tepat waktu 5 hari berturut-turut',
      createdAt: DateTime.now(),
      isRead: false,
    );
    await _repo.addNotification(notif);
    state = [notif, ...state];
  }

  Future<void> triggerMilestone() async {
    final notif = AppNotification(
      id: 'milestone_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Pencapaian Target Sirkadian',
      message:
          'Selamat! Kualitas tidurmu masuk kategori \'Baik\' selama 7 hari berturut-turut.',
      type: NotificationType.circadianMilestone,
      categoryLabel: 'Milestone Sirkadian',
      triggerReason: 'Kategori kualitas tidur \'Baik\' 7 hari berturut-turut',
      createdAt: DateTime.now(),
      isRead: false,
    );
    await _repo.addNotification(notif);
    state = [notif, ...state];
  }
}

final notificationsProvider =
    NotifierProvider<NotificationListNotifier, List<AppNotification>>(
  NotificationListNotifier.new,
);

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationsProvider);
  return notifs.where((n) => !n.isRead).length;
});

class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  late final NotificationRepository _repo;

  @override
  NotificationSettings build() {
    _repo = ref.read(notificationRepositoryProvider);
    _init();
    return const NotificationSettings();
  }

  Future<void> _init() async {
    final settings = await _repo.getSettings();
    state = settings;
  }

  Future<void> toggleDigitalSunset(bool value) async {
    final updated = state.copyWith(digitalSunsetEnabled: value);
    await _repo.updateSettings(updated);
    state = updated;
  }

  Future<void> toggleBedtimeStreak(bool value) async {
    final updated = state.copyWith(bedtimeStreakEnabled: value);
    await _repo.updateSettings(updated);
    state = updated;
  }

  Future<void> toggleCircadianMilestone(bool value) async {
    final updated = state.copyWith(circadianMilestoneEnabled: value);
    await _repo.updateSettings(updated);
    state = updated;
  }

  Future<void> togglePushNotifications(bool value) async {
    final updated = state.copyWith(pushNotificationEnabled: value);
    await _repo.updateSettings(updated);
    state = updated;
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
  NotificationSettingsNotifier.new,
);
