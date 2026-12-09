import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/navigation/app_routes.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/theme/theme_provider.dart';
import 'package:frontend/core/widgets/sleepwise_logo.dart';
import '../../../notifications/domain/entities/app_notification.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../history/domain/entities/sleep_record.dart';
import '../../../history/presentation/pages/history_page.dart';
import '../../../onboarding/presentation/providers/onboarding_provider.dart';
import '../../../onboarding/presentation/widgets/onboarding_checklist_card.dart';
import '../../../profile/presentation/providers/user_profile_provider.dart';
import '../../../profile/presentation/widgets/profile_avatar.dart';
import '../../../statistics/domain/entities/sleep_stats.dart';

const _mint = Color(0xFF43DFAE);
const _orange = Color(0xFFFFB34D);

Color _surfaceColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF192238)
    : Theme.of(context).colorScheme.surface;

// Halaman utama menyimpan tab yang dipilih dan menyusun konten yang bisa digulir.
class DashboardView extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onTabSelected;

  const DashboardView({
    super.key,
    this.showBottomNav = true,
    this.onTabSelected,
  });

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final contentWidth = constraints.maxWidth > 520
                      ? 520.0
                      : constraints.maxWidth;
                  return Center(
                    child: SizedBox(
                      width: contentWidth,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        child: _DashboardContent(
                          onProfileTap: () {
                            if (widget.onTabSelected != null) {
                              widget.onTabSelected!(4);
                            } else {
                              Navigator.pushNamed(context, AppRoutes.profile);
                            }
                          },
                          onTabSelected: widget.onTabSelected,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (widget.showBottomNav)
              _BottomNavigation(
                selectedIndex: _selectedTab,
                onSelected: (index) {
                  setState(() => _selectedTab = index);
                  widget.onTabSelected?.call(index);
                },
              ),
          ],
        ),
      ),
    );
  }
}

// Bagian ini berisi urutan kartu utama seperti pada rancangan dashboard.
class _DashboardContent extends ConsumerWidget {
  final VoidCallback? onProfileTap;
  final ValueChanged<int>? onTabSelected;

  const _DashboardContent({this.onProfileTap, this.onTabSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final profile = ref.watch(userProfileProvider);
    final historyAsync = ref.watch(historyProvider);
    final records = historyAsync.asData?.value ?? const <SleepRecord>[];
    final latest = records.isNotEmpty ? records.first : null;
    final stats = SleepStats.fromRecords(records);
    final greeting = getGreeting();
    final firstName = getFirstName(profile.fullName);

    final subtitle = switch (latest?.quality) {
      'Good' => 'Kualitas istirahatmu terakhir tergolong baik.',
      'Average' => 'Kualitas tidurmu cukup, masih bisa ditingkatkan.',
      'Poor' => 'Kualitas tidurmu terakhir perlu perhatian lebih.',
      _ => historyAsync.isLoading
          ? 'Memuat ringkasan tidur dari server...'
          : 'Belum ada riwayat prediksi. Yuk cek kualitas tidurmu!',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardHeader(onProfileTap: onProfileTap),
        const SizedBox(height: 18),
        Text(
          _formattedToday(),
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '$greeting, $firstName! ✨',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 29,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
        ),
        const SizedBox(height: 16),
        const _ActiveNotificationBanner(),
        const SizedBox(height: 16),
        if (!ref.watch(onboardingProvider).isDismissed &&
            !ref.watch(onboardingProvider).isAllCompleted) ...[
          OnboardingChecklistCard(onTabSelected: onTabSelected),
          const SizedBox(height: 16),
        ],
        _PredictionBanner(
          onTap: () {
            if (onTabSelected != null) {
              onTabSelected!(1);
            } else {
              Navigator.pushNamed(context, AppRoutes.predict);
            }
          },
        ),
        const SizedBox(height: 26),
        _StatisticsSection(
          stats: stats,
          onDetailTap: () {
            if (onTabSelected != null) {
              onTabSelected!(3);
            } else {
              Navigator.pushNamed(context, AppRoutes.statistics);
            }
          },
        ),
        const SizedBox(height: 20),
        _DailyTipCard(latest: latest),
      ],
    );
  }
}

// Header menampilkan identitas aplikasi dan avatar pengguna.
class _DashboardHeader extends ConsumerWidget {
  final VoidCallback? onProfileTap;

