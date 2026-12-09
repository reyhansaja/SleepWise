import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import 'package:frontend/features/history/data/repositories/api_history_repository.dart';
import 'package:frontend/features/history/domain/entities/sleep_record.dart';
import 'package:frontend/features/history/domain/repositories/history_repository.dart';
import 'package:frontend/features/home/presentation/pages/dashboard_view.dart';
import 'package:frontend/features/profile/presentation/pages/profile_page.dart';

class _FakeHistoryRepository implements HistoryRepository {
  _FakeHistoryRepository(this.records);
  final List<SleepRecord> records;

  @override
  Future<List<SleepRecord>> getRecords({String? token}) async => records;
}

const _sampleUser = AuthUser(
  id: 7,
  namaLengkap: 'Budi Santoso',
  email: 'budi@sleepwise.id',
  role: 'user',
  token: 'tok-7',
);

final _sampleRecords = [
  SleepRecord(
    id: 1,
    date: '2 Des 2026 • 21:00',
    quality: 'Poor',
    modelName: 'Random Forest',
    userNama: 'Budi Santoso',
    duration: 5.2,
    score: 84,
    stressLevel: 8,
    heartRate: 88,
    createdAt: DateTime(2026, 12, 2, 21, 0),
  ),
  SleepRecord(
    id: 2,
    date: '1 Des 2026 • 21:00',
    quality: 'Good',
    modelName: 'Random Forest',
    userNama: 'Budi Santoso',
    duration: 7.8,
    score: 92,
    stressLevel: 3,
    heartRate: 64,
    createdAt: DateTime(2026, 12, 1, 21, 0),
  ),
];

void main() {
  testWidgets('ProfilePage menampilkan nama, email, dan statistik dari database', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyRepositoryProvider.overrideWithValue(_FakeHistoryRepository(_sampleRecords)),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            Future.microtask(() => ref.read(authSessionProvider.notifier).set(_sampleUser));
            return const MaterialApp(home: ProfilePage());
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.textContaining('budi@sleepwise.id'), findsOneWidget);
    expect(find.text('88'), findsWidgets); // avgConfidence = (84+92)/2 = 88
    expect(find.text('6.5'), findsOneWidget); // avgDuration = (5.2+7.8)/2 = 6.5
    expect(find.text('2'), findsOneWidget); // total = 2
  });

  testWidgets('DashboardView menampilkan data tidur terbaru dan statistik dari database', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyRepositoryProvider.overrideWithValue(_FakeHistoryRepository(_sampleRecords)),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            Future.microtask(() => ref.read(authSessionProvider.notifier).set(_sampleUser));
            return const MaterialApp(home: DashboardView(showBottomNav: false));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Budi!'), findsOneWidget);
    expect(
      find.text('Kualitas tidurmu terakhir perlu perhatian lebih.'),
      findsOneWidget,
    );
    expect(find.text('6.5'), findsOneWidget);
    expect(find.textContaining('50% Baik'), findsOneWidget);
    expect(find.text('Durasi Evaluasi Tidur'), findsNothing);
    expect(find.text('MOMEN RELAKSASI'), findsNothing);
    expect(find.text('Isi 7 parameter untuk estimasi instan ML'), findsNothing);

    // Tips Hari Ini otomatis menyesuaikan kondisi prediksi terakhir tanpa tombol shuffle.
    expect(find.textContaining('5.2 jam'), findsOneWidget);
    expect(find.textContaining('8/10'), findsOneWidget);
    expect(find.textContaining('Tips lain'), findsNothing);
  });
}
