import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/navigation/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart'; // import provider tema global Anda
import 'features/auth/data/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedUser = AuthSession.loadSaved(prefs);

  runApp(
    // Wajib dibungkus ProviderScope agar Riverpod aktif secara global
    ProviderScope(
      overrides: [
        initialAuthUserProvider.overrideWithValue(savedUser),
      ],
      child: SleepWiseApp(
        initialRoute: savedUser != null ? AppRoutes.main : AppRoutes.initialRoute,
      ),
    ),
  );
}

class SleepWiseApp extends ConsumerWidget {
  final String initialRoute;

  const SleepWiseApp({
    super.key,
    this.initialRoute = AppRoutes.initialRoute,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Pantau status tema dari Riverpod (true = dark, false = light)
    final isDarkMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'SleepWise',
      debugShowCheckedModeBanner: false,
      // Daftarkan kedua tema
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      // Ganti mode secara otomatis mengikuti perubahan provider
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      initialRoute: initialRoute,
      routes: AppRoutes.routes,
    );
  }
}