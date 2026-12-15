class NotificationSettings {
  final bool digitalSunsetEnabled;
  final int digitalSunsetHour;
  final int digitalSunsetMinute;

  final bool bedtimeStreakEnabled;
  final int bedtimeStreakHour;
  final int bedtimeStreakMinute;

  final bool pushNotificationEnabled;

  const NotificationSettings({
    this.digitalSunsetEnabled = true,
    this.digitalSunsetHour = 22,
    this.digitalSunsetMinute = 45,
    this.bedtimeStreakEnabled = true,
    this.bedtimeStreakHour = 22,
    this.bedtimeStreakMinute = 30,
    this.pushNotificationEnabled = true,
  });

  String get digitalSunsetTimeFormatted =>
      _formatTime(digitalSunsetHour, digitalSunsetMinute);

  String get bedtimeStreakTimeFormatted =>
      _formatTime(bedtimeStreakHour, bedtimeStreakMinute);

  static String _formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  NotificationSettings copyWith({
    bool? digitalSunsetEnabled,
    int? digitalSunsetHour,
    int? digitalSunsetMinute,
    bool? bedtimeStreakEnabled,
    int? bedtimeStreakHour,
    int? bedtimeStreakMinute,
    bool? pushNotificationEnabled,
  }) {
    return NotificationSettings(
      digitalSunsetEnabled: digitalSunsetEnabled ?? this.digitalSunsetEnabled,
      digitalSunsetHour: digitalSunsetHour ?? this.digitalSunsetHour,
      digitalSunsetMinute: digitalSunsetMinute ?? this.digitalSunsetMinute,
      bedtimeStreakEnabled: bedtimeStreakEnabled ?? this.bedtimeStreakEnabled,
      bedtimeStreakHour: bedtimeStreakHour ?? this.bedtimeStreakHour,
      bedtimeStreakMinute: bedtimeStreakMinute ?? this.bedtimeStreakMinute,
      pushNotificationEnabled:
          pushNotificationEnabled ?? this.pushNotificationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'digital_sunset_enabled': digitalSunsetEnabled,
        'digital_sunset_hour': digitalSunsetHour,
        'digital_sunset_minute': digitalSunsetMinute,
        'bedtime_streak_enabled': bedtimeStreakEnabled,
        'bedtime_streak_hour': bedtimeStreakHour,
        'bedtime_streak_minute': bedtimeStreakMinute,
        'push_notification_enabled': pushNotificationEnabled,
      };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      digitalSunsetEnabled: json['digital_sunset_enabled'] as bool? ?? true,
      digitalSunsetHour: (json['digital_sunset_hour'] as num?)?.toInt() ?? 22,
      digitalSunsetMinute:
          (json['digital_sunset_minute'] as num?)?.toInt() ?? 45,
      bedtimeStreakEnabled: json['bedtime_streak_enabled'] as bool? ?? true,
      bedtimeStreakHour: (json['bedtime_streak_hour'] as num?)?.toInt() ?? 22,
      bedtimeStreakMinute:
          (json['bedtime_streak_minute'] as num?)?.toInt() ?? 30,
      pushNotificationEnabled:
          json['push_notification_enabled'] as bool? ?? true,
    );
  }
}
