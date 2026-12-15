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
    final res = await (await client.getUrl(Uri.parse('$apiBase/health'))).close();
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
    final result = await repo.predict(const PredictionInput(
      gender: 'Male',
      age: 45,
      occupation: 'Engineer',
      sleepDuration: 5,
      physicalActivityLevel: 30,
      stressLevel: 9,
      bmiCategory: 'Overweight',
      heartRate: 88,
      dailySteps: 3000,
      systolicBp: 130,
      diastolicBp: 85,
    ));

    expect(result.label, isNotEmpty);
    expect(result.confidence, inInclusiveRange(0.0, 1.0));
    expect(result.recommendations, isNotEmpty);

    final good = await repo.predict(const PredictionInput(
      gender: 'Female',
      age: 32,
      occupation: 'Teacher',
      sleepDuration: 8.5,
      physicalActivityLevel: 60,
      stressLevel: 2,
      bmiCategory: 'Normal',
      heartRate: 60,
      dailySteps: 9000,
      systolicBp: 118,
      diastolicBp: 76,
    ));
    expect(good.label, isNotEmpty);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('input ekstrem yang masih valid diproses backend', () async {
    if (!up) {
      markTestSkipped('backend tidak aktif di $apiBase');
      return;
    }

    final repo = RemotePredictionRepository();
    final result = await repo.predict(const PredictionInput(
      gender: 'Male',
      age: 45,
      occupation: 'Engineer',
      sleepDuration: 0,
      physicalActivityLevel: 30,
      stressLevel: 1,
      bmiCategory: 'Underweight',
      heartRate: 30,
      dailySteps: 3000,
      systolicBp: 120,
      diastolicBp: 80,
    ));
    expect(result.label, isNotEmpty);
    expect(result.confidence, inInclusiveRange(0.0, 1.0));
  }, timeout: const Timeout(Duration(seconds: 60)));
}
