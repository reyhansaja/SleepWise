import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/notifications/domain/entities/app_notification.dart';
import 'package:frontend/features/notifications/presentation/pages/notification_page.dart';
import 'package:frontend/features/notifications/presentation/providers/notification_provider.dart';
import 'package:frontend/main.dart';

void main() {
  group('Notification Unit & Provider Tests', () {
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

    test('NotificationListNotifier can mark as read, delete, and trigger notifications', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Trigger initial load
      container.read(notificationsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      var list = container.read(notificationsProvider);
      expect(list.length, greaterThanOrEqualTo(3));

      // Check Digital Sunset notification
      final sunsetNotif = list.firstWhere(
        (n) => n.type == NotificationType.digitalSunset,
      );
      expect(sunsetNotif.title, contains('Digital Sunset'));
      expect(sunsetNotif.message, contains('Waktu paparan layar malam tersisa 15 menit'));

      // Mark as read
      await container.read(notificationsProvider.notifier).markAsRead(sunsetNotif.id);
      list = container.read(notificationsProvider);
      expect(list.firstWhere((n) => n.id == sunsetNotif.id).isRead, true);

      // Trigger a new Streak notification
      await container.read(notificationsProvider.notifier).triggerStreak();
      list = container.read(notificationsProvider);
      expect(list.first.type, NotificationType.bedtimeStreak);
      expect(list.first.message, contains('5 hari berturut-turut'));

      // Trigger a new Milestone notification
      await container.read(notificationsProvider.notifier).triggerMilestone();
      list = container.read(notificationsProvider);
      expect(list.first.type, NotificationType.circadianMilestone);
      expect(list.first.message, contains('7 hari berturut-turut'));
    });
  });

  group('Notification Widget Tests', () {
    testWidgets('NotificationPage renders notifications and elements correctly', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: NotificationPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsWidgets);
      expect(find.text('Batas Waktu Penggunaan Layar (Digital Sunset)'), findsOneWidget);
      expect(find.text('Streak Tidur Tepat Waktu'), findsOneWidget);
      expect(find.text('Pencapaian Target Sirkadian'), findsOneWidget);
      expect(find.textContaining('15 menit'), findsWidgets);
      expect(find.textContaining('5 hari berturut-turut'), findsOneWidget);
      expect(find.textContaining('7 hari berturut-turut'), findsOneWidget);
    });

    testWidgets('Dashboard displays active notification banner and bell icon', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: SleepWiseApp(initialRoute: '/main'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
      expect(find.text('DIGITAL SUNSET'), findsOneWidget);
      expect(find.textContaining('Waktu paparan layar malam tersisa 15 menit'), findsOneWidget);
    });
  });
}