  const _DashboardHeader({this.onProfileTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;
    final profile = ref.watch(userProfileProvider);

    return Row(
      children: [
        const SleepWiseLogo(size: 36, borderRadius: 12),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SleepWise',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 18,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Dashboard',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
            ],
          ),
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
        Consumer(
          builder: (context, ref, _) {
            final unreadCount = ref.watch(unreadNotificationsCountProvider);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  tooltip: 'Notifikasi',
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.notifications);
                  },
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF5252),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onProfileTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: ProfileAvatar(
              avatarId: profile.avatarId,
              radius: 20,
              showBorder: true,
              borderColor: colors.outline,
            ),
          ),
        ),
      ],
    );
  }
}

// Banner ringkas yang menampilkan notifikasi aktif (Digital Sunset / Streak / Milestone)
class _ActiveNotificationBanner extends ConsumerWidget {
  const _ActiveNotificationBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final unreadList = notifications.where((n) => !n.isRead).toList();

    if (unreadList.isEmpty) return const SizedBox.shrink();

    final activeNotif = unreadList.first;
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;

    final Color accentColor;
    final IconData iconData;
    switch (activeNotif.type) {
      case NotificationType.digitalSunset:
        accentColor = AppTheme.accentOrange;
        iconData = Icons.smartphone_rounded;
        break;
      case NotificationType.bedtimeStreak:
        accentColor = const Color(0xFFFF5252);
        iconData = Icons.local_fire_department_rounded;
        break;
      case NotificationType.circadianMilestone:
        accentColor = AppTheme.secondary;
        iconData = Icons.emoji_events_rounded;
        break;
      case NotificationType.general:
        accentColor = AppTheme.primary;
        iconData = Icons.notifications_active_rounded;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B2338) : const Color(0xFFEFF4FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: accentColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      activeNotif.categoryLabel.toUpperCase(),
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '• ${activeNotif.timeAgo}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  activeNotif.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Lihat',
                style: TextStyle(
                  color: accentColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Banner ungu menonjolkan aksi untuk melihat prediksi tidur harian.
class _PredictionBanner extends StatelessWidget {
  const _PredictionBanner({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF8588FF), Color(0xFF494DB9)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x403D43B5),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: Color(0x33777BF0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Color(0xFF171E67),
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Prediksi Hari Ini',
                style: TextStyle(
                  color: Color(0xFF171E67),
                  fontSize: 18,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0x33777BF0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF252B80),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Bagian statistik disusun dua kolom supaya tetap nyaman dibaca di ponsel.
class _StatisticsSection extends StatelessWidget {
  const _StatisticsSection({required this.stats, this.onDetailTap});

  final SleepStats stats;
  final VoidCallback? onDetailTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasData = stats.total > 0;
    final avgDurText = hasData ? stats.avgDuration.toStringAsFixed(1) : '0.0';
    final avgStressText = hasData ? stats.avgStress.toStringAsFixed(1) : '0.0';
    final stressCategory = !hasData
        ? 'Belum ada data'
        : stats.avgStress <= 4
            ? 'Kategori Rendah'
            : stats.avgStress <= 7
                ? 'Kategori Sedang'
                : 'Kategori Tinggi';
    final stressColor = !hasData
        ? colors.onSurfaceVariant
        : stats.avgStress <= 4
            ? _mint
            : stats.avgStress <= 7
                ? _orange
                : const Color(0xFFFF8F8F);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Ringkasan Statistik',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: onDetailTap,
              style: TextButton.styleFrom(
                foregroundColor: colors.primary,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Lihat detail ›',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  _StatCard(
                    title: 'Rata-rata Durasi',
                    icon: Icons.schedule_rounded,
                    iconColor: const Color(0xFFB8C3FF),
                    value: avgDurText,
                    unit: 'Jam',
                    footer: hasData ? 'Dari ${stats.total} evaluasi' : 'Belum ada data',
                    footerColor: _mint,
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    title: 'Rerata Stres',
                    icon: Icons.monitor_heart_rounded,
                    iconColor: _orange,
                    value: avgStressText,
                    unit: '/10',
                    footer: stressCategory,
                    footerColor: stressColor,
                    footerIsTag: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  _TotalPredictionCard(
                    total: stats.total,
                    hasData: hasData,
                  ),
                  const SizedBox(height: 12),
                  _DistributionCard(stats: stats),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Kartu khusus Total Prediksi dengan gradasi halus, border aksen, dan badge status.
class _TotalPredictionCard extends StatelessWidget {
  const _TotalPredictionCard({
    required this.total,
    required this.hasData,
  });

  final int total;
  final bool hasData;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.fromLTRB(15, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: isDarkMode
              ? const [Color(0xFF1B2B3A), Color(0xFF172136)]
              : [const Color(0xFFF0FDF9), colors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _mint.withValues(alpha: isDarkMode ? 0.28 : 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _mint.withValues(alpha: isDarkMode ? 0.06 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Prediksi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _mint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: _mint,
                  size: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$total',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'Sesi',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: hasData
                  ? _mint.withValues(alpha: 0.15)
                  : colors.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasData
                      ? Icons.check_circle_rounded
                      : Icons.hourglass_empty_rounded,
                  size: 12,
                  color: hasData ? _mint : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    hasData ? 'Evaluasi tercatat' : 'Belum ada sesi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasData ? _mint : colors.onSurfaceVariant,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Kartu statistik serbaguna untuk angka, keterangan, dan ikon ringkas.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.unit,
    required this.footer,
    required this.footerColor,
    this.footerIsTag = false,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final String value;
  final String unit;
  final String footer;
  final Color footerColor;
  final bool footerIsTag;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.fromLTRB(15, 14, 14, 14),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: colors.outline.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  unit,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (footerIsTag)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: footerColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                footer,
                style: TextStyle(
                  color: footerColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            Text(
              footer,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: footerColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}

// Kartu ini menampilkan komposisi kualitas tidur dengan indikator berwarna.
class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.stats});

  final SleepStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final goodPct = (stats.goodPercent * 100).round();
    final avgPct = (stats.averagePercent * 100).round();
    final poorPct = (stats.poorPercent * 100).round();
    final hasData = stats.total > 0;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.fromLTRB(15, 14, 14, 14),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: colors.outline.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Distribusi',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.onSurface.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.donut_large_rounded,
                  color: colors.onSurface,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: hasData
                ? Row(
                    children: [
                      if (goodPct > 0)
                        Expanded(
                          flex: goodPct,
                          child: const SizedBox(height: 8, child: ColoredBox(color: _mint)),
                        ),
                      if (avgPct > 0)
                        Expanded(
                          flex: avgPct,
                          child: const SizedBox(height: 8, child: ColoredBox(color: _orange)),
                        ),
                      if (poorPct > 0)
                        Expanded(
                          flex: poorPct,
                          child: const SizedBox(
                            height: 8,
                            child: ColoredBox(color: Color(0xFFFF8F8F)),
                          ),
                        ),
                    ],
                  )
                : SizedBox(
                    height: 8,
                    width: double.infinity,
                    child: ColoredBox(color: colors.surfaceContainerHighest),
                  ),
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
              children: [
                TextSpan(
                  text: '$goodPct% Baik',
                  style: const TextStyle(color: _mint),
                ),
                const TextSpan(text: ' • '),
                TextSpan(
                  text: '$avgPct% Cukup',
                  style: const TextStyle(color: _orange),
                ),
                TextSpan(text: ' • $poorPct% Kurang'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SleepTip {
  const _SleepTip({
    required this.category,
    required this.message,
    required this.icon,
  });

  final String category;
  final String message;
  final IconData icon;
}

_SleepTip _tipForLatestRecord(SleepRecord? latest) {
  if (latest == null) {
    return const _SleepTip(
      category: 'Mulai Evaluasi',
      message:
          'Lakukan prediksi kualitas tidur pertamamu agar SleepWise dapat memberikan tips yang sesuai dengan kondisi istirahatmu.',
      icon: Icons.lightbulb_rounded,
    );
  }

  final dur = latest.duration.toStringAsFixed(1);

  if (latest.duration < 6.0 && latest.stressLevel >= 7) {
    return _SleepTip(
      category: 'Pemulihan & Stres',
      message:
          'Tidur terakhirmu sangat singkat ($dur jam) disertai stres tinggi (${latest.stressLevel}/10). Luangkan 5 menit pernapasan 4-7-8 dan majukan jam tidur minimal 30 menit malam ini.',
      icon: Icons.self_improvement_rounded,
    );
  }

  if (latest.duration < 6.5) {
    return _SleepTip(
      category: 'Durasi Tidur',
      message:
          'Durasi tidur terakhirmu $dur jam. Coba majukan jadwal tidur 20–30 menit dan kurangi paparan layar sebelum tidur agar fase pemulihan tubuh lebih optimal.',
      icon: Icons.bedtime_rounded,
    );
  }

  if (latest.stressLevel >= 7) {
    return _SleepTip(
      category: 'Manajemen Stres',
      message:
          'Tingkat stres terakhirmu cukup tinggi (${latest.stressLevel}/10). Lakukan pernapasan 4-7-8 atau tulis catatan ringan sebelum berbaring agar pikiran lebih tenang.',
      icon: Icons.self_improvement_rounded,
    );
  }

  if (latest.heartRate >= 85) {
    return _SleepTip(
      category: 'Pemulihan Fisik',
      message:
          'Detak jantung terakhirmu tercatat ${latest.heartRate} bpm. Hindari kafein setelah pukul 15.00 serta makan berat atau olahraga intens 2–3 jam sebelum tidur.',
      icon: Icons.favorite_rounded,
    );
  }

  if (latest.quality == 'Poor') {
    return const _SleepTip(
      category: 'Rekomendasi ML',
      message:
          'Kualitas tidur terakhirmu perlu perhatian. Batasi tidur siang maksimal 20 menit sebelum pukul 15.00 dan jaga kamar tetap redup serta sejuk malam ini.',
      icon: Icons.auto_awesome_rounded,
    );
  }

  if (latest.quality == 'Average') {
    return _SleepTip(
      category: 'Peningkatan Kualitas',
      message:
          'Kualitas tidur terakhirmu cukup ($dur jam). Kurangi paparan cahaya biru 30–45 menit sebelum tidur dan hindari kafein sore agar tidur malam ini lebih nyenyak.',
      icon: Icons.nights_stay_rounded,
    );
  }

  if (latest.duration >= 8.0) {
    return _SleepTip(
      category: 'Ritme Sirkadian',
      message:
          'Istirahat terakhirmu sangat baik ($dur jam)! Dapatkan paparan sinar matahari pagi 10–15 menit setelah bangun untuk menjaga ritme sirkadian tetap stabil.',
      icon: Icons.wb_sunny_rounded,
    );
  }

  return _SleepTip(
    category: 'Kualitas Tidur',
    message:
        'Kualitas tidur terakhirmu sudah baik ($dur jam)! Pertahankan jam tidur dan bangun yang konsisten setiap hari—termasuk akhir pekan.',
    icon: Icons.verified_rounded,
  );
}

// Kartu tips menampilkan saran adaptif berdasarkan kondisi prediksi terakhir.
class _DailyTipCard extends StatelessWidget {
  const _DailyTipCard({this.latest});

  final SleepRecord? latest;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tip = _tipForLatestRecord(latest);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              tip.icon,
              color: _orange,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Tips Hari Ini',
                      style: TextStyle(
                        color: _orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '• ${tip.category}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tip.message,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Navigasi bawah menjaga tab tetap terlihat seperti pada aplikasi ponsel.
class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (label: 'Dashboard', icon: Icons.grid_view_rounded),
    (label: 'Prediksi', icon: Icons.auto_awesome),
    (label: 'Riwayat', icon: Icons.history_rounded),
    (label: 'Statistik', icon: Icons.bar_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outline, width: 0.7)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                final isSelected = index == selectedIndex;
                return Expanded(
                  child: InkWell(
                    onTap: () => onSelected(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colors.primary.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              item.icon,
                              color: isSelected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            style: TextStyle(
                              color: isSelected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

// Tanggal diperbarui mengikuti perangkat dengan nama hari dan bulan Indonesia.
String _formattedToday() {
  const days = ['SENIN', 'SELASA', 'RABU', 'KAMIS', 'JUMAT', 'SABTU', 'MINGGU'];
  const months = [
    'JANUARI',
    'FEBRUARI',
    'MARET',
    'APRIL',
    'MEI',
    'JUNI',
    'JULI',
    'AGUSTUS',
    'SEPTEMBER',
    'OKTOBER',
    'NOVEMBER',
    'DESEMBER',
  ];
  final today = DateTime.now();
  return '${days[today.weekday - 1]}, ${today.day} '
      '${months[today.month - 1]} ${today.year}';
}

/// Menghasilkan kata sapaan berdasarkan waktu lokal perangkat:
/// - 04:00 - 10:59: Selamat Pagi
/// - 11:00 - 14:59: Selamat Siang
/// - 15:00 - 17:59: Selamat Sore
/// - 18:00 - 03:59: Selamat Malam
String getGreeting([DateTime? time]) {
  final hour = (time ?? DateTime.now()).hour;
  if (hour >= 4 && hour < 11) {
    return 'Selamat Pagi';
  } else if (hour >= 11 && hour < 15) {
    return 'Selamat Siang';
  } else if (hour >= 15 && hour < 18) {
    return 'Selamat Sore';
  } else {
    return 'Selamat Malam';
  }
}

/// Mengambil satu kata pertama dari nama lengkap pengguna
String getFirstName(String fullName) {
  final trimmed = fullName.trim();
  if (trimmed.isEmpty) return 'Pengguna';
  return trimmed.split(RegExp(r'\s+')).first;
}