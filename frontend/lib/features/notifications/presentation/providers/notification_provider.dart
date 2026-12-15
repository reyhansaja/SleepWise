import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../history/domain/entities/sleep_record.dart';
import '../../../history/presentation/pages/history_page.dart';
import '../../../statistics/domain/entities/sleep_stats.dart';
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

/// Menghitung jumlah hari streak tidur berturut-turut dari riwayat database user.
final currentStreakProvider = Provider<int>((ref) {
  final records =
      ref.watch(historyProvider).asData?.value ?? const <SleepRecord>[];
  return SleepStats.calculateDailyStreak(records);
});

/// Menghitung jumlah hari berturut-turut dengan kualitas tidur 'Good'.
final goodQualityStreakProvider = Provider<int>((ref) {
  final records =
      ref.watch(historyProvider).asData?.value ?? const <SleepRecord>[];
  return SleepStats.calculateDailyStreak(
    records.where((r) => r.quality == 'Good').toList(),
  );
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
    final streakDays = ref.read(currentStreakProvider);
    final goodStreakDays = ref.read(goodQualityStreakProvider);
    final notif = _scheduler.buildNotification(
      type,
      streakDays: streakDays,
      goodStreakDays: goodStreakDays,
    );
    await addNotification(notif);
    if (!_alive) return;

    await _scheduler.showImmediateOsNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      notification: notif,
    );
    _scheduler.emitForegroundAlert(notif);
  }

  Future<void> triggerDigitalSunset() =>
      _triggerImmediate(NotificationType.digitalSunset);

  Future<void> triggerStreak() =>
      _triggerImmediate(NotificationType.bedtimeStreak);

  Future<void> triggerMilestone() =>
      _triggerImmediate(NotificationType.circadianMilestone);

  /// Jadwalkan notifikasi nyata untuk waktu mendatang menggunakan streak aktual user.
  Future<DateTime> scheduleTestNotification(
    NotificationType type, {
    Duration delay = const Duration(seconds: 5),
  }) async {
    final streakDays = ref.read(currentStreakProvider);
    final goodStreakDays = ref.read(goodQualityStreakProvider);
    return _scheduler.scheduleOneShotTest(
      type: type,
      delay: delay,
      streakDays: streakDays,
      goodStreakDays: goodStreakDays,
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
  int? _lastKnownStreak;

  @override
  NotificationSettings build() {
    _alive = true;
    ref.onDispose(() => _alive = false);
    _repo = ref.read(notificationRepositoryProvider);
    _scheduler = ref.read(notificationSchedulerProvider);

    // Dengarkan perubahan riwayat tidur dari backend agar jadwal & notifikasi
    // streak otomatis terbarui saat user menambah prediksi tidur baru.
    ref.listen<AsyncValue<List<SleepRecord>>>(historyProvider, (prev, next) {
      final records = next.asData?.value;
      if (records == null) return;
      final newStreak = SleepStats.calculateDailyStreak(records);
      final newGoodStreak = SleepStats.calculateDailyStreak(
        records.where((r) => r.quality == 'Good').toList(),
      );
      _onStreakDataUpdated(newStreak, newGoodStreak);
    });

    _init();
    return const NotificationSettings();
  }

  Future<void> _init() async {
    final saved = await _repo.getSettings();
    if (!_alive) return;
    final settings = saved.copyWith(
      bedtimeStreakEnabled: true,
      pushNotificationEnabled: true,
    );
    await _repo.updateSettings(settings);
    if (!_alive) return;
    state = settings;

    final streakDays = ref.read(currentStreakProvider);
    final goodStreakDays = ref.read(goodQualityStreakProvider);
    _lastKnownStreak = streakDays;
    await _syncSchedules(
      settings,
      streakDays: streakDays,
      goodStreakDays: goodStreakDays,
    );
  }

  Future<void> _onStreakDataUpdated(int newStreak, int newGoodStreak) async {
    if (!_alive) return;
    final previousStreak = _lastKnownStreak;
    _lastKnownStreak = newStreak;

    await _syncSchedules(
      state,
      streakDays: newStreak,
      goodStreakDays: newGoodStreak,
    );

    // Jika streak bertambah dibanding sesi sebelumnya (misal baru selesai prediksi
    // hari ini), kirim notifikasi pencapaian streak secara otomatis.
    if (previousStreak != null && newStreak > previousStreak && newStreak > 0) {
      await ref.read(notificationsProvider.notifier).triggerStreak();
    }
  }

  Future<void> _syncSchedules(
    NotificationSettings settings, {
    int? streakDays,
    int? goodStreakDays,
  }) async {
    if (!_alive) return;
    await _scheduler.syncSchedules(
      settings,
      streakDays: streakDays ?? ref.read(currentStreakProvider),
      goodStreakDays: goodStreakDays ?? ref.read(goodQualityStreakProvider),
      onFired: (notif) async {
        if (!_alive) return;
        await ref.read(notificationsProvider.notifier).addNotification(notif);
      },
    );
  }

  Future<void> _saveAndSync(NotificationSettings updated) async {
    final normalized = updated.copyWith(
      bedtimeStreakEnabled: true,
      pushNotificationEnabled: true,
    );
    await _repo.updateSettings(normalized);
    if (!_alive) return;
    state = normalized;
    await _syncSchedules(normalized);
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
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
  NotificationSettingsNotifier.new,
);