import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_settings.dart';

/// Layanan penjadwalan notifikasi lokal nyata (OS status bar + alarm internal).
class NotificationSchedulerService {
  static const int digitalSunsetId = 101;
  static const int bedtimeStreakId = 102;
  static const int circadianMilestoneId = 103;
  static const int _oneShotBaseId = 200;

  static const _channelDigitalSunset = AndroidNotificationDetails(
    'sleepwise_digital_sunset',
    'Digital Sunset & Batas Layar',
    channelDescription: 'Pengingat waktu paparan layar malam sebelum tidur',
    icon: 'ic_stat_sleepwise',
    color: Color(0xFFFF9F43),
    importance: Importance.max,
    priority: Priority.high,
    visibility: NotificationVisibility.public,
    category: AndroidNotificationCategory.reminder,
    playSound: true,
    enableVibration: true,
  );

  static const _channelStreak = AndroidNotificationDetails(
    'sleepwise_bedtime_streak',
    'Streak Tidur Tepat Waktu',
    channelDescription: 'Pengingat otomatis menjaga konsistensi streak tidur',
    icon: 'ic_stat_sleepwise',
    color: Color(0xFFFF5252),
    importance: Importance.high,
    priority: Priority.high,
    visibility: NotificationVisibility.public,
    category: AndroidNotificationCategory.reminder,
    playSound: true,
    enableVibration: true,
  );

  static const _channelMilestone = AndroidNotificationDetails(
    'sleepwise_circadian_milestone',
    'Pencapaian Target Sirkadian',
    channelDescription: 'Laporan pencapaian target ritme sirkadian mingguan',
    icon: 'ic_stat_sleepwise',
    color: Color(0xFF4ECDC4),
    importance: Importance.high,
    priority: Priority.high,
    visibility: NotificationVisibility.public,
    category: AndroidNotificationCategory.reminder,
    playSound: true,
    enableVibration: true,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final Map<String, Timer> _activeTimers = {};
  final StreamController<AppNotification> _foregroundAlertController =
      StreamController<AppNotification>.broadcast();
  final StreamController<String?> _notificationTapController =
      StreamController<String?>.broadcast();

  bool _initialized = false;
  bool _pluginAvailable = true;
  bool _tzInitialized = false;
  bool _disposed = false;
  int _nextOneShotId = _oneShotBaseId;

  NotificationSchedulerService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  Stream<AppNotification> get foregroundAlerts =>
      _foregroundAlertController.stream;

  Stream<String?> get notificationTaps => _notificationTapController.stream;

  void _ensureTimezoneInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(_resolveLocalLocation());
    _tzInitialized = true;
  }

  tz.Location _resolveLocalLocation() {
    final offset = DateTime.now().timeZoneOffset;
    final hours = offset.inHours;

    if (offset.inMinutes == 420) return tz.getLocation('Asia/Jakarta');
    if (offset.inMinutes == 480) return tz.getLocation('Asia/Makassar');
    if (offset.inMinutes == 540) return tz.getLocation('Asia/Jayapura');

    if (hours == 0) return tz.getLocation('UTC');
    final etcName = hours > 0 ? 'Etc/GMT-$hours' : 'Etc/GMT+${hours.abs()}';
    try {
      return tz.getLocation(etcName);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  Future<void> initialize({bool requestPermissions = true}) async {
    _ensureTimezoneInitialized();
    if (_initialized) {
      if (requestPermissions) {
        await this.requestPermissions();
      }
      return;
    }

    const androidSettings = AndroidInitializationSettings('ic_stat_sleepwise');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Buka Notifikasi',
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'SleepWise',
      appUserModelId: 'com.sleepwise.app',
      guid: '8f12c9b4-4b23-4c9a-9f51-6e3f27b20111',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    try {
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          if (!_notificationTapController.isClosed) {
            _notificationTapController.add(response.payload);
          }
        },
      );
      _pluginAvailable = true;

      await _createAndroidNotificationChannels();

      if (requestPermissions) {
        await this.requestPermissions();
      }
    } on MissingPluginException {
      _pluginAvailable = false;
    } catch (e) {
      debugPrint('NotificationSchedulerService init warning: $e');
      _pluginAvailable = false;
    }

    _initialized = true;
  }

