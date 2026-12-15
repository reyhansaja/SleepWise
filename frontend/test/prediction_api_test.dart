// Uji ApiPredictionRepository terhadap backend Flask sungguhan.
// Jalankan: flutter test --dart-define=API_BASE=http://127.0.0.1:5000/api test/prediction_api_test.dart
// Dilewati bila backend mati.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/data/auth_service.dart' show apiBase;
import 'package:frontend/features/prediction/data/repositories/remote_prediction_repository.dart';
import 'package:frontend/features/prediction/domain/entities/prediction_input.dart';

Future<bool> _serverUp() async {
  try {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    final res = await (await client.getUrl(
      Uri.parse('$apiBase/health'),
    )).close();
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

  test('prediksi lewat backend mengembalikan label + rekomendasi', () async {
    if (!up) {
      markTestSkipped('backend tidak aktif di $apiBase');
      return;
    }

    final repo = RemotePredictionRepository();
    final result = await repo.predict(
      const PredictionInput(
        gender: 'Male',
        age: 30,
        sleepDuration: 5,
        stressLevel: 9,
        heartRate: 88,
        bmiCategory: 'Overweight',
        dailySteps: 3000,
      ),
    );

    expect(result.label, isNotEmpty);
    expect(result.confidence, inInclusiveRange(0.0, 1.0));
    expect(result.recommendations, isNotEmpty);

    final good = await repo.predict(
      const PredictionInput(
        gender: 'Female',
        age: 29,
        sleepDuration: 8.5,
        stressLevel: 2,
        heartRate: 60,
        bmiCategory: 'Normal',
        dailySteps: 9000,
      ),
    );
    expect(good.label, isNotEmpty);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('input ekstrem yang masih valid diproses backend', () async {
    if (!up) {
      markTestSkipped('backend tidak aktif di $apiBase');
      return;
    }

    final repo = RemotePredictionRepository();
    final result = await repo.predict(
      const PredictionInput(
        gender: 'Male',
        age: 25,
        sleepDuration: 0,
        stressLevel: 1,
        heartRate: 30,
        bmiCategory: 'Underweight',
        dailySteps: 1000,
      ),
    );
    expect(result.label, isNotEmpty);
    expect(result.confidence, inInclusiveRange(0.0, 1.0));
  }, timeout: const Timeout(Duration(seconds: 60)));
}
