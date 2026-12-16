// Uji AuthApi terhadap backend Flask sungguhan (bukan mock).
// Butuh backend jalan: `python backend/app.py`. Bila server mati, test di-skip.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:frontend/features/auth/data/auth_service.dart';

Future<bool> _serverUp() async {
  final uri = Uri.parse(apiBase).replace(path: '/api/health');
  try {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    final res = await (await client.getUrl(uri)).close();
    await res.drain<void>();
    client.close();
    return res.statusCode == 200;
  } catch (_) {
    return false;
  }
}

void main() {
  late bool up;

  setUpAll(() async => up = await _serverUp());

  test('profile update reports non-JSON server responses clearly', () async {
    final api = AuthApi(
      client: MockClient(
        (_) async => http.Response('<!doctype html><html></html>', 500),
      ),
    );

    await expectLater(
      api.updateProfile(
        'token',
        fullName: 'Profil Uji',
        username: 'profil-uji',
        birthDate: '2000-01-02',
        gender: 'Perempuan',
        occupation: 'Mahasiswa',
        avatarId: 'avatar-1',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          contains('HTTP 500'),
        ),
      ),
    );
  });

  test(
    'change password sends authenticated request and reports server errors',
    () async {
      late http.Request request;
      final api = AuthApi(
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{"status":"success"}', 200);
        }),
      );
      await api.changePassword(
        'test-token',
        currentPassword: 'Current123!',
        newPassword: 'NewPass123!',
      );
      expect(request.url.path, '/api/auth/change-password');
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {
        'current_password': 'Current123!',
        'new_password': 'NewPass123!',
      });

      final rejected = AuthApi(
        client: MockClient(
          (_) async =>
              http.Response('{"error":"kata sandi saat ini salah"}', 401),
        ),
      );
      await expectLater(
        rejected.changePassword(
          'test-token',
          currentPassword: 'wrong',
          newPassword: 'NewPass123!',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'kata sandi saat ini salah',
          ),
        ),
      );
    },
  );

  test('register lalu login lewat backend', () async {
    if (!up) {
      markTestSkipped('backend tidak aktif di $apiBase');
      return;
    }
    final api = AuthApi();
    final email = 'fe-${DateTime.now().millisecondsSinceEpoch}@sleepwise.test';
    const password = 'Rahasia123!';

    final user = await api.register('Budi Frontend', email, password);
    expect(user.role, 'user');
    expect(user.namaLengkap, 'Budi Frontend');
    expect(user.token, isNotEmpty);

    final logged = await api.login(email, password);
    expect(logged.email, email);
    expect(logged.id, user.id);

    await expectLater(
      api.login(email, 'salahsekali'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      api.register('Budi', email, password),
      throwsA(isA<AuthException>()),
    );
  }, timeout: const Timeout(Duration(seconds: 40)));
}
