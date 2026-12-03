import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/history/data/repositories/api_history_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('mem-parsing respons riwayat MySQL (DECIMAL string & timestamp)', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], 'Bearer tok-123');
      return http.Response(
        jsonEncode({
          'count': 1,
          'data': [
            {
              'id': 113,
              'created_at': '2026-11-26 15:58:22',
              'predicted_quality': 'Good',
              'model_name': 'Random Forest',
              'user_nama': null,
              'sleep_duration': '7.50',
              'confidence': '1.0000',
              'stress_level': 4,
              'heart_rate': 68,
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final records = await ApiHistoryRepository(client: client).getRecords(token: 'tok-123');
    expect(records, hasLength(1));
    expect(records.first.id, 113);
    expect(records.first.quality, 'Good');
    expect(records.first.duration, 7.5);
    expect(records.first.score, 100);
    expect(records.first.userNama, 'Anonim');
    expect(records.first.createdAt, DateTime(2026, 11, 26, 15, 58, 22));
  });

  test('respons non-JSON menjadi HistoryException yang jelas', () async {
    final client = MockClient((_) async => http.Response('error code: 1033', 530));
    expect(
      () => ApiHistoryRepository(client: client).getRecords(),
      throwsA(isA<HistoryException>()),
    );
  });
}
