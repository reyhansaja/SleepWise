class NotificationSettings {
  final bool digitalSunsetEnabled;
  final bool bedtimeStreakEnabled;
  final bool circadianMilestoneEnabled;
  final bool pushNotificationEnabled;

  const NotificationSettings({
    this.digitalSunsetEnabled = true,
    this.bedtimeStreakEnabled = true,
    this.circadianMilestoneEnabled = true,
    this.pushNotificationEnabled = true,
  });

  NotificationSettings copyWith({
    bool? digitalSunsetEnabled,
    bool? bedtimeStreakEnabled,
    bool? circadianMilestoneEnabled,
    bool? pushNotificationEnabled,
  }) {
    return NotificationSettings(
      digitalSunsetEnabled: digitalSunsetEnabled ?? this.digitalSunsetEnabled,
      bedtimeStreakEnabled: bedtimeStreakEnabled ?? this.bedtimeStreakEnabled,
      circadianMilestoneEnabled:
          circadianMilestoneEnabled ?? this.circadianMilestoneEnabled,
      pushNotificationEnabled:
          pushNotificationEnabled ?? this.pushNotificationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'digital_sunset_enabled': digitalSunsetEnabled,
        'bedtime_streak_enabled': bedtimeStreakEnabled,
        'circadian_milestone_enabled': circadianMilestoneEnabled,
        'push_notification_enabled': pushNotificationEnabled,
      };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      digitalSunsetEnabled: json['digital_sunset_enabled'] as bool? ?? true,
      bedtimeStreakEnabled: json['bedtime_streak_enabled'] as bool? ?? true,
      circadianMilestoneEnabled:
          json['circadian_milestone_enabled'] as bool? ?? true,
      pushNotificationEnabled:
          json['push_notification_enabled'] as bool? ?? true,
    );
  }
}
