import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Alamat backend Flask. Timpa saat run:
/// `flutter run --dart-define=API_BASE=http://192.168.7.2:5000/api`
const _apiOverride = String.fromEnvironment('API_BASE');

/// Android (emulator & HP via USB) butuh `adb reverse tcp:5000 tcp:5000`
/// supaya 127.0.0.1 di perangkat menunjuk backend di laptop.
const apiBase = _apiOverride == '' ? 'http://127.0.0.1:5000/api' : _apiOverride;

class AuthUser {
  const AuthUser({
    required this.id,
    required this.namaLengkap,
    required this.email,
    required this.role,
    required this.token,
  });

  final int id;
  final String namaLengkap;
  final String email;
  final String role;
  final String token;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: (json['id'] as num).toInt(),
    namaLengkap: json['nama_lengkap'] as String? ?? '',
    email: json['email'] as String? ?? '',
    role: json['role'] as String? ?? 'user',
    token: json['token'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama_lengkap': namaLengkap,
    'email': email,
    'role': role,
    'token': token,
  };
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthApi {
  AuthApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.body.isEmpty) return <String, dynamic>{};

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw AuthException(
        'Respons server bukan JSON (HTTP ${response.statusCode}). '
        'Periksa log backend.',
      );
    }

    if (decoded is Map<String, dynamic>) return decoded;
    throw AuthException(
      'Format respons server tidak valid (HTTP ${response.statusCode}).',
    );
  }

  Future<AuthUser> login(String email, String kataSandi) =>
      _post('/auth/login', {'email': email, 'kata_sandi': kataSandi});

  Future<AuthUser> googleLogin(String idToken) =>
      _post('/auth/google', {'id_token': idToken});

  Future<AuthUser> register(
    String namaLengkap,
    String email,
    String kataSandi,
  ) => _post('/auth/register', {
    'nama_lengkap': namaLengkap,
    'email': email,
    'kata_sandi': kataSandi,
  });

  Future<void> requestPasswordReset(String email) async {
    await _postJson('/auth/forgot-password', {'email': email});
  }

  Future<Map<String, dynamic>> getProfile(String token) async {
    final http.Response res;
    try {
      res = await _client
          .get(
            Uri.parse('$apiBase/auth/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw AuthException('Tidak bisa menghubungi server ($apiBase).\n$e');
    }

    final data = _decodeResponse(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data['data'] as Map<String, dynamic>;
    }
    final details = (data['details'] as List?)?.join(', ');
    throw AuthException(
      details ?? (data['error'] as String?) ?? 'Gagal memuat profil.',
    );
  }

  Future<void> changePassword(
    String token, {
    required String currentPassword,
    required String newPassword,
  }) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$apiBase/auth/change-password'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'current_password': currentPassword,
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw AuthException('Tidak bisa menghubungi server ($apiBase).\n$e');
    }
    final data = _decodeResponse(res);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final details = (data['details'] as List?)?.join(', ');
      throw AuthException(
        details ?? (data['error'] as String?) ?? 'Gagal mengubah kata sandi.',
      );
    }
  }

  Future<Map<String, dynamic>> updateProfile(
    String token, {
    required String fullName,
    required String username,
    String? email,
    required String birthDate,
    required String gender,
    required String occupation,
    required String avatarId,
  }) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$apiBase/auth/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'full_name': fullName,
              'username': username,
              if (email != null && email.isNotEmpty) 'email': email,
              'birth_date': birthDate,
              'gender': gender,
              'occupation': occupation,
              'avatar_id': avatarId,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw AuthException('Tidak bisa menghubungi server ($apiBase).\n$e');
    }

    final data = _decodeResponse(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data['data'] as Map<String, dynamic>;
    }
    final details = (data['details'] as List?)?.join(', ');
    throw AuthException(
      details ?? (data['error'] as String?) ?? 'Gagal memperbarui profil.',
    );
  }

  Future<AuthUser> _post(String path, Map<String, String> body) async {
    final data = await _postJson(path, body);
    return AuthUser.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, String> body,
  ) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$apiBase$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw AuthException('Tidak bisa menghubungi server ($apiBase).\n$e');
    }

    final data = _decodeResponse(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    final details = (data['details'] as List?)?.join(', ');
    throw AuthException(
      details ?? (data['error'] as String?) ?? 'Permintaan gagal.',
    );
  }
}