  Future<void> _createAndroidNotificationChannels() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    for (final details in const [
      _channelDigitalSunset,
      _channelStreak,
      _channelMilestone,
    ]) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          details.channelId,
          details.channelName,
          description: details.channelDescription,
          importance: details.importance,
          playSound: details.playSound,
          enableVibration: details.enableVibration,
        ),
      );
    }
  }

  Future<bool> requestPermissions() async {
    if (!_pluginAvailable) return false;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        await androidPlugin?.requestExactAlarmsPermission();
        return granted ?? true;
      }
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
    } on MissingPluginException {
      _pluginAvailable = false;
    } catch (e) {
      debugPrint('Request notification permission warning: $e');
    }
    return false;
  }

  tz.TZDateTime nextDailyOccurrence(
    int hour,
    int minute, {
    tz.TZDateTime? from,
  }) {
    _ensureTimezoneInitialized();
    final now = from ?? tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime nextWeeklyOccurrence(
    int weekday,
    int hour,
    int minute, {
    tz.TZDateTime? from,
  }) {
    _ensureTimezoneInitialized();
    var scheduled = nextDailyOccurrence(hour, minute, from: from);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  AppNotification buildNotification(
    NotificationType type, {
    int streakDays = 0,
    int goodStreakDays = 0,
    String? customTriggerReason,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    switch (type) {
      case NotificationType.digitalSunset:
        return AppNotification(
          id: 'sunset_$nowMs',
          title: 'Batas Waktu Penggunaan Layar (Digital Sunset)',
          message:
              'Waktu paparan layar malam tersisa 15 menit. Yuk simpan ponselmu agar produksi melatonin tidak terganggu.',
          type: NotificationType.digitalSunset,
          categoryLabel: 'Digital Sunset',
          triggerReason:
              customTriggerReason ?? 'Target Layar Pra-Tidur (Maks 30 Menit)',
          createdAt: DateTime.now(),
          isRead: false,
        );
      case NotificationType.bedtimeStreak:
        if (streakDays > 0) {
          return AppNotification(
            id: 'streak_$nowMs',
            title: 'Streak Tidur: $streakDays Hari Berturut-turut',
            message:
                'Keren! Kamu sudah konsisten mencatat evaluasi tidur selama $streakDays hari berturut-turut. Pertahankan streak-mu malam ini!',
            type: NotificationType.bedtimeStreak,
            categoryLabel: 'Gamifikasi & Kebiasaan',
            triggerReason: customTriggerReason ??
                'Terdeteksi otomatis dari riwayat ($streakDays hari berturut-turut)',
            createdAt: DateTime.now(),
            isRead: false,
          );
        }
        return AppNotification(
          id: 'streak_$nowMs',
          title: 'Mulai Streak Tidurmu Hari Ini',
          message:
              'Streak tidurmu saat ini masih 0 hari. Yuk isi evaluasi tidurmu malam ini untuk mulai membangun streak!',
          type: NotificationType.bedtimeStreak,
          categoryLabel: 'Gamifikasi & Kebiasaan',
          triggerReason: customTriggerReason ??
              'Terdeteksi otomatis dari riwayat (0 hari aktif)',
          createdAt: DateTime.now(),
          isRead: false,
        );
      case NotificationType.circadianMilestone:
        if (goodStreakDays > 0) {
          return AppNotification(
            id: 'milestone_$nowMs',
            title: 'Pencapaian Target Sirkadian ($goodStreakDays Hari)',
            message:
                'Selamat! Kualitas tidurmu masuk kategori \'Baik\' selama $goodStreakDays hari berturut-turut.',
            type: NotificationType.circadianMilestone,
            categoryLabel: 'Milestone Sirkadian',
            triggerReason: customTriggerReason ??
                'Kategori kualitas tidur \'Baik\' $goodStreakDays hari berturut-turut',
            createdAt: DateTime.now(),
            isRead: false,
          );
        }
        return AppNotification(
          id: 'milestone_$nowMs',
          title: 'Laporan Ritme Sirkadian Mingguan',
          message:
              'Belum ada rentetan kualitas tidur \'Baik\' berturut-turut saat ini. Jaga pola tidurmu untuk meraih milestone!',
          type: NotificationType.circadianMilestone,
          categoryLabel: 'Milestone Sirkadian',
          triggerReason: customTriggerReason ??
              'Evaluasi sirkadian mingguan (0 hari Baik berturut-turut)',
          createdAt: DateTime.now(),
          isRead: false,
        );
      case NotificationType.general:
        return AppNotification(
          id: 'general_$nowMs',
          title: 'Pengingat SleepWise',
          message: 'Waktunya memeriksa kualitas istirahat dan jadwal tidurmu.',
          type: NotificationType.general,
          categoryLabel: 'Pengingat',
          triggerReason: customTriggerReason ?? 'Jadwal harian',
          createdAt: DateTime.now(),
          isRead: false,
        );
    }
  }

  NotificationDetails _detailsFor(NotificationType type) {
    final AndroidNotificationDetails androidDetails;
    switch (type) {
      case NotificationType.digitalSunset:
        androidDetails = _channelDigitalSunset;
        break;
      case NotificationType.bedtimeStreak:
        androidDetails = _channelStreak;
        break;
      case NotificationType.circadianMilestone:
      case NotificationType.general:
        androidDetails = _channelMilestone;
        break;
    }
    return NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// Sinkronkan seluruh jadwal (OS notification + foreground timer)
  /// menggunakan jumlah [streakDays] & [goodStreakDays] aktual dari database.
  Future<void> syncSchedules(
    NotificationSettings settings, {
    int streakDays = 0,
    int goodStreakDays = 0,
    required FutureOr<void> Function(AppNotification notification) onFired,
    bool enableForegroundTimers = true,
  }) async {
    await initialize(requestPermissions: true);
    if (_disposed) return;

    _cancelForegroundTimers();
    await _cancelFixedOsSchedules();

    if (settings.digitalSunsetEnabled) {
      final nextDate = nextDailyOccurrence(
        settings.digitalSunsetHour,
        settings.digitalSunsetMinute,
      );
      final sample = buildNotification(
        NotificationType.digitalSunset,
        customTriggerReason:
            'Terjadwal harian pukul ${settings.digitalSunsetTimeFormatted}',
      );
      await _scheduleOsNotification(
        id: digitalSunsetId,
        title: sample.title,
        body: sample.message,
        scheduledDate: nextDate,
        type: NotificationType.digitalSunset,
        payload: 'digitalSunset',
        matchComponents: DateTimeComponents.time,
      );
      if (enableForegroundTimers) {
        _scheduleForegroundRecurring(
          key: 'digital_sunset',
          scheduledDate: nextDate,
          nextDateBuilder: () => nextDailyOccurrence(
            settings.digitalSunsetHour,
            settings.digitalSunsetMinute,
          ),
          notificationBuilder: () => buildNotification(
            NotificationType.digitalSunset,
            customTriggerReason:
                'Terjadwal harian pukul ${settings.digitalSunsetTimeFormatted}',
          ),
          onFired: onFired,
        );
      }
    }

    // Pengingat Streak Tidur berjalan otomatis setiap hari tanpa setting manual user.
    {
      final nextDate = nextDailyOccurrence(
        settings.bedtimeStreakHour,
        settings.bedtimeStreakMinute,
      );
      final sample = buildNotification(
        NotificationType.bedtimeStreak,
        streakDays: streakDays,
      );
      await _scheduleOsNotification(
        id: bedtimeStreakId,
        title: sample.title,
        body: sample.message,
        scheduledDate: nextDate,
        type: NotificationType.bedtimeStreak,
        payload: 'bedtimeStreak',
        matchComponents: DateTimeComponents.time,
      );
      if (enableForegroundTimers) {
        _scheduleForegroundRecurring(
          key: 'bedtime_streak',
          scheduledDate: nextDate,
          nextDateBuilder: () => nextDailyOccurrence(
            settings.bedtimeStreakHour,
            settings.bedtimeStreakMinute,
          ),
          notificationBuilder: () => buildNotification(
            NotificationType.bedtimeStreak,
            streakDays: streakDays,
          ),
          onFired: onFired,
        );
      }
    }

    if (settings.circadianMilestoneEnabled) {
      final nextDate = nextWeeklyOccurrence(
        settings.circadianMilestoneWeekday,
        settings.circadianMilestoneHour,
        settings.circadianMilestoneMinute,
      );
      final sample = buildNotification(
        NotificationType.circadianMilestone,
        goodStreakDays: goodStreakDays,
      );
      await _scheduleOsNotification(
        id: circadianMilestoneId,
        title: sample.title,
        body: sample.message,
        scheduledDate: nextDate,
        type: NotificationType.circadianMilestone,
        payload: 'circadianMilestone',
        matchComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      if (enableForegroundTimers) {
        _scheduleForegroundRecurring(
          key: 'circadian_milestone',
          scheduledDate: nextDate,
          nextDateBuilder: () => nextWeeklyOccurrence(
            settings.circadianMilestoneWeekday,
            settings.circadianMilestoneHour,
            settings.circadianMilestoneMinute,
          ),
          notificationBuilder: () => buildNotification(
            NotificationType.circadianMilestone,
            goodStreakDays: goodStreakDays,
          ),
          onFired: onFired,
        );
      }
    }
  }

  /// Jadwalkan notifikasi uji satu kali menggunakan data streak aktual user.
  Future<DateTime> scheduleOneShotTest({
    required NotificationType type,
    required Duration delay,
    int streakDays = 0,
    int goodStreakDays = 0,
    required FutureOr<void> Function(AppNotification notification) onFired,
    bool enableForegroundTimer = true,
  }) async {
    await initialize(requestPermissions: true);
    final triggerReason = delay.inSeconds < 60
        ? 'Jadwal uji coba (${delay.inSeconds} detik)'
        : 'Jadwal uji coba (${delay.inMinutes} menit)';
    final notif = buildNotification(
      type,
      streakDays: streakDays,
      goodStreakDays: goodStreakDays,
      customTriggerReason: triggerReason,
    );
    final scheduledAt = tz.TZDateTime.now(tz.local).add(delay);

    final id = _nextOneShotId++;
    if (delay <= Duration.zero) {
      await showImmediateOsNotification(
        id: id,
        notification: notif,
      );
    } else {
      await _scheduleOsNotification(
        id: id,
        title: notif.title,
        body: notif.message,
        scheduledDate: scheduledAt,
        type: type,
        payload: type.name,
      );
    }

    if (enableForegroundTimer && !_disposed) {
      final timerKey = 'oneshot_${DateTime.now().microsecondsSinceEpoch}';
      _activeTimers[timerKey] = Timer(delay, () async {
        _activeTimers.remove(timerKey);
        if (_disposed) return;
        final firedNotif = buildNotification(
          type,
          streakDays: streakDays,
          goodStreakDays: goodStreakDays,
          customTriggerReason: triggerReason,
        );
        await onFired(firedNotif);
        emitForegroundAlert(firedNotif);
      });
    }

    return scheduledAt;
  }

  Future<void> showImmediateOsNotification({
    required int id,
    required AppNotification notification,
  }) async {
    await initialize(requestPermissions: true);
    if (!_pluginAvailable) return;

    try {
      await _plugin.show(
        id: id,
        title: notification.title,
        body: notification.message,
        notificationDetails: _detailsFor(notification.type),
        payload: notification.type.name,
      );
    } on MissingPluginException {
      _pluginAvailable = false;
    } catch (e) {
      debugPrint('showImmediateOsNotification warning: $e');
    }
  }

  void emitForegroundAlert(AppNotification notification) {
    if (!_disposed && !_foregroundAlertController.isClosed) {
      _foregroundAlertController.add(notification);
    }
  }

  Future<List<PendingNotificationRequest>> getPendingOsNotifications() async {
    await initialize(requestPermissions: false);
    if (!_pluginAvailable) return const [];
    try {
      return await _plugin.pendingNotificationRequests();
    } on MissingPluginException {
      _pluginAvailable = false;
    } catch (e) {
      debugPrint('getPendingOsNotifications warning: $e');
    }
    return const [];
  }

  Future<void> _scheduleOsNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationType type,
    String? payload,
    DateTimeComponents? matchComponents,
  }) async {
    if (!_pluginAvailable) return;
    final details = _detailsFor(type);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
        matchDateTimeComponents: matchComponents,
      );
    } on MissingPluginException {
      _pluginAvailable = false;
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
          matchDateTimeComponents: matchComponents,
        );
      } catch (e) {
        debugPrint('zonedSchedule fallback warning: $e');
      }
    }
  }

  void _scheduleForegroundRecurring({
    required String key,
    required tz.TZDateTime scheduledDate,
    required tz.TZDateTime Function() nextDateBuilder,
    required AppNotification Function() notificationBuilder,
    required FutureOr<void> Function(AppNotification notification) onFired,
  }) {
    if (_disposed) return;
    final now = tz.TZDateTime.now(tz.local);
    final delay = scheduledDate.difference(now);
    final effectiveDelay = delay.isNegative ? const Duration(seconds: 1) : delay;

    _activeTimers[key]?.cancel();
    _activeTimers[key] = Timer(effectiveDelay, () async {
      if (_disposed) return;
      final notif = notificationBuilder();
      await onFired(notif);
      emitForegroundAlert(notif);

      final nextDate = nextDateBuilder();
      _scheduleForegroundRecurring(
        key: key,
        scheduledDate: nextDate,
        nextDateBuilder: nextDateBuilder,
        notificationBuilder: notificationBuilder,
        onFired: onFired,
      );
    });
  }

  Future<void> _cancelFixedOsSchedules() async {
    if (!_pluginAvailable) return;
    for (final id in const [
      digitalSunsetId,
      bedtimeStreakId,
      circadianMilestoneId,
    ]) {
      try {
        await _plugin.cancel(id: id);
      } on MissingPluginException {
        _pluginAvailable = false;
        break;
      } catch (_) {}
    }
  }

  void _cancelForegroundTimers() {
    for (final timer in _activeTimers.values) {
      timer.cancel();
    }
    _activeTimers.clear();
  }

  void dispose() {
    _disposed = true;
    _cancelForegroundTimers();
    if (!_foregroundAlertController.isClosed) {
      _foregroundAlertController.close();
    }
    if (!_notificationTapController.isClosed) {
      _notificationTapController.close();
    }
  }
}