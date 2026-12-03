class NotificationSettings {
  final bool digitalSunsetEnabled;
  final int digitalSunsetHour;
  final int digitalSunsetMinute;

  final bool bedtimeStreakEnabled;
  final int bedtimeStreakHour;
  final int bedtimeStreakMinute;

  final bool circadianMilestoneEnabled;
  final int circadianMilestoneWeekday; // 1 = Senin .. 7 = Minggu
  final int circadianMilestoneHour;
  final int circadianMilestoneMinute;

  final bool pushNotificationEnabled;

  const NotificationSettings({
    this.digitalSunsetEnabled = true,
    this.digitalSunsetHour = 22,
    this.digitalSunsetMinute = 45,
    this.bedtimeStreakEnabled = true,
    this.bedtimeStreakHour = 22,
    this.bedtimeStreakMinute = 30,
    this.circadianMilestoneEnabled = true,
    this.circadianMilestoneWeekday = DateTime.sunday,
    this.circadianMilestoneHour = 8,
    this.circadianMilestoneMinute = 0,
    this.pushNotificationEnabled = true,
  });

  String get digitalSunsetTimeFormatted =>
      _formatTime(digitalSunsetHour, digitalSunsetMinute);

  String get bedtimeStreakTimeFormatted =>
      _formatTime(bedtimeStreakHour, bedtimeStreakMinute);

  String get circadianMilestoneTimeFormatted =>
      _formatTime(circadianMilestoneHour, circadianMilestoneMinute);

  String get circadianMilestoneWeekdayLabel {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    final idx = (circadianMilestoneWeekday - 1).clamp(0, 6);
    return days[idx];
  }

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
    bool? circadianMilestoneEnabled,
    int? circadianMilestoneWeekday,
    int? circadianMilestoneHour,
    int? circadianMilestoneMinute,
    bool? pushNotificationEnabled,
  }) {
    return NotificationSettings(
      digitalSunsetEnabled: digitalSunsetEnabled ?? this.digitalSunsetEnabled,
      digitalSunsetHour: digitalSunsetHour ?? this.digitalSunsetHour,
      digitalSunsetMinute: digitalSunsetMinute ?? this.digitalSunsetMinute,
      bedtimeStreakEnabled: bedtimeStreakEnabled ?? this.bedtimeStreakEnabled,
      bedtimeStreakHour: bedtimeStreakHour ?? this.bedtimeStreakHour,
      bedtimeStreakMinute: bedtimeStreakMinute ?? this.bedtimeStreakMinute,
      circadianMilestoneEnabled:
          circadianMilestoneEnabled ?? this.circadianMilestoneEnabled,
      circadianMilestoneWeekday:
          circadianMilestoneWeekday ?? this.circadianMilestoneWeekday,
      circadianMilestoneHour:
          circadianMilestoneHour ?? this.circadianMilestoneHour,
      circadianMilestoneMinute:
          circadianMilestoneMinute ?? this.circadianMilestoneMinute,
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
        'circadian_milestone_enabled': circadianMilestoneEnabled,
        'circadian_milestone_weekday': circadianMilestoneWeekday,
        'circadian_milestone_hour': circadianMilestoneHour,
        'circadian_milestone_minute': circadianMilestoneMinute,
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
      circadianMilestoneEnabled:
          json['circadian_milestone_enabled'] as bool? ?? true,
      circadianMilestoneWeekday:
          (json['circadian_milestone_weekday'] as num?)?.toInt() ??
              DateTime.sunday,
      circadianMilestoneHour:
          (json['circadian_milestone_hour'] as num?)?.toInt() ?? 8,
      circadianMilestoneMinute:
          (json['circadian_milestone_minute'] as num?)?.toInt() ?? 0,
      pushNotificationEnabled:
          json['push_notification_enabled'] as bool? ?? true,
    );
  }
}
