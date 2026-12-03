import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sesi login tersimpan di SharedPreferences dan bisa dipulihkan', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    const user = AuthUser(
      id: 42,
      namaLengkap: 'Siti Aminah',
      email: 'siti@sleepwise.id',
      role: 'user',
      token: 'jwt-token-42',
    );

    container.read(authSessionProvider.notifier).set(user);
    await Future<void>.delayed(Duration.zero);

    final prefs = await SharedPreferences.getInstance();
    final restored = AuthSession.loadSaved(prefs);
    expect(restored, isNotNull);
    expect(restored!.id, 42);
    expect(restored.namaLengkap, 'Siti Aminah');
    expect(restored.email, 'siti@sleepwise.id');
    expect(restored.token, 'jwt-token-42');

    container.read(authSessionProvider.notifier).clear();
    await Future<void>.delayed(Duration.zero);
    expect(AuthSession.loadSaved(prefs), isNull);
  });
}
