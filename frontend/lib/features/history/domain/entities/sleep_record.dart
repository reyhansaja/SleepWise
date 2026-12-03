class SleepRecord {
  final int id;
  final String date;
  final String quality; // Good / Average / Poor (raw dari backend)
  final String modelName;
  final String userNama;
  final double duration;
  final int score; // confidence 0-100
  final int stressLevel;
  final int heartRate;
  final DateTime? createdAt;

  const SleepRecord({
    required this.id,
    required this.date,
    required this.quality,
    required this.modelName,
    required this.userNama,
    required this.duration,
    required this.score,
    required this.stressLevel,
    required this.heartRate,
    this.createdAt,
  });

  factory SleepRecord.fromJson(Map<String, dynamic> json) {
    final rawDate = json['created_at']?.toString() ?? '';
    final confidence = _num(json['confidence']) ?? 0;
    final qualityRaw = json['predicted_quality']?.toString().trim();
    final modelRaw = json['model_name']?.toString().trim();
    final userRaw = json['user_nama']?.toString().trim();
    return SleepRecord(
      id: _num(json['id'])?.toInt() ?? 0,
      date: _formatDate(rawDate),
      quality: (qualityRaw != null && qualityRaw.isNotEmpty) ? qualityRaw : 'Average',
      modelName: (modelRaw != null && modelRaw.isNotEmpty) ? modelRaw : '-',
      userNama: (userRaw != null && userRaw.isNotEmpty) ? userRaw : 'Anonim',
      duration: _num(json['sleep_duration'])?.toDouble() ?? 0,
      score: (confidence * 100).round().clamp(0, 100),
      stressLevel: _num(json['stress_level'])?.toInt() ?? 0,
      heartRate: _num(json['heart_rate'])?.toInt() ?? 0,
      createdAt: _parseDate(rawDate),
    );
  }
}

// MySQL DECIMAL bisa dikirim sebagai string ("7.50") atau num.
num? _num(Object? value) =>
    value is num ? value : num.tryParse(value?.toString() ?? '');

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

DateTime? _parseDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  return DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
}

String _formatDate(String raw) {
  final dt = _parseDate(raw);
  if (dt == null) return raw;
  final jam = dt.hour.toString().padLeft(2, '0');
  final menit = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} ${_bulan[dt.month - 1]} ${dt.year} • $jam:$menit';
}
