import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/history/data/repositories/api_history_repository.dart';
import 'package:frontend/features/history/domain/entities/sleep_record.dart';
import 'package:frontend/features/history/domain/repositories/history_repository.dart';
import 'package:frontend/features/notifications/data/services/notification_scheduler_service.dart';
import 'package:frontend/features/notifications/domain/entities/app_notification.dart';
import 'package:frontend/features/notifications/domain/entities/notification_settings.dart';
import 'package:frontend/features/notifications/presentation/pages/notification_page.dart';
import 'package:frontend/features/notifications/presentation/providers/notification_provider.dart';
import 'package:frontend/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _EmptyHistoryRepository implements HistoryRepository {
  @override
  Future<List<SleepRecord>> getRecords({String? token}) async => const [];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Notification Unit & Scheduler Tests', () {
    test('AppNotification model serialization and deserialization', () {
      final notif = AppNotification(
        id: 'test_1',
        title: 'Batas Waktu Penggunaan Layar (Digital Sunset)',
        message:
            'Waktu paparan layar malam tersisa 15 menit. Yuk simpan ponselmu agar produksi melatonin tidak terganggu.',
        type: NotificationType.digitalSunset,
        categoryLabel: 'Digital Sunset',
        triggerReason: 'Target Layar Pra-Tidur (Maks 30 Menit)',
        createdAt: DateTime.now(),
        isRead: false,
      );

      final json = notif.toJson();
      expect(json['id'], 'test_1');
      expect(json['type'], 'digitalSunset');
      expect(json['category_label'], 'Digital Sunset');

      final fromJson = AppNotification.fromJson(json);
      expect(fromJson.id, notif.id);
      expect(fromJson.title, notif.title);
      expect(fromJson.message, notif.message);
      expect(fromJson.type, NotificationType.digitalSunset);
      expect(fromJson.isRead, false);
    });

    test(
      'NotificationSettings serialization and formatted schedule strings',
      () {
        const settings = NotificationSettings(
          digitalSunsetLeadMinutes: 15,
          idealBedtimeHour: 22,
          idealBedtimeMinute: 30,
          bedtimeStreakHour: 22,
          bedtimeStreakMinute: 30,
        );

        expect(settings.idealBedtimeFormatted, '22:30');
        expect(settings.digitalSunsetTimeFormatted, '22:15');
        expect(settings.digitalSunsetLeadMinutes, 15);
        expect(settings.bedtimeStreakTimeFormatted, '22:30');

        final decoded = NotificationSettings.fromJson(settings.toJson());
        expect(decoded.idealBedtimeFormatted, '22:30');
        expect(decoded.digitalSunsetTimeFormatted, '22:15');
        expect(decoded.digitalSunsetLeadMinutes, 15);
        expect(decoded.bedtimeStreakTimeFormatted, '22:30');
      },
    );

    test('legacy fixed reminder time migrates to lead-time setting', () {
      final settings = NotificationSettings.fromJson({
        'digital_sunset_enabled': true,
        'digital_sunset_hour': 22,
        'digital_sunset_minute': 45,
      });
      expect(settings.digitalSunsetLeadMinutes, 15);
      expect(settings.digitalSunsetTimeFormatted, '22:45');
    });

    test('NotificationSchedulerService computes next daily occurrences', () {
      tz_data.initializeTimeZones();
      final jakarta = tz.getLocation('Asia/Jakarta');
      final scheduler = NotificationSchedulerService();
      addTearDown(scheduler.dispose);

      final now = tz.TZDateTime(jakarta, 2026, 12, 3, 21, 0); // Kamis 21:00
      final sameDay = scheduler.nextDailyOccurrence(22, 45, from: now);
      expect(sameDay.day, 3);
      expect(sameDay.hour, 22);
      expect(sameDay.minute, 45);

      final nextDay = scheduler.nextDailyOccurrence(20, 0, from: now);
      expect(nextDay.day, 4);
      expect(nextDay.hour, 20);
    });

    test(
      'NotificationSchedulerService scheduleOneShotTest fires callback and foreground stream',
      () async {
        final scheduler = NotificationSchedulerService();
        addTearDown(scheduler.dispose);

        AppNotification? callbackNotif;
        AppNotification? streamNotif;
        final sub = scheduler.foregroundAlerts.listen((n) => streamNotif = n);
        addTearDown(sub.cancel);

        await scheduler.scheduleOneShotTest(
          type: NotificationType.digitalSunset,
          delay: const Duration(milliseconds: 50),
          onFired: (n) => callbackNotif = n,
        );

        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect(callbackNotif, isNotNull);
        expect(callbackNotif!.type, NotificationType.digitalSunset);
        expect(streamNotif, isNotNull);
        expect(streamNotif!.title, 'Pengingat Kurangi Layar');
      },
    );

    test(
      'NotificationListNotifier & NotificationSettingsNotifier persist and schedule',
      () async {
        final container = ProviderContainer(
          overrides: [
            historyRepositoryProvider.overrideWithValue(
              _EmptyHistoryRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(notificationsProvider);
        container.read(notificationSettingsProvider);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        await container
            .read(notificationSettingsProvider.notifier)
            .updateDigitalSunsetLeadMinutes(60);
        final updatedSettings = container.read(notificationSettingsProvider);
        expect(updatedSettings.digitalSunsetTimeFormatted, '22:00');
        expect(updatedSettings.digitalSunsetLeadMinutes, 60);
        await container
            .read(notificationSettingsProvider.notifier)
            .updateIdealBedtime(22, 30);
        final bedtimeUpdated = container.read(notificationSettingsProvider);
        expect(bedtimeUpdated.idealBedtimeFormatted, '22:30');
        expect(bedtimeUpdated.digitalSunsetTimeFormatted, '21:30');

        await container
            .read(notificationsProvider.notifier)
            .scheduleTestNotification(
              NotificationType.bedtimeStreak,
              delay: const Duration(milliseconds: 40),
            );
        await Future<void>.delayed(const Duration(milliseconds: 100));

        final list = container.read(notificationsProvider);
        expect(list, isNotEmpty);
        expect(list.first.type, NotificationType.bedtimeStreak);
        expect(list.first.triggerReason, contains('Jadwal uji coba'));
      },
    );
  });

  group('Notification Widget Tests', () {
    testWidgets(
      'NotificationPage renders schedule strip without circadian notification',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              historyRepositoryProvider.overrideWithValue(
                _EmptyHistoryRepository(),
              ),
            ],
            child: const MaterialApp(home: NotificationPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Notifikasi'), findsWidgets);
        expect(find.text('Streak Tidur (Otomatis)'), findsOneWidget);
        expect(find.text('Harian 22:30'), findsOneWidget);
        expect(find.text('Pengingat Kurangi Layar'), findsOneWidget);
        expect(find.text('Pengingat & Streak'), findsOneWidget);
        expect(find.text('Sirkadian'), findsNothing);
        expect(find.text('Pencapaian Target Sirkadian'), findsNothing);
        expect(find.byTooltip('Uji & Jadwalkan Notifikasi'), findsNothing);
        expect(find.text('Simulasikan Pemicu'), findsNothing);
      },
    );

    testWidgets(
      'Dashboard displays active notification banner, bell icon, and foreground alert',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              historyRepositoryProvider.overrideWithValue(
                _EmptyHistoryRepository(),
              ),
            ],
            child: const SleepWiseApp(initialRoute: '/main'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(MaterialApp)),
        );

        await container
            .read(notificationsProvider.notifier)
            .scheduleTestNotification(
              NotificationType.digitalSunset,
              delay: const Duration(milliseconds: 30),
            );
        await tester.pump(const Duration(milliseconds: 80));
        await tester.pump();

        expect(find.text('LAYAR PRA-TIDUR'), findsOneWidget);
        expect(find.text('Pengingat Kurangi Layar'), findsOneWidget);
      },
    );

    testWidgets(
      'Reminder chip opens lead-time choices and updates the daily schedule',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        tester.view.viewInsets = const FakeViewPadding(bottom: 1050);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              historyRepositoryProvider.overrideWithValue(
                _EmptyHistoryRepository(),
              ),
            ],
            child: const MaterialApp(home: NotificationPage()),
          ),
        );
        await tester.pumpAndSettle();

        final chip = find.text('Harian 22:30');
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();

        expect(find.text('15 menit sebelum tidur'), findsOneWidget);
        expect(find.text('30 menit sebelum tidur'), findsOneWidget);
        expect(find.text('60 menit sebelum tidur'), findsOneWidget);
        await tester.tap(find.text('60 menit sebelum tidur'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Harian 22:00'), findsOneWidget);
      },
    );
  });
}
