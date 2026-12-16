class NotificationSettings {
  final bool digitalSunsetEnabled;
  final int digitalSunsetLeadMinutes;

  final bool bedtimeStreakEnabled;
  final int bedtimeStreakHour;
  final int bedtimeStreakMinute;

  final bool pushNotificationEnabled;

  static const int defaultIdealBedtimeHour = 23;
  static const int defaultIdealBedtimeMinute = 0;
  static const allowedDigitalSunsetLeadMinutes = [15, 30, 60];

  const NotificationSettings({
    this.digitalSunsetEnabled = true,
    this.digitalSunsetLeadMinutes = 30,
    this.idealBedtimeHour = defaultIdealBedtimeHour,
    this.idealBedtimeMinute = defaultIdealBedtimeMinute,
    this.bedtimeStreakEnabled = true,
    this.bedtimeStreakHour = 22,
    this.bedtimeStreakMinute = 30,
    this.pushNotificationEnabled = true,
  });

  final int idealBedtimeHour;
  final int idealBedtimeMinute;

  String get idealBedtimeFormatted =>
      _formatTime(idealBedtimeHour, idealBedtimeMinute);

  int get digitalSunsetMinuteOfDay =>
      (idealBedtimeHour * 60 + idealBedtimeMinute - digitalSunsetLeadMinutes) %
      (24 * 60);

  int get digitalSunsetHour => digitalSunsetMinuteOfDay ~/ 60;

  int get digitalSunsetMinute => digitalSunsetMinuteOfDay % 60;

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
    int? digitalSunsetLeadMinutes,
    int? idealBedtimeHour,
    int? idealBedtimeMinute,
    bool? bedtimeStreakEnabled,
    int? bedtimeStreakHour,
    int? bedtimeStreakMinute,
    bool? pushNotificationEnabled,
  }) {
    return NotificationSettings(
      digitalSunsetEnabled: digitalSunsetEnabled ?? this.digitalSunsetEnabled,
      digitalSunsetLeadMinutes:
          digitalSunsetLeadMinutes ?? this.digitalSunsetLeadMinutes,
      idealBedtimeHour: idealBedtimeHour ?? this.idealBedtimeHour,
      idealBedtimeMinute: idealBedtimeMinute ?? this.idealBedtimeMinute,
      bedtimeStreakEnabled: bedtimeStreakEnabled ?? this.bedtimeStreakEnabled,
      bedtimeStreakHour: bedtimeStreakHour ?? this.bedtimeStreakHour,
      bedtimeStreakMinute: bedtimeStreakMinute ?? this.bedtimeStreakMinute,
      pushNotificationEnabled:
          pushNotificationEnabled ?? this.pushNotificationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'digital_sunset_enabled': digitalSunsetEnabled,
    'digital_sunset_lead_minutes': digitalSunsetLeadMinutes,
    'ideal_bedtime_hour': idealBedtimeHour,
    'ideal_bedtime_minute': idealBedtimeMinute,
    'bedtime_streak_enabled': bedtimeStreakEnabled,
    'bedtime_streak_hour': bedtimeStreakHour,
    'bedtime_streak_minute': bedtimeStreakMinute,
    'push_notification_enabled': pushNotificationEnabled,
  };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    final bedtimeHour = (json['ideal_bedtime_hour'] as num?)?.toInt();
    final bedtimeMinute = (json['ideal_bedtime_minute'] as num?)?.toInt();
    final validBedtime =
        bedtimeHour != null &&
        bedtimeHour >= 0 &&
        bedtimeHour < 24 &&
        bedtimeMinute != null &&
        bedtimeMinute >= 0 &&
        bedtimeMinute < 60;
    final targetHour = validBedtime ? bedtimeHour : defaultIdealBedtimeHour;
    final targetMinute = validBedtime
        ? bedtimeMinute
        : defaultIdealBedtimeMinute;
    final storedLead = (json['digital_sunset_lead_minutes'] as num?)?.toInt();
    final legacyHour = (json['digital_sunset_hour'] as num?)?.toInt();
    final legacyMinute = (json['digital_sunset_minute'] as num?)?.toInt();
    final legacyLead = legacyHour == null || legacyMinute == null
        ? null
        : (defaultIdealBedtimeHour * 60 +
                  defaultIdealBedtimeMinute -
                  legacyHour * 60 -
                  legacyMinute) %
              (24 * 60);
    final lead = allowedDigitalSunsetLeadMinutes.contains(storedLead)
        ? storedLead ?? 30
        : allowedDigitalSunsetLeadMinutes.contains(legacyLead)
        ? legacyLead ?? 30
        : 30;
    return NotificationSettings(
      digitalSunsetEnabled: json['digital_sunset_enabled'] as bool? ?? true,
      digitalSunsetLeadMinutes: lead,
      idealBedtimeHour: targetHour,
      idealBedtimeMinute: targetMinute,
      bedtimeStreakEnabled: json['bedtime_streak_enabled'] as bool? ?? true,
      bedtimeStreakHour: (json['bedtime_streak_hour'] as num?)?.toInt() ?? 22,
      bedtimeStreakMinute:
          (json['bedtime_streak_minute'] as num?)?.toInt() ?? 30,
      pushNotificationEnabled:
          json['push_notification_enabled'] as bool? ?? true,
    );
  }
}
