import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/local_notification_repository.dart';
import '../../data/services/notification_scheduler_service.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return LocalNotificationRepository();
});

final notificationSchedulerProvider =
    Provider<NotificationSchedulerService>((ref) {
  final service = NotificationSchedulerService();
  ref.onDispose(service.dispose);
  return service;
});

class NotificationListNotifier extends Notifier<List<AppNotification>> {
  late final NotificationRepository _repo;
  late final NotificationSchedulerService _scheduler;
  bool _alive = true;

  @override
  List<AppNotification> build() {
    _alive = true;
    ref.onDispose(() => _alive = false);
    _repo = ref.read(notificationRepositoryProvider);
    _scheduler = ref.read(notificationSchedulerProvider);
    _init();
    return [];
  }

  Future<void> _init() async {
    final list = await _repo.getNotifications();
    if (!_alive) return;
    state = list;
  }

  Future<void> addNotification(AppNotification notif) async {
    await _repo.addNotification(notif);
    if (!_alive) return;
    state = [notif, ...state];
  }

  Future<void> markAsRead(String id) async {
    await _repo.markAsRead(id);
    if (!_alive) return;
    state = [
      for (final n in state)
        if (n.id == id) n.copyWith(isRead: true) else n,
    ];
  }

  Future<void> markAllAsRead() async {
    await _repo.markAllAsRead();
    if (!_alive) return;
    state = [for (final n in state) n.copyWith(isRead: true)];
  }

  Future<void> deleteNotification(String id) async {
    await _repo.deleteNotification(id);
    if (!_alive) return;
    state = state.where((n) => n.id != id).toList();
  }

  Future<void> clearAll() async {
    await _repo.clearAll();
    if (!_alive) return;
    state = [];
  }

  Future<void> _triggerImmediate(NotificationType type) async {
    final notif = _scheduler.buildNotification(type);
    await addNotification(notif);
    if (!_alive) return;

    final settings = ref.read(notificationSettingsProvider);
    if (settings.pushNotificationEnabled) {
      await _scheduler.showImmediateOsNotification(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        notification: notif,
      );
    }
    _scheduler.emitForegroundAlert(notif);
  }

  Future<void> triggerDigitalSunset() =>
      _triggerImmediate(NotificationType.digitalSunset);

  Future<void> triggerStreak() =>
      _triggerImmediate(NotificationType.bedtimeStreak);

  Future<void> triggerMilestone() =>
      _triggerImmediate(NotificationType.circadianMilestone);

  /// Jadwalkan notifikasi nyata untuk waktu mendatang (misal 5 detik / 1 menit).
  Future<DateTime> scheduleTestNotification(
    NotificationType type, {
    Duration delay = const Duration(seconds: 5),
  }) async {
    final settings = ref.read(notificationSettingsProvider);
    return _scheduler.scheduleOneShotTest(
      type: type,
      delay: delay,
      pushEnabled: settings.pushNotificationEnabled,
      onFired: (notif) async {
        await addNotification(notif);
      },
    );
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
  late final NotificationSchedulerService _scheduler;
  bool _alive = true;

  @override
  NotificationSettings build() {
    _alive = true;
    ref.onDispose(() => _alive = false);
    _repo = ref.read(notificationRepositoryProvider);
    _scheduler = ref.read(notificationSchedulerProvider);
    _init();
    return const NotificationSettings();
  }

  Future<void> _init() async {
    final settings = await _repo.getSettings();
    if (!_alive) return;
    state = settings;
    await _syncSchedules(settings);
  }

  Future<void> _syncSchedules(NotificationSettings settings) async {
    if (!_alive) return;
    await _scheduler.syncSchedules(
      settings,
      onFired: (notif) async {
        if (!_alive) return;
        await ref.read(notificationsProvider.notifier).addNotification(notif);
      },
    );
  }

  Future<void> _saveAndSync(NotificationSettings updated) async {
    await _repo.updateSettings(updated);
    if (!_alive) return;
    state = updated;
    await _syncSchedules(updated);
  }

  Future<void> toggleDigitalSunset(bool value) async {
    if (value) {
      await _scheduler.requestPermissions();
    }
    await _saveAndSync(state.copyWith(digitalSunsetEnabled: value));
  }

  Future<void> updateDigitalSunsetTime(int hour, int minute) async {
    await _scheduler.requestPermissions();
    await _saveAndSync(
      state.copyWith(
        digitalSunsetEnabled: true,
        digitalSunsetHour: hour,
        digitalSunsetMinute: minute,
      ),
    );
  }

  Future<void> toggleBedtimeStreak(bool value) async {
    if (value) {
      await _scheduler.requestPermissions();
    }
    await _saveAndSync(state.copyWith(bedtimeStreakEnabled: value));
  }

  Future<void> updateBedtimeStreakTime(int hour, int minute) async {
    await _scheduler.requestPermissions();
    await _saveAndSync(
      state.copyWith(
        bedtimeStreakEnabled: true,
        bedtimeStreakHour: hour,
        bedtimeStreakMinute: minute,
      ),
    );
  }

  Future<void> toggleCircadianMilestone(bool value) async {
    if (value) {
      await _scheduler.requestPermissions();
    }
    await _saveAndSync(state.copyWith(circadianMilestoneEnabled: value));
  }

  Future<void> updateCircadianMilestoneSchedule({
    required int weekday,
    required int hour,
    required int minute,
  }) async {
    await _scheduler.requestPermissions();
    await _saveAndSync(
      state.copyWith(
        circadianMilestoneEnabled: true,
        circadianMilestoneWeekday: weekday,
        circadianMilestoneHour: hour,
        circadianMilestoneMinute: minute,
      ),
    );
  }

  Future<void> togglePushNotifications(bool value) async {
    if (value) {
      await _scheduler.requestPermissions();
    }
    await _saveAndSync(state.copyWith(pushNotificationEnabled: value));
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
  NotificationSettingsNotifier.new,
);