abstract interface class GoogleAuthClient {
  Future<String?> signIn();
}

class PlatformGoogleAuthClient implements GoogleAuthClient {
  PlatformGoogleAuthClient({GoogleSignIn? googleSignIn})
    : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final GoogleSignIn _googleSignIn;
  Future<void>? _initialization;

  @override
  Future<String?> signIn() async {
    const serverClientId = String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
      defaultValue:
          '688504935955-5jm50957vjuhh8mgrpbtbue8ps3sgfgi.apps.googleusercontent.com',
    );
    if (serverClientId.isEmpty) {
      throw AuthException(
        'Google sign-in belum dikonfigurasi. Isi GOOGLE_SERVER_CLIENT_ID saat menjalankan aplikasi.',
      );
    }

    try {
      await (_initialization ??= _googleSignIn.initialize(
        serverClientId: serverClientId,
      ));
      if (!_googleSignIn.supportsAuthenticate()) {
        throw AuthException(
          'Google sign-in saat ini tersedia di Android dan iOS.',
        );
      }

      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthException(
          'Google tidak memberikan ID token. Periksa konfigurasi OAuth.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        if (kDebugMode) {
          debugPrint(
            'Google Sign-In was canceled. On Android this can also indicate an OAuth package, SHA-1, or client ID configuration issue.',
          );
        }
        throw AuthException(
          'Login Google dibatalkan. Jika layar Google tidak terbuka, periksa konfigurasi OAuth Android: package name, SHA-1, dan Web Client ID.',
        );
      }
      throw AuthException(e.description ?? 'Google sign-in gagal.');
    } on PlatformException catch (e) {
      throw AuthException(
        'Google Sign-In gagal (${e.code}): ${e.message ?? 'periksa package name, SHA-1, dan Web Client ID.'}',
      );
    } on MissingPluginException {
      throw AuthException(
        'Plugin Google Sign-In tidak tersedia. Jalankan flutter pub get lalu build ulang aplikasi.',
      );
    }
  }
}

final googleAuthClientProvider = Provider<GoogleAuthClient>(
  (ref) => PlatformGoogleAuthClient(),
);

final authApiProvider = Provider<AuthApi>((ref) => AuthApi());

const _sessionKey = 'sleepwise_auth_session';

/// Di-override di `main.dart` dengan sesi tersimpan dari `SharedPreferences`.
final initialAuthUserProvider = Provider<AuthUser?>((ref) => null);

/// Sesi login. Null = belum login.
final authSessionProvider = NotifierProvider<AuthSession, AuthUser?>(
  AuthSession.new,
);

class AuthSession extends Notifier<AuthUser?> {
  @override
  AuthUser? build() => ref.watch(initialAuthUserProvider);

  static AuthUser? loadSaved(SharedPreferences prefs) {
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final user = AuthUser.fromJson(decoded);
        return user.token.isNotEmpty ? user : null;
      }
    } catch (_) {
      // Abaikan data korup dan mulai sesi baru.
    }
    return null;
  }

  void set(AuthUser? user) {
    state = user;
    SharedPreferences.getInstance().then((prefs) {
      if (user == null) {
        prefs.remove(_sessionKey);
      } else {
        prefs.setString(_sessionKey, jsonEncode(user.toJson()));
      }
    });
  }

  void clear() {
    state = null;
    SharedPreferences.getInstance().then((prefs) => prefs.remove(_sessionKey));
  }
}
