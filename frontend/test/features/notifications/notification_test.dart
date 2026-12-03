import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/notifications/data/services/notification_scheduler_service.dart';
import 'package:frontend/features/notifications/domain/entities/app_notification.dart';
import 'package:frontend/features/notifications/domain/entities/notification_settings.dart';
import 'package:frontend/features/notifications/presentation/pages/notification_page.dart';
import 'package:frontend/features/notifications/presentation/providers/notification_provider.dart';
import 'package:frontend/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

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

    test('NotificationSettings serialization and formatted schedule strings', () {
      const settings = NotificationSettings(
        digitalSunsetHour: 22,
        digitalSunsetMinute: 45,
        bedtimeStreakHour: 22,
        bedtimeStreakMinute: 30,
        circadianMilestoneWeekday: DateTime.sunday,
        circadianMilestoneHour: 8,
        circadianMilestoneMinute: 5,
      );

      expect(settings.digitalSunsetTimeFormatted, '22:45');
      expect(settings.bedtimeStreakTimeFormatted, '22:30');
      expect(settings.circadianMilestoneTimeFormatted, '08:05');
      expect(settings.circadianMilestoneWeekdayLabel, 'Minggu');

      final decoded = NotificationSettings.fromJson(settings.toJson());
      expect(decoded.digitalSunsetTimeFormatted, '22:45');
      expect(decoded.bedtimeStreakTimeFormatted, '22:30');
      expect(decoded.circadianMilestoneWeekday, DateTime.sunday);
      expect(decoded.circadianMilestoneTimeFormatted, '08:05');
    });

    test('NotificationSchedulerService computes next daily & weekly occurrences', () {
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

      final sunday =
          scheduler.nextWeeklyOccurrence(DateTime.sunday, 8, 0, from: now);
      expect(sunday.weekday, DateTime.sunday);
      expect(sunday.day, 6);
      expect(sunday.hour, 8);
    });

    test('NotificationSchedulerService scheduleOneShotTest fires callback and foreground stream', () async {
      final scheduler = NotificationSchedulerService();
      addTearDown(scheduler.dispose);

      AppNotification? callbackNotif;
      AppNotification? streamNotif;
      final sub = scheduler.foregroundAlerts.listen((n) => streamNotif = n);
      addTearDown(sub.cancel);

      await scheduler.scheduleOneShotTest(
        type: NotificationType.digitalSunset,
        delay: const Duration(milliseconds: 50),
        pushEnabled: false,
        onFired: (n) => callbackNotif = n,
      );

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(callbackNotif, isNotNull);
      expect(callbackNotif!.type, NotificationType.digitalSunset);
      expect(streamNotif, isNotNull);
      expect(streamNotif!.title, contains('Digital Sunset'));
    });

    test('NotificationListNotifier & NotificationSettingsNotifier persist and schedule', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(notificationsProvider);
      container.read(notificationSettingsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      var list = container.read(notificationsProvider);
      expect(list.length, greaterThanOrEqualTo(3));

      await container
          .read(notificationSettingsProvider.notifier)
          .updateDigitalSunsetTime(21, 15);
      final updatedSettings = container.read(notificationSettingsProvider);
      expect(updatedSettings.digitalSunsetTimeFormatted, '21:15');

      await container
          .read(notificationsProvider.notifier)
          .scheduleTestNotification(
            NotificationType.bedtimeStreak,
            delay: const Duration(milliseconds: 40),
          );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      list = container.read(notificationsProvider);
      expect(list.first.type, NotificationType.bedtimeStreak);
      expect(list.first.triggerReason, contains('Jadwal uji coba'));
    });
  });

  group('Notification Widget Tests', () {
    testWidgets('NotificationPage renders schedule strip and notification cards', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: NotificationPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsWidgets);
      expect(find.text('Harian 22:45'), findsOneWidget);
      expect(find.text('Harian 22:30'), findsOneWidget);
      expect(find.text('Minggu 08:00'), findsOneWidget);
      expect(
        find.text('Batas Waktu Penggunaan Layar (Digital Sunset)'),
        findsOneWidget,
      );
      expect(find.text('Streak Tidur Tepat Waktu'), findsOneWidget);
      expect(find.text('Pencapaian Target Sirkadian'), findsOneWidget);
    });

    testWidgets('Dashboard displays active notification banner, bell icon, and foreground alert', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: SleepWiseApp(initialRoute: '/main'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
      expect(find.text('DIGITAL SUNSET'), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );

      // Simulasikan notifikasi terjadwal masuk saat aplikasi aktif
      await container
          .read(notificationsProvider.notifier)
          .scheduleTestNotification(
            NotificationType.circadianMilestone,
            delay: const Duration(milliseconds: 30),
          );
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump();

      expect(find.text('Pencapaian Target Sirkadian'), findsOneWidget);
    });

    testWidgets(
      'Double-tapping schedule chip and hour inside TimePicker does not crash',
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
          const ProviderScope(
            child: MaterialApp(
              home: NotificationPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap chip jadwal dua kali dengan cepat: hanya satu TimePickerDialog terbuka.
        final chip = find.text('Harian 22:45');
        await tester.tap(chip);
        await tester.tap(chip, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(find.byType(TimePickerDialog), findsOneWidget);

        // Double tap angka jam di dalam TimePickerDialog: tidak boleh error BoxConstraints.
        final hourText = find.descendant(
          of: find.byType(TimePickerDialog),
          matching: find.text('10'),
        );
        expect(hourText, findsOneWidget);
        await tester.tap(hourText);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(hourText);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(TimePickerDialog), findsOneWidget);
      },
    );
  });
}
