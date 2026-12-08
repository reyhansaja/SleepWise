import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/navigation/app_routes.dart';
import 'package:frontend/core/theme/theme_provider.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import 'package:frontend/features/onboarding/presentation/pages/onboarding_guide_page.dart';
import 'package:frontend/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:frontend/features/onboarding/presentation/widgets/onboarding_checklist_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Checklist Card tampil dengan 4 langkah, hanya ada tombol Lewati (tanpa X), dan menyembunyikan kartu',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OnboardingChecklistCard(onTabSelected: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingChecklistCard), findsOneWidget);
    expect(find.text('Panduan Pengguna Baru'), findsOneWidget);
    expect(find.text('0/4 langkah selesai'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();

    expect(find.text('Panduan Pengguna Baru'), findsNothing);
    expect(container.read(onboardingProvider).isDismissed, isTrue);
  });

  testWidgets(
      'Klik item checklist menavigasi tanpa langsung mencentang sebelum aksi nyata',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    int? selectedTab;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OnboardingChecklistCard(
                onTabSelected: (index) => selectedTab = index,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('3. Kenali Target Sirkadian & Tema'));
    await tester.pumpAndSettle();

    expect(selectedTab, 4);
    expect(
      container.read(onboardingProvider).isStepCompleted('circadian_target'),
      isFalse,
    );

    // Simulasikan aksi nyata: toggle tema
    container.read(themeModeProvider.notifier).toggle();
    await tester.pumpAndSettle();

    expect(
      container.read(onboardingProvider).isStepCompleted('circadian_target'),
      isTrue,
    );
    expect(find.text('1/4 langkah selesai'), findsOneWidget);
  });

  testWidgets(
      'Checklist Card otomatis hilang dari tampilan setelah 100% (4/4) selesai',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OnboardingChecklistCard(onTabSelected: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final notifier = container.read(onboardingProvider.notifier);
    notifier.completeStep('edit_profile');
    notifier.completeStep('first_predict');
    notifier.completeStep('circadian_target');
    notifier.completeStep('history_stats');
    await tester.pumpAndSettle();

    expect(container.read(onboardingProvider).isAllCompleted, isTrue);
    expect(find.text('Panduan Pengguna Baru'), findsNothing);
  });

  testWidgets(
      'OnboardingGuidePage full-page hanya punya tombol Lewati (tanpa X) dan menuju /main saat initial flow',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          home: const OnboardingGuidePage(isInitialFlow: true),
          routes: {
            AppRoutes.main: (_) => const Scaffold(body: Text('Main Dashboard')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Panduan SleepWise'), findsOneWidget);
    expect(find.text('Langkah 1 dari 4'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.text('Main Dashboard'), findsOneWidget);
  });

  testWidgets(
      'Di langkah 4 dari 4 saat dibuka dari Profil, tersedia opsi Muat Panduan Kembali',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    container.read(onboardingProvider.notifier).completeStep('edit_profile');
    container.read(onboardingProvider.notifier).dismissGuide();
    expect(container.read(onboardingProvider).isDismissed, isTrue);
    expect(container.read(onboardingProvider).completedCount, 1);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const OnboardingGuidePage(isInitialFlow: false),
                    ),
                  ),
                  child: const Text('Buka Panduan'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Panduan'));
    await tester.pumpAndSettle();

    // Geser hingga Langkah 4 dari 4
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Langkah 4 dari 4'), findsOneWidget);
    expect(find.text('Muat Panduan Kembali'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tap(find.text('Muat Panduan Kembali'));
    await tester.pumpAndSettle();

    expect(container.read(onboardingProvider).isDismissed, isFalse);
    expect(container.read(onboardingProvider).completedCount, 0);
  });

  test('Progress onboarding tersimpan persisten per akun dan terisolasi antar akun',
      () async {
    final prefs = await SharedPreferences.getInstance();
    const userA = AuthUser(
      id: 1,
      namaLengkap: 'User A',
      email: 'a@example.com',
      role: 'user',
      token: 'tok-a',
    );
    const userB = AuthUser(
      id: 2,
      namaLengkap: 'User B',
      email: 'b@example.com',
      role: 'user',
      token: 'tok-b',
    );

    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );

    // Login sebagai User A dan selesaikan 2 langkah
    container.read(authSessionProvider.notifier).set(userA);
    container.read(onboardingProvider.notifier).completeStep('edit_profile');
    container.read(onboardingProvider.notifier).completeStep('first_predict');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(container.read(onboardingProvider).completedCount, 2);

    // Ganti akun ke User B -> progress harus fresh (0/4)
    container.read(authSessionProvider.notifier).set(userB);
    expect(container.read(onboardingProvider).completedCount, 0);

    // Simulasikan restart app & login ulang sebagai User A -> progress 2/4 tetap tersimpan
    final containerRestarted = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialAuthUserProvider.overrideWithValue(userA),
      ],
    );
    expect(containerRestarted.read(onboardingProvider).completedCount, 2);
    expect(
      containerRestarted.read(onboardingProvider).isStepCompleted('edit_profile'),
      isTrue,
    );
    expect(
      containerRestarted.read(onboardingProvider).isStepCompleted('first_predict'),
      isTrue,
    );
  });
}
