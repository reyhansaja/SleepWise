import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../auth/data/auth_service.dart';
import '../../domain/entities/sleep_record.dart';
import '../../domain/repositories/history_repository.dart';

class ApiHistoryRepository implements HistoryRepository {
  ApiHistoryRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<List<SleepRecord>> getRecords({String? token}) async {
    final http.Response res;
    try {
      res = await _client
          .get(
            Uri.parse('$apiBase/predictions?limit=50'),
            headers: {if (token != null) 'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw HistoryException('Tidak bisa menghubungi server ($apiBase).\n$e');
    }

    final dynamic decoded;
    try {
      decoded = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body);
    } catch (_) {
      throw HistoryException(
        'Respons riwayat tidak valid (HTTP ${res.statusCode}).',
      );
    }

    final data = decoded is Map ? decoded : <String, dynamic>{};

    if (res.statusCode != 200) {
      throw HistoryException(
        data['error']?.toString() ?? 'Gagal memuat riwayat (${res.statusCode}).',
      );
    }

    final rawList = decoded is List ? decoded : (data['data'] as List? ?? const []);
    return [
      for (final row in rawList)
        if (row is Map) SleepRecord.fromJson(Map<String, dynamic>.from(row)),
    ];
  }
}

final historyRepositoryProvider =
    Provider<HistoryRepository>((ref) => ApiHistoryRepository());

class HistoryException implements Exception {
  HistoryException(this.message);
  final String message;

  @override
  String toString() => message;
}
