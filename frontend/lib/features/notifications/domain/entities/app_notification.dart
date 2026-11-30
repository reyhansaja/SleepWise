enum NotificationType {
  digitalSunset,
  bedtimeStreak,
  circadianMilestone,
  general,
}

class AppNotification {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final String categoryLabel;
  final String? triggerReason;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.categoryLabel,
    this.triggerReason,
    required this.createdAt,
    this.isRead = false,
  });

  AppNotification copyWith({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    String? categoryLabel,
    String? triggerReason,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      triggerReason: triggerReason ?? this.triggerReason,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'type': type.name,
        'category_label': categoryLabel,
        'trigger_reason': triggerReason,
        'created_at': createdAt.toIso8601String(),
        'is_read': isRead,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    NotificationType parseType(String? val) {
      switch (val) {
        case 'digitalSunset':
          return NotificationType.digitalSunset;
        case 'bedtimeStreak':
          return NotificationType.bedtimeStreak;
        case 'circadianMilestone':
          return NotificationType.circadianMilestone;
        default:
          return NotificationType.general;
      }
    }

    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      type: parseType(json['type'] as String?),
      categoryLabel: json['category_label'] as String? ?? 'Notifikasi',
      triggerReason: json['trigger_reason'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Baru saja';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit lalu';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    } else {
      return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    }
  }
}
