import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/prediction/data/repositories/remote_prediction_repository.dart';
import 'package:frontend/features/prediction/domain/entities/prediction_input.dart';
import 'package:frontend/features/prediction/domain/entities/prediction_result.dart';
import 'package:frontend/features/prediction/domain/repositories/prediction_repository.dart';
import 'package:frontend/features/prediction/presentation/pages/prediction_page.dart';

class _FakeRepository implements PredictionRepository {
  _FakeRepository({this.error});
  final String? error;
  PredictionInput? received;

  @override
  Future<PredictionResult> predict(
    PredictionInput input, {
    String? token,
  }) async {
    received = input;
    if (error != null) throw PredictionException(error!);
    return const PredictionResult(
      label: 'Good',
      confidence: 0.91,
      probabilities: {'Average': 0.05, 'Good': 0.91, 'Poor': 0.04},
      recommendations: ['Pertahankan jadwal tidur.'],
      modelName: 'Random Forest',
      outOfRange: [
        'heart_rate = 62 di luar rentang data latih 65–86; prediksi kurang dapat dipercaya.',
      ],
    );
  }
}

Future<void> _pumpPage(WidgetTester tester, PredictionRepository repo) async {
  tester.view.physicalSize = const Size(1000, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [predictionRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: PredictionPage()),
    ),
  );
  await tester.pump();
}

Future<void> _tapPredict(WidgetTester tester) async {
  final cta = find.text('Prediksi Kualitas Tidur Sekarang');
  await tester.dragUntilVisible(
    cta,
    find.byType(CustomScrollView),
    const Offset(0, -300),
  );
  await tester.pump();
  await tester.tap(cta);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _enterBmiMeasurements(
  WidgetTester tester, {
  String heightCm = '170',
  String weightKg = '65',
}) async {
  await tester.enterText(
    find.byKey(const ValueKey('bmi-height-input')),
    heightCm,
  );
  await tester.enterText(
    find.byKey(const ValueKey('bmi-weight-input')),
    weightKg,
  );
}

void main() {
  testWidgets('prediction page omits removed descriptions and preview', (
    tester,
  ) async {
    await _pumpPage(tester, _FakeRepository());

    expect(find.text('SleepWise'), findsOneWidget);
    expect(find.text('Prediksi Kualitas Tidur'), findsOneWidget);
    expect(find.text('Prediksi Kualitas'), findsNothing);
    expect(find.textContaining('Masukkan metrik harian'), findsNothing);
    expect(find.text('BIO-FEEDBACK PREVIEW'), findsNothing);
    expect(find.text('Data Siap Dikomputasi'), findsNothing);
    expect(find.textContaining('Dihitung otomatis di server'), findsNothing);
    expect(find.text('Aktivitas Fisik'), findsNothing);
    expect(find.text('Langkah harian'), findsOneWidget);
  });

  testWidgets('hasil prediksi tampil sebagai dialog fokus dan bisa ditutup', (
    tester,
  ) async {
    final repo = _FakeRepository();
    await _pumpPage(tester, repo);
    await _enterBmiMeasurements(tester);
    await tester.pump();
    expect(find.text('BMI 22.5 • Normal'), findsOneWidget);
    await _tapPredict(tester);

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Hasil Prediksi Tidur'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('91%'), findsNothing);
    expect(find.text('keyakinan'), findsNothing);
    expect(find.text('Pertahankan jadwal tidur.'), findsOneWidget);
    expect(find.text('Rekomendasi untukmu'), findsOneWidget);
    expect(find.text('Catatan input'), findsNothing);
    expect(find.textContaining('heart_rate = 62'), findsNothing);
    expect(repo.received?.bmiCategory, 'Normal');
    expect(repo.received?.age, DateTime.now().year - 2002);
    expect(repo.received?.gender, 'Female');

    await tester.tap(find.text('Kembali ke input'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Good'), findsNothing);
  });

  testWidgets('prediksi memerlukan tinggi dan berat badan', (tester) async {
    final repo = _FakeRepository();
    await _pumpPage(tester, repo);
    await _tapPredict(tester);

    expect(
      find.text('Masukkan tinggi badan dan berat badan untuk menghitung BMI.'),
      findsOneWidget,
    );
    expect(repo.received, isNull);
  });

  testWidgets('error backend tampil sebagai kotak merah di halaman', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      _FakeRepository(
        error: 'Tidak bisa menghubungi server (http://127.0.0.1:5000/api).',
      ),
    );
    await _enterBmiMeasurements(tester);
    await _tapPredict(tester);

    expect(
      find.textContaining('Tidak bisa menghubungi server'),
      findsOneWidget,
    );
  });
}
