import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_provider.dart';

class NotificationPage extends ConsumerStatefulWidget {
  const NotificationPage({super.key});

  @override
  ConsumerState<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends ConsumerState<NotificationPage> {
  int _selectedFilterIndex = 0; // 0: Semua, 1: Belum Dibaca, 2: Sirkadian & Gamifikasi
  bool _isPickingTime = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;
    final allNotifications = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final filteredList = allNotifications.where((item) {
      if (_selectedFilterIndex == 1) {
        return !item.isRead;
      } else if (_selectedFilterIndex == 2) {
        return item.type == NotificationType.digitalSunset ||
            item.type == NotificationType.bedtimeStreak ||
            item.type == NotificationType.circadianMilestone;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'Notifikasi',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount baru',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Uji & Jadwalkan Notifikasi',
            icon: const Icon(Icons.schedule_send_rounded),
            onPressed: () => _showSimulationDialog(context),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opsi Notifikasi',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) {
              if (val == 'read_all') {
                ref.read(notificationsProvider.notifier).markAllAsRead();
              } else if (val == 'clear_all') {
                ref.read(notificationsProvider.notifier).clearAll();
              } else if (val == 'settings') {
                _showSettingsSheet(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'read_all',
                child: Row(
                  children: [
                    Icon(Icons.done_all_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Tandai semua dibaca'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Pengaturan Notifikasi'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_rounded, size: 18, color: AppTheme.error),
                    SizedBox(width: 10),
                    Text('Hapus semua', style: TextStyle(color: AppTheme.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _buildScheduleSummaryStrip(context),
          _buildFilterBar(context),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: filteredList.isEmpty
                ? _buildEmptyState(context)
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredList.length,
                    separatorBuilder: (context, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filteredList[index];
                      return _buildNotificationCard(context, item, isDarkMode);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleSummaryStrip(BuildContext context) {
    final settings = ref.watch(notificationSettingsProvider);
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;

    Widget chip({
      required IconData icon,
      required Color color,
      required String label,
      required String scheduleText,
      required bool enabled,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: enabled
                ? color.withValues(alpha: 0.12)
                : colors.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled
                  ? color.withValues(alpha: 0.4)
                  : colors.outline.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: enabled ? color : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    enabled ? scheduleText : 'Nonaktif',
                    style: TextStyle(
                      color: enabled ? color : colors.onSurfaceVariant,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.edit_outlined,
                size: 12,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      color: isDark ? const Color(0xFF121826) : const Color(0xFFF8FAFC),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.alarm_on_rounded,
                size: 14,
                color: settings.pushNotificationEnabled
                    ? AppTheme.secondary
                    : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  settings.pushNotificationEnabled
                      ? 'Jadwal Otomatis Aktif (Ketuk untuk ubah jam)'
                      : 'Notifikasi Sistem Nonaktif',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                chip(
                  icon: Icons.smartphone_rounded,
                  color: AppTheme.accentOrange,
                  label: 'Digital Sunset',
                  scheduleText: 'Harian ${settings.digitalSunsetTimeFormatted}',
                  enabled: settings.digitalSunsetEnabled,
                  onTap: () => _pickDigitalSunsetTime(context, settings),
                ),
                const SizedBox(width: 8),
                chip(
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFFF5252),
                  label: 'Streak Tidur',
                  scheduleText: 'Harian ${settings.bedtimeStreakTimeFormatted}',
                  enabled: settings.bedtimeStreakEnabled,
                  onTap: () => _pickBedtimeStreakTime(context, settings),
                ),
                const SizedBox(width: 8),
                chip(
                  icon: Icons.emoji_events_rounded,
                  color: AppTheme.secondary,
                  label: 'Sirkadian',
                  scheduleText:
                      '${settings.circadianMilestoneWeekdayLabel} ${settings.circadianMilestoneTimeFormatted}',
                  enabled: settings.circadianMilestoneEnabled,
                  onTap: () => _pickMilestoneTime(context, settings),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<TimeOfDay?> _showSafeTimePicker({
    required BuildContext context,
    required TimeOfDay initialTime,
    required String helpText,
  }) async {
    if (_isPickingTime) return null;
    _isPickingTime = true;
    try {
      return await showTimePicker(
        context: context,
        initialTime: initialTime,
        helpText: helpText,
        // Hindari mode input teks otomatis saat double-tap angka agar
        // TimePickerDialog tidak mengalami constraint 216 <= h <= 204 saat keyboard muncul.
        initialEntryMode: TimePickerEntryMode.dialOnly,
        builder: (pickerContext, child) {
          return MediaQuery.removeViewInsets(
            removeBottom: true,
            context: pickerContext,
            child: child!,
          );
        },
      );
    } finally {
      _isPickingTime = false;
    }
  }

  Future<void> _pickDigitalSunsetTime(
    BuildContext context,
    NotificationSettings settings,
  ) async {
    final picked = await _showSafeTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.digitalSunsetHour,
        minute: settings.digitalSunsetMinute,
      ),
      helpText: 'Atur Jam Pengingat Digital Sunset',
    );
    if (picked == null || !context.mounted) return;
    await ref
        .read(notificationSettingsProvider.notifier)
        .updateDigitalSunsetTime(picked.hour, picked.minute);
    if (!context.mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Digital Sunset dijadwalkan setiap hari pukul $hh:$mm'),
      ),
    );
  }

  Future<void> _pickBedtimeStreakTime(
    BuildContext context,
    NotificationSettings settings,
  ) async {
    final picked = await _showSafeTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.bedtimeStreakHour,
        minute: settings.bedtimeStreakMinute,
      ),
      helpText: 'Atur Jam Pengingat Streak Tidur',
    );
    if (picked == null || !context.mounted) return;
    await ref
        .read(notificationSettingsProvider.notifier)
        .updateBedtimeStreakTime(picked.hour, picked.minute);
    if (!context.mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pengingat Streak dijadwalkan setiap hari pukul $hh:$mm'),
      ),
    );
  }

  Future<void> _pickMilestoneTime(
    BuildContext context,
    NotificationSettings settings,
  ) async {
    final picked = await _showSafeTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.circadianMilestoneHour,
        minute: settings.circadianMilestoneMinute,
      ),
      helpText: 'Atur Jam Laporan Target Sirkadian',
    );
    if (picked == null || !context.mounted) return;
    await ref
        .read(notificationSettingsProvider.notifier)
        .updateCircadianMilestoneSchedule(
          weekday: settings.circadianMilestoneWeekday,
          hour: picked.hour,
          minute: picked.minute,
        );
    if (!context.mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Milestone Sirkadian dijadwalkan setiap ${settings.circadianMilestoneWeekdayLabel} pukul $hh:$mm',
        ),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    final filters = ['Semua', 'Belum Dibaca', 'Sirkadian & Gamifikasi'];
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: List.generate(filters.length, (idx) {
          final isSelected = _selectedFilterIndex == idx;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filters[idx]),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedFilterIndex = idx),
              selectedColor: AppTheme.primary.withValues(alpha: 0.18),
              labelStyle: TextStyle(
                color: isSelected ? AppTheme.primary : colors.onSurfaceVariant,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 12,
              ),
              side: BorderSide(
                color: isSelected ? AppTheme.primary : colors.outline.withValues(alpha: 0.3),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    AppNotification item,
    bool isDarkMode,
  ) {
    final colors = Theme.of(context).colorScheme;

    // Styling khusus berdasarkan jenis notifikasi yang diminta
    final Color badgeColor;
    final IconData iconData;
    switch (item.type) {
      case NotificationType.digitalSunset:
        badgeColor = AppTheme.accentOrange;
        iconData = Icons.smartphone_rounded;
        break;
      case NotificationType.bedtimeStreak:
        badgeColor = const Color(0xFFFF5252);
        iconData = Icons.local_fire_department_rounded;
        break;
      case NotificationType.circadianMilestone:
        badgeColor = AppTheme.secondary;
        iconData = Icons.emoji_events_rounded;
        break;
      case NotificationType.general:
        badgeColor = AppTheme.primary;
        iconData = Icons.notifications_rounded;
        break;
    }

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) {
        ref.read(notificationsProvider.notifier).deleteNotification(item.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notifikasi dihapus'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: InkWell(
        onTap: () {
          if (!item.isRead) {
            ref.read(notificationsProvider.notifier).markAsRead(item.id);
          }
          _showDetailModal(context, item, badgeColor, iconData);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDarkMode
                ? (item.isRead ? const Color(0xFF161B22) : const Color(0xFF1E2633))
                : (item.isRead ? Colors.white : const Color(0xFFF0F4FF)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.isRead
                  ? colors.outline.withValues(alpha: 0.15)
                  : AppTheme.primary.withValues(alpha: 0.4),
              width: item.isRead ? 1 : 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: badgeColor, size: 22),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.categoryLabel,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: badgeColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.timeAgo,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                        if (!item.isRead) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppTheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.message,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    if (item.triggerReason != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bolt_rounded, size: 12, color: colors.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Pemicu: ${item.triggerReason}',
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 10,
                                  fontStyle: FontStyle.italic,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetailModal(
    BuildContext context,
    AppNotification item,
    Color badgeColor,
    IconData iconData,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(iconData, color: badgeColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.categoryLabel,
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          item.title,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.message,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
              if (item.triggerReason != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 14, color: AppTheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Pemicu Sistem: ${item.triggerReason}',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSimulationDialog(BuildContext context) {
    Widget buildTestRow({
      required BuildContext dialogCtx,
      required NotificationType type,
      required IconData icon,
      required Color color,
      required String title,
      required String subtitle,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogCtx);
                    switch (type) {
                      case NotificationType.digitalSunset:
                        ref
                            .read(notificationsProvider.notifier)
                            .triggerDigitalSunset();
                        break;
                      case NotificationType.bedtimeStreak:
                        ref
                            .read(notificationsProvider.notifier)
                            .triggerStreak();
                        break;
                      case NotificationType.circadianMilestone:
                      case NotificationType.general:
                        ref
                            .read(notificationsProvider.notifier)
                            .triggerMilestone();
                        break;
                    }
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 30),
                  ),
                  child: const Text('Sekarang', style: TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 6),
                FilledButton.tonal(
                  onPressed: () async {
                    Navigator.pop(dialogCtx);
                    await ref
                        .read(notificationsProvider.notifier)
                        .scheduleTestNotification(
                          type,
                          delay: const Duration(seconds: 5),
                        );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Notifikasi "$title" dijadwalkan muncul dalam 5 detik!',
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 30),
                  ),
                  child: const Text('Jadwal 5 dtk', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.schedule_send_rounded, color: AppTheme.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Uji & Jadwalkan Notifikasi',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pilih "Sekarang" untuk uji langsung atau "Jadwal 5 dtk" untuk menguji notifikasi terjadwal nyata (muncul di status bar & aplikasi):',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                buildTestRow(
                  dialogCtx: dialogCtx,
                  type: NotificationType.digitalSunset,
                  icon: Icons.smartphone_rounded,
                  color: AppTheme.accentOrange,
                  title: 'Digital Sunset',
                  subtitle: 'Batas layar tersisa 15 mnt',
                ),
                const Divider(height: 1),
                buildTestRow(
                  dialogCtx: dialogCtx,
                  type: NotificationType.bedtimeStreak,
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFFF5252),
                  title: 'Streak Tidur',
                  subtitle: '5 hari berturut-turut',
                ),
                const Divider(height: 1),
                buildTestRow(
                  dialogCtx: dialogCtx,
                  type: NotificationType.circadianMilestone,
                  icon: Icons.emoji_events_rounded,
                  color: AppTheme.secondary,
                  title: 'Target Sirkadian',
                  subtitle: 'Kualitas "Baik" 7 hari',
                ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                final now = TimeOfDay.now();
                final nextMinute = TimeOfDay(
                  hour: (now.minute == 59 ? (now.hour + 1) % 24 : now.hour),
                  minute: (now.minute + 1) % 60,
                );
                final picked = await _showSafeTimePicker(
                  context: context,
                  initialTime: nextMinute,
                  helpText: 'Pilih Jam Muncul Uji Notifikasi',
                );
                if (picked == null || !context.mounted) return;
                final nowDt = DateTime.now();
                var targetDt = DateTime(
                  nowDt.year,
                  nowDt.month,
                  nowDt.day,
                  picked.hour,
                  picked.minute,
                );
                if (!targetDt.isAfter(nowDt)) {
                  targetDt = targetDt.add(const Duration(days: 1));
                }
                final delay = targetDt.difference(nowDt);
                await ref
                    .read(notificationsProvider.notifier)
                    .scheduleTestNotification(
                      NotificationType.digitalSunset,
                      delay: delay,
                    );
                if (!context.mounted) return;
                final hh = picked.hour.toString().padLeft(2, '0');
                final mm = picked.minute.toString().padLeft(2, '0');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Notifikasi uji dijadwalkan untuk pukul $hh:$mm.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.access_time_rounded, size: 16),
              label: const Text('Pilih Jam'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final settings = ref.watch(notificationSettingsProvider);
            final colors = Theme.of(context).colorScheme;
            const weekdayNames = [
              'Senin',
              'Selasa',
              'Rabu',
              'Kamis',
              'Jumat',
              'Sabtu',
              'Minggu',
            ];

            return Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.outline.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Pengaturan Jadwal Notifikasi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Jadwal ini berjalan otomatis setiap hari/minggu di aplikasi & sistem perangkat.',
                    style:
                        TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Batas Layar Pra-Tidur (Digital Sunset)',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Row(
                      children: [
                        Text(
                          'Setiap hari pukul ${settings.digitalSunsetTimeFormatted}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              _pickDigitalSunsetTime(context, settings),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 26),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Ubah Jam',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    value: settings.digitalSunsetEnabled,
                    activeThumbColor: AppTheme.accentOrange,
                    onChanged: (val) {
                      ref
                          .read(notificationSettingsProvider.notifier)
                          .toggleDigitalSunset(val);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Streak Tidur Tepat Waktu',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Row(
                      children: [
                        Text(
                          'Setiap hari pukul ${settings.bedtimeStreakTimeFormatted}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              _pickBedtimeStreakTime(context, settings),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 26),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Ubah Jam',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    value: settings.bedtimeStreakEnabled,
                    activeThumbColor: const Color(0xFFFF5252),
                    onChanged: (val) {
                      ref
                          .read(notificationSettingsProvider.notifier)
                          .toggleBedtimeStreak(val);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Pencapaian Target Sirkadian',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        DropdownButton<int>(
                          value: settings.circadianMilestoneWeekday,
                          isDense: true,
                          underline: const SizedBox.shrink(),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          items: List.generate(7, (idx) {
                            return DropdownMenuItem(
                              value: idx + 1,
                              child: Text('Tiap ${weekdayNames[idx]}'),
                            );
                          }),
                          onChanged: (day) {
                            if (day == null) return;
                            ref
                                .read(notificationSettingsProvider.notifier)
                                .updateCircadianMilestoneSchedule(
                                  weekday: day,
                                  hour: settings.circadianMilestoneHour,
                                  minute: settings.circadianMilestoneMinute,
                                );
                          },
                        ),
                        Text(
                          'pukul ${settings.circadianMilestoneTimeFormatted}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        TextButton(
                          onPressed: () =>
                              _pickMilestoneTime(context, settings),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 26),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Ubah Jam',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    value: settings.circadianMilestoneEnabled,
                    activeThumbColor: AppTheme.secondary,
                    onChanged: (val) {
                      ref
                          .read(notificationSettingsProvider.notifier)
                          .toggleCircadianMilestone(val);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Notifikasi Push Sistem (Status Bar)',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Tampilkan notifikasi di perangkat meski aplikasi ditutup',
                      style: TextStyle(fontSize: 11),
                    ),
                    value: settings.pushNotificationEnabled,
                    activeThumbColor: AppTheme.primary,
                    onChanged: (val) {
                      ref
                          .read(notificationSettingsProvider.notifier)
                          .togglePushNotifications(val);
                    },
                  ),
                ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_off_rounded,
                size: 48,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada notifikasi',
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Notifikasi batas layar, streak tidur, dan milestone sirkadian akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _showSimulationDialog(context),
              icon: const Icon(Icons.flash_on_rounded, size: 16),
              label: const Text('Simulasikan Pemicu', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}
