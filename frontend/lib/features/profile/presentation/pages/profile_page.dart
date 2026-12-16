import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/navigation/app_routes.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/theme/theme_provider.dart';
import 'package:frontend/core/widgets/section_card.dart';
import 'package:frontend/core/widgets/sleepwise_logo.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../notifications/domain/entities/notification_settings.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import 'package:frontend/features/statistics/data/statistics_provider.dart';
import 'package:frontend/features/statistics/domain/entities/sleep_stats.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/user_profile_provider.dart';
import 'package:frontend/features/wearable/presentation/providers/ble_wearable_provider.dart';
import '../widgets/profile_avatar.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final statsAsync = ref.watch(statisticsProvider(2));

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context, ref)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 16),
                  _buildProfileCard(context, profile),
                  const SizedBox(height: 16),
                  _buildStatsRow(
                    context,
                    statsAsync.asData?.value ?? SleepStats.empty,
                  ),
                  const SizedBox(height: 16),
                  _buildTargetSection(context, ref),
                  const SizedBox(height: 16),
                  _buildNotificationSection(context, ref),
                  const SizedBox(height: 16),
                  _buildPrivacySection(context, ref),
                  const SizedBox(height: 24),
                  _buildLogoutButton(context, ref),
                  const SizedBox(height: 16),
                  _buildFooter(context),
                  const SizedBox(height: 32),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const SleepWiseLogo(size: 38, borderRadius: 10),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SleepWise',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Profil Sleepwise',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          IconButton(
            tooltip: 'Ganti Tema',
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggle();
            },
            icon: Icon(
              isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: isDarkMode ? const Color(0xFF60A5FA) : Colors.amber,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, UserProfile profile) {
    final colors = Theme.of(context).colorScheme;
    return SectionCard(
      child: Column(
        children: [
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.editProfile),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                ProfileAvatar(
                  avatarId: profile.avatarId,
                  radius: 36,
                  showBorder: true,
                  borderColor: AppTheme.primary,
                ),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.surface, width: 2),
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  profile.fullName,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified,
                      size: 12,
                      color: AppTheme.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${profile.occupation} Terverifikasi',
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${profile.email}  •  @${profile.username}',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_today,
                size: 12,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                'Lahir ${profile.birthDateFormatted}  •  ',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
              Text(
                'Sirkadian Aktif',
                style: TextStyle(
                  color: colors.secondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.editProfile),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit, size: 14, color: colors.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    'Edit Profil',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, SleepStats stats) {
    final hasData = stats.total > 0;
    final score = hasData ? stats.avgConfidence.round() : 0;
    final scoreStatus = !hasData
        ? 'Belum ada'
        : score >= 80
        ? 'Optimal'
        : score >= 60
        ? 'Cukup'
        : 'Perlu Perhatian';
    final durationStr = hasData ? stats.avgDuration.toStringAsFixed(1) : '0.0';
    final durationStatus = !hasData
        ? 'Belum ada'
        : stats.avgDuration >= 7.0
        ? 'Konsisten'
        : 'Kurang';

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            '$score',
            '/100',
            scoreStatus,
            'Skor Sirkadian',
            AppTheme.success,
            Icons.nightlight_round,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            durationStr,
            ' Jam',
            durationStatus,
            'Durasi Rata-rata',
            AppTheme.info,
            Icons.access_time,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            '${stats.total}',
            ' Sesi',
            hasData ? 'Tersimpan' : 'Kosong',
            'Total Evaluasi',
            AppTheme.accentOrange,
            Icons.local_fire_department,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String value,
    String unit,
    String status,
    String label,
    Color color,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.radiusMd),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
                    Text(
                      unit,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetSection(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);
    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SectionHeader(
            icon: Icons.track_changes,
            title: 'Target Sirkadian Harian',
            subtitle: 'Parameter acuan algoritma evaluasi',
          ),
          const SizedBox(height: 16),
          // Tambahkan parameter iconColor sesuai warna dari AppTheme
          _buildListItem(
            context,
            Icons.bedtime,
            'TARGET DURASI',
            '7.5 - 8.5 Jam',
            const SizedBox.shrink(),
            iconColor: AppTheme.primaryLight,
          ),
          GestureDetector(
            onTap: () => _editIdealBedtime(context, ref, settings),
            child: _buildListItem(
              context,
              Icons.access_alarm,
              'JAM REHAT IDEAL',
              '${settings.idealBedtimeFormatted} WIB',
              Icon(
                Icons.edit,
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              iconColor: AppTheme.warning,
              isLast: true,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editIdealBedtime(
    BuildContext context,
    WidgetRef ref,
    NotificationSettings settings,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.idealBedtimeHour,
        minute: settings.idealBedtimeMinute,
      ),
      helpText: 'Atur Jam Rehat Ideal',
    );
    if (picked == null || !context.mounted) return;
    await ref
        .read(notificationSettingsProvider.notifier)
        .updateIdealBedtime(picked.hour, picked.minute);
  }

  Widget _buildNotificationSection(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);

    Widget statusBadge(bool enabled, Color color, String timeText) {
      final badgeColor = enabled
          ? color
          : Theme.of(context).colorScheme.onSurfaceVariant;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: badgeColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          enabled ? '$timeText • Aktif' : 'Nonaktif',
          style: TextStyle(
            color: badgeColor,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SectionHeader(
            icon: Icons.notifications_active_rounded,
            title: 'Notifikasi & Kebiasaan',
            subtitle: 'Pengingat terjadwal harian',
            trailing: GestureDetector(
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.notifications),
              child: const Row(
                children: [
                  Text(
                    'Atur Jadwal',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppTheme.primary,
                    size: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              _buildListItem(
                context,
                Icons.smartphone_rounded,
                'PENGINGAT KURANGI LAYAR',
                '${settings.digitalSunsetLeadMinutes} menit sebelum tidur • ${settings.digitalSunsetTimeFormatted}',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<int>(
                      tooltip: 'Atur jeda pengingat',
                      initialValue: settings.digitalSunsetLeadMinutes,
                      onSelected: (minutes) => ref
                          .read(notificationSettingsProvider.notifier)
                          .updateDigitalSunsetLeadMinutes(minutes),
                      itemBuilder: (_) => [
                        for (final minutes
                            in NotificationSettings
                                .allowedDigitalSunsetLeadMinutes)
                          PopupMenuItem(
                            value: minutes,
                            child: Text('$minutes menit sebelum tidur'),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${settings.digitalSunsetLeadMinutes} mnt',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    Switch.adaptive(
                      value: settings.digitalSunsetEnabled,
                      activeTrackColor: AppTheme.accentOrange,
                      onChanged: (enabled) => ref
                          .read(notificationSettingsProvider.notifier)
                          .toggleDigitalSunset(enabled),
                    ),
                  ],
                ),
                iconColor: AppTheme.accentOrange,
              ),
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.notifications),
                child: _buildListItem(
                  context,
                  Icons.local_fire_department_rounded,
                  'STREAK TIDUR TEPAT WAKTU',
                  'Jadwal harian • jaga konsistensi tidur',
                  statusBadge(
                    settings.bedtimeStreakEnabled,
                    const Color(0xFFFF5252),
                    settings.bedtimeStreakTimeFormatted,
                  ),
                  iconColor: const Color(0xFFFF5252),
                  isLast: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacySection(BuildContext context, WidgetRef ref) {
    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SectionHeader(
            icon: Icons.security,
            title: 'Privasi & Sinkronisasi',
            subtitle: 'Kendali data sensor dan integrasi akun',
          ),
          const SizedBox(height: 16),
          Consumer(
            builder: (context, ref, _) {
              final connected = ref
                  .watch(userProfileProvider)
                  .isWearableConnected;
              final statusColor = connected
                  ? AppTheme.success
                  : Theme.of(context).colorScheme.onSurfaceVariant;
              return GestureDetector(
                onTap: () => _showWearableSheet(context, ref, connected),
                child: _buildListItem(
                  context,
                  Icons.watch,
                  'Google Fit & Smartwatch',
                  'Sensor detak jantung & akselerometer',
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          connected ? 'Terhubung' : 'Belum terhubung',
                          style: TextStyle(color: statusColor, fontSize: 9),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 16,
                      ),
                    ],
                  ),
                  iconColor: statusColor,
                ),
              );
            },
          ),
          GestureDetector(
            onTap: () => _showChangePasswordDialog(context, ref),
            child: _buildListItem(
              context,
              Icons.vpn_key,
              'Ganti Kata Sandi',
              'Perbarui kata sandi akun',
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                size: 16,
              ),
              iconColor: AppTheme.accentBlue,
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.onboarding),
            child: _buildListItem(
              context,
              Icons.help_outline,
              'Pusat Bantuan & Panduan Pengguna',
              'Panduan langkah awal & transparansi ML',
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                size: 16,
              ),
              iconColor: AppTheme.warning, // Menambahkan warna oranye/kuning
              isLast: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget trailing, {
    bool isLast = false,
    Color? iconColor,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.brightness == Brightness.dark
            ? AppTheme.background
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
            ),
            // Terapkan warna jika diberikan, jika tidak gunakan textSecondary sebagai default
            child: Icon(
              icon,
              color: iconColor ?? colors.onSurfaceVariant,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          ref.read(authSessionProvider.notifier).clear();
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/login',
            (route) => false,
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.error.withValues(alpha: 0.1),
          foregroundColor: AppTheme.error,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.logout, size: 18),
        label: const Text(
          'Keluar dari Akun',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    var busy = false;
    String? error;
    try {
      final changed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Ganti Kata Sandi'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi saat ini',
                  ),
                ),
                TextField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi baru',
                  ),
                ),
                TextField(
                  controller: confirm,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Ulangi kata sandi baru',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (next.text != confirm.text) {
                          setDialogState(
                            () => error = 'Konfirmasi kata sandi tidak sama.',
                          );
                          return;
                        }
                        setDialogState(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          final token = ref.read(authSessionProvider)?.token;
                          if (token == null || token.isEmpty) {
                            throw AuthException(
                              'Sesi login berakhir. Silakan masuk kembali.',
                            );
                          }
                          await ref
                              .read(authApiProvider)
                              .changePassword(
                                token,
                                currentPassword: current.text,
                                newPassword: next.text,
                              );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (exception) {
                          setDialogState(() {
                            error = exception.toString();
                            busy = false;
                          });
                        }
                      },
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      if (changed == true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kata sandi berhasil diubah.')),
        );
      }
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  void _showWearableSheet(BuildContext context, WidgetRef ref, bool connected) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final colors = Theme.of(context).colorScheme;
            final ble = ref.watch(bleWearableProvider);
            final isConn = ble.isConnected || connected;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.bluetooth_connected,
                          color: isConn
                              ? AppTheme.success
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Smartwatch (Bluetooth BLE)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (ble.isConnected) ...[
                      Text(
                        'Terhubung ke ${ble.deviceName ?? 'Smartwatch'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.success,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Detak Jantung: ${ble.heartRate != null ? '${ble.heartRate} bpm' : 'Menunggu sensor...'}'
                        '  •  Langkah: ${ble.dailySteps ?? '—'}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ] else
                      Text(
                        'Pindai smartwatch terdekat lewat Bluetooth LE (layanan Heart Rate 0x180D).',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    if (ble.error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        ble.error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.warning,
                        ),
                      ),
                    ],
                    if (!ble.isConnected && ble.devices.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: ble.devices.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, index) {
                            final item = ble.devices[index];
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.watch),
                              title: Text(
                                item.name,
                                style: const TextStyle(fontSize: 13),
                              ),
                              subtitle: Text(
                                '${item.id} (${item.rssi} dBm)',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: ble.isConnecting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Hubungkan',
                                      style: TextStyle(
                                        color: AppTheme.primaryLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                              onTap: ble.isConnecting
                                  ? null
                                  : () => ref
                                        .read(bleWearableProvider.notifier)
                                        .connect(item),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ble.isConnected
                          ? OutlinedButton(
                              onPressed: () => ref
                                  .read(bleWearableProvider.notifier)
                                  .disconnect(),
                              child: const Text('Putuskan Koneksi'),
                            )
                          : ElevatedButton.icon(
                              onPressed: ble.isScanning
                                  ? null
                                  : () => ref
                                        .read(bleWearableProvider.notifier)
                                        .startScan(),
                              icon: ble.isScanning
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.bluetooth_searching,
                                      size: 18,
                                    ),
                              label: Text(
                                ble.isScanning
                                    ? 'Memindai...'
                                    : 'Cari Smartwatch (BLE)',
                              ),
                            ),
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

  Widget _buildFooter(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text(
          'SleepWise Mobile v1.4.2  •  ML Engine 2.1',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Dikembangkan untuk Riset Pola Sirkadian Akademik',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9),
        ),
      ],
    );
  }
}
