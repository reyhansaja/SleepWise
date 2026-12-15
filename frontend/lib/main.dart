import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/navigation/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/data/auth_service.dart';
import 'features/notifications/data/services/notification_scheduler_service.dart';
import 'features/notifications/domain/entities/app_notification.dart';
import 'features/notifications/presentation/providers/notification_provider.dart';
import 'features/onboarding/presentation/providers/onboarding_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load saved authentication session
  final prefs = await SharedPreferences.getInstance();
  final savedUser = AuthSession.loadSaved(prefs);

  // Inisialisasi layanan notifikasi lokal & minta izin OS sejak awal
  final notificationScheduler = NotificationSchedulerService();
  await notificationScheduler.initialize(requestPermissions: true);

  runApp(
    ProviderScope(
      overrides: [
        initialAuthUserProvider.overrideWithValue(savedUser),
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationSchedulerProvider.overrideWithValue(notificationScheduler),
      ],
      child: SleepWiseApp(
        initialRoute: savedUser != null
            ? AppRoutes.main
            : AppRoutes.initialRoute,
      ),
    ),
  );
}

class SleepWiseApp extends ConsumerStatefulWidget {
  final String initialRoute;

  const SleepWiseApp({
    super.key,
    this.initialRoute = AppRoutes.initialRoute,
  });

  @override
  ConsumerState<SleepWiseApp> createState() => _SleepWiseAppState();
}

class _SleepWiseAppState extends ConsumerState<SleepWiseApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _navigatorKey = GlobalKey<NavigatorState>();

  StreamSubscription<AppNotification>? _alertSub;
  StreamSubscription<String?>? _tapSub;

  @override
  void initState() {
    super.initState();

    final scheduler = ref.read(notificationSchedulerProvider);

    _alertSub = scheduler.foregroundAlerts.listen(
      _showInAppNotificationBanner,
    );

    _tapSub = scheduler.notificationTaps.listen((_) {
      _navigatorKey.currentState?.pushNamed(
        AppRoutes.notifications,
      );
    });
  }

  @override
  void dispose() {
    _alertSub?.cancel();
    _tapSub?.cancel();
    super.dispose();
  }

  void _showInAppNotificationBanner(AppNotification notification) {
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;

    final Color accentColor;
    final IconData iconData;

    switch (notification.type) {
      case NotificationType.digitalSunset:
        accentColor = AppTheme.accentOrange;
        iconData = Icons.smartphone_rounded;
        break;

      case NotificationType.bedtimeStreak:
        accentColor = const Color(0xFFFF5252);
        iconData = Icons.local_fire_department_rounded;
        break;

      case NotificationType.circadianMilestone:
        accentColor = AppTheme.secondary;
        iconData = Icons.emoji_events_rounded;
        break;

      case NotificationType.general:
        accentColor = AppTheme.primary;
        iconData = Icons.notifications_active_rounded;
        break;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          duration: const Duration(seconds: 5),
          backgroundColor: const Color(0xFF192238),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: accentColor.withValues(alpha: 0.6),
            ),
          ),
          content: Row(
            children: [
              Icon(iconData, color: accentColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Lihat',
            textColor: accentColor,
            onPressed: () {
              _navigatorKey.currentState?.pushNamed(
                AppRoutes.notifications,
              );
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeModeProvider);

    // Sinkronisasi jadwal notifikasi otomatis
    ref.watch(notificationSettingsProvider);

    return MaterialApp(
      title: 'SleepWise',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      navigatorKey: _navigatorKey,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode
          ? ThemeMode.dark
          : ThemeMode.light,
      initialRoute: widget.initialRoute,
      routes: AppRoutes.routes,
    );
  }
}