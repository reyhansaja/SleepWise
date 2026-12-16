import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/history/domain/entities/sleep_record.dart';
import 'package:frontend/features/history/presentation/pages/history_page.dart';

void main() {
  testWidgets('Lihat Detail membuka popup informasi riwayat', (tester) async {
    final record = SleepRecord(
      id: 1,
      date: '2 Des 2026 • 21:00',
      quality: 'Good',
      modelName: 'Random Forest',
      userNama: 'Budi Santoso',
      duration: 7.5,
      score: 92,
      stressLevel: 3,
      heartRate: 64,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyProvider.overrideWith((ref) async => [record]),
        ],
        child: const MaterialApp(home: HistoryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unduh CSV'), findsOneWidget);
    expect(find.text('Ekspor'), findsNothing);
    expect(find.text('Random Forest'), findsNothing);

    final detailButton = find.text('Lihat Detail ›');
    await tester.ensureVisible(detailButton);
    await tester.pumpAndSettle();
    await tester.tap(detailButton);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialog, matching: find.text('Detail Riwayat Tidur')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.textContaining('keyakinan')),
      findsNothing,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('7.5 jam')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('3/10')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('64 bpm')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Random Forest')),
      findsNothing,
    );

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Riwayat Tidur'), findsNothing);
  });
}
