import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/navigation/app_routes.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/theme/theme_provider.dart';
import 'package:frontend/core/widgets/sleepwise_logo.dart';
import '../../../history/domain/entities/sleep_record.dart';
import '../../../history/presentation/pages/history_page.dart';
import '../../../notifications/domain/entities/app_notification.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../onboarding/presentation/providers/onboarding_provider.dart';
import '../../../onboarding/presentation/widgets/onboarding_checklist_card.dart';
import '../../../profile/presentation/providers/user_profile_provider.dart';
import '../../../profile/presentation/widgets/profile_avatar.dart';
import '../../../statistics/domain/entities/sleep_stats.dart';

const _mint = Color(0xFF43DFAE);
const _orange = Color(0xFFFFB34D);
const _coral = Color(0xFFFF7A8A);
const _periwinkle = Color(0xFF8E9BFF);

Color _surfaceColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF171F33)
        : Theme.of(context).colorScheme.surface;

List<BoxShadow> _cardShadow(BuildContext context, {Color? tint}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return [
    BoxShadow(
      color: (tint ?? Colors.black).withValues(alpha: isDark ? 0.16 : 0.06),
      blurRadius: isDark ? 16 : 18,
      offset: const Offset(0, 6),
    ),
  ];
}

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
                  final contentWidth =
                      constraints.maxWidth > 520 ? 520.0 : constraints.maxWidth;
                  return Center(
                    child: SizedBox(
                      width: contentWidth,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
        Row(
          children: [
            Expanded(
              child: Text(
                _formattedToday(),
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5252).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFF5252).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: Color(0xFFFF5252),
                    size: 13,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${stats.currentStreak} Hari Streak',
                    style: const TextStyle(
                      color: Color(0xFFFF5252),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '$greeting, $firstName! ✨',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 28,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 13,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        const _ActiveNotificationBanner(),
        if (!ref.watch(onboardingProvider).isDismissed &&
            !ref.watch(onboardingProvider).isAllCompleted) ...[
          OnboardingChecklistCard(onTabSelected: onTabSelected),
          const SizedBox(height: 16),
        ],
        _PredictionBanner(
          latest: latest,
          onTap: () {
            if (onTabSelected != null) {
              onTabSelected!(1);
            } else {
              Navigator.pushNamed(context, AppRoutes.predict);
            }
          },
        ),
        const SizedBox(height: 24),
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
        const SleepWiseLogo(size: 38, borderRadius: 12),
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
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pemantau Kualitas Tidur',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: _surfaceColor(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colors.outline.withValues(alpha: 0.16),
            ),
          ),
          child: IconButton(
            tooltip: 'Ganti Tema',
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            padding: EdgeInsets.zero,
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggle();
            },
            icon: Icon(
              isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              size: 19,
              color: isDarkMode ? const Color(0xFF60A5FA) : Colors.amber,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Consumer(
          builder: (context, ref, _) {
            final unreadCount = ref.watch(unreadNotificationsCountProvider);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: _surfaceColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.outline.withValues(alpha: 0.16),
                    ),
                  ),
                  child: IconButton(
                    tooltip: 'Notifikasi',
                    constraints:
                        const BoxConstraints(minWidth: 38, minHeight: 38),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.notifications_outlined, size: 20),
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.notifications);
                    },
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF5252),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 17,
                        minHeight: 17,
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
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onProfileTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.primaryGradient,
              ),
              child: ProfileAvatar(
                avatarId: profile.avatarId,
                radius: 19,
                showBorder: false,
              ),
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
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  accentColor.withValues(alpha: 0.14),
                  const Color(0xFF171F33),
                ]
              : [
                  accentColor.withValues(alpha: 0.12),
                  Colors.white,
                ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: _cardShadow(context, tint: accentColor),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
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
                    Flexible(
                      child: Text(
                        activeNotif.categoryLabel.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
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
                const SizedBox(height: 3),
                Text(
                  activeNotif.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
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
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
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

// Hero Card utama untuk mengevaluasi dan memprediksi kualitas tidur harian.
class _PredictionBanner extends StatelessWidget {
  const _PredictionBanner({this.latest, this.onTap});

  final SleepRecord? latest;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final statusBadgeText = switch (latest?.quality) {
      'Good' => 'Terakhir: Baik • ${latest!.duration.toStringAsFixed(1)} Jam',
      'Average' =>
        'Terakhir: Cukup • ${latest!.duration.toStringAsFixed(1)} Jam',
      'Poor' => 'Terakhir: Kurang • ${latest!.duration.toStringAsFixed(1)} Jam',
      _ => 'Evaluasi Tidur Harian',
    };

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF7B61FF),
                Color(0xFF5A45E8),
                Color(0xFF3E34B8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x4D5343D6),
                blurRadius: 22,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Aksen lingkaran cahaya dekoratif di sudut kanan
              Positioned(
                right: -28,
                top: -32,
                child: Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Positioned(
                right: 26,
                bottom: -44,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _mint.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.nights_stay_rounded,
                                color: _mint,
                                size: 13,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                statusBadgeText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Prediksi Kualitas Tidur',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Analisis durasi, stres, dan detak jantung untuk mengetahui kualitas istirahatmu.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Mulai Prediksi Hari Ini',
                            style: TextStyle(
                              color: Color(0xFF3E34B8),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Color(0xFF3E34B8),
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Bagian statistik disusun dalam grid 2x2 simetris agar tinggi kartu selalu sejajar.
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

    final durationStatus = !hasData
        ? 'Belum ada data'
        : stats.avgDuration >= 7.0 && stats.avgDuration <= 8.5
            ? 'Durasi Optimal'
            : stats.avgDuration < 7.0
                ? 'Perlu Ditambah'
                : 'Tidur Panjang';
    final durationColor = !hasData
        ? colors.onSurfaceVariant
        : stats.avgDuration >= 7.0 && stats.avgDuration <= 8.5
            ? _mint
            : _periwinkle;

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
                : _coral;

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
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            InkWell(
              onTap: onDetailTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat detail',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _DurationStatCard(
                  value: avgDurText,
                  rawDuration: stats.avgDuration,
                  hasData: hasData,
                  statusText: durationStatus,
                  accentColor: durationColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TotalPredictionCard(
                  total: stats.total,
                  streakDays: stats.currentStreak,
                  hasData: hasData,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StressStatCard(
                  value: avgStressText,
                  rawStress: stats.avgStress,
                  hasData: hasData,
                  statusText: stressCategory,
                  accentColor: stressColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DistributionCard(stats: stats),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Kartu 1: Rata-rata Durasi Tidur dengan mini bar target 8 jam.
class _DurationStatCard extends StatelessWidget {
  const _DurationStatCard({
    required this.value,
    required this.rawDuration,
    required this.hasData,
    required this.statusText,
    required this.accentColor,
  });

  final String value;
  final double rawDuration;
  final bool hasData;
  final String statusText;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;
    final progress = hasData ? (rawDuration / 9.0).clamp(0.08, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDarkMode
              ? const [Color(0xFF1A243D), Color(0xFF151C2F)]
              : [const Color(0xFFF3F5FF), colors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _periwinkle.withValues(alpha: isDarkMode ? 0.25 : 0.3),
          width: 1.1,
        ),
        boxShadow: _cardShadow(context, tint: _periwinkle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rata-rata Durasi',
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
                  color: _periwinkle.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bedtime_rounded,
                  color: _periwinkle,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'Jam',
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
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor:
                  colors.surfaceContainerHighest.withValues(alpha: 0.55),
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              statusText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accentColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Kartu 2: Total Prediksi dengan gradasi mint, counter sesi, dan status streak.
class _TotalPredictionCard extends StatelessWidget {
  const _TotalPredictionCard({
    required this.total,
    required this.streakDays,
    required this.hasData,
  });

  final int total;
  final int streakDays;
  final bool hasData;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDarkMode
              ? const [Color(0xFF172B3A), Color(0xFF151E31)]
              : [const Color(0xFFECFDF7), colors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _mint.withValues(alpha: isDarkMode ? 0.28 : 0.35),
          width: 1.1,
        ),
        boxShadow: _cardShadow(context, tint: _mint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$total',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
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
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 13,
                color: streakDays > 0
                    ? const Color(0xFFFF5252)
                    : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  streakDays > 0
                      ? 'Streak $streakDays hari aktif'
                      : 'Siap mulai streak',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: hasData
                  ? _mint.withValues(alpha: 0.15)
                  : colors.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasData
                      ? Icons.check_circle_rounded
                      : Icons.hourglass_empty_rounded,
                  size: 11,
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
                      fontWeight: FontWeight.w700,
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

// Kartu 3: Rerata Tingkat Stres dengan indikator level 10 segmen.
class _StressStatCard extends StatelessWidget {
  const _StressStatCard({
    required this.value,
    required this.rawStress,
    required this.hasData,
    required this.statusText,
    required this.accentColor,
  });

  final String value;
  final double rawStress;
  final bool hasData;
  final String statusText;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;
    final activeBars = hasData ? rawStress.round().clamp(1, 10) : 0;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDarkMode
              ? [
                  accentColor.withValues(alpha: 0.10),
                  const Color(0xFF151C2F),
                ]
              : [
                  accentColor.withValues(alpha: 0.08),
                  colors.surface,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: isDarkMode ? 0.26 : 0.3),
          width: 1.1,
        ),
        boxShadow: _cardShadow(context, tint: accentColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rerata Stres',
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
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.monitor_heart_rounded,
                  color: accentColor,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '/10',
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
          Row(
            children: List.generate(10, (i) {
              final filled = i < activeBars;
              return Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i == 9 ? 0 : 2.5),
                  decoration: BoxDecoration(
                    color: filled
                        ? accentColor
                        : colors.surfaceContainerHighest
                            .withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              statusText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accentColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Kartu 4: Komposisi Kualitas Tidur dengan bar terpisah dan legenda titik warna.
class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.stats});

  final SleepStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;
    final goodPct = (stats.goodPercent * 100).round();
    final avgPct = (stats.averagePercent * 100).round();
    final poorPct = (stats.poorPercent * 100).round();
    final hasData = stats.total > 0;

    Widget legendDot(Color color, String label) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDarkMode
              ? const [Color(0xFF172736), Color(0xFF151C2F)]
              : [const Color(0xFFF0FAFF), colors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppTheme.secondary.withValues(alpha: isDarkMode ? 0.25 : 0.3),
          width: 1.1,
        ),
        boxShadow: _cardShadow(context, tint: AppTheme.secondary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Distribusi',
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
                  color: AppTheme.secondary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.donut_large_rounded,
                  color: AppTheme.secondary,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$goodPct%',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: Text(
                  'Baik',
                  style: TextStyle(
                    color: _mint,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: hasData
                ? Row(
                    children: [
                      if (goodPct > 0)
                        Expanded(
                          flex: goodPct,
                          child: const SizedBox(
                            height: 6,
                            child: ColoredBox(color: _mint),
                          ),
                        ),
                      if (goodPct > 0 && (avgPct > 0 || poorPct > 0))
                        const SizedBox(width: 2),
                      if (avgPct > 0)
                        Expanded(
                          flex: avgPct,
                          child: const SizedBox(
                            height: 6,
                            child: ColoredBox(color: _orange),
                          ),
                        ),
                      if (avgPct > 0 && poorPct > 0) const SizedBox(width: 2),
                      if (poorPct > 0)
                        Expanded(
                          flex: poorPct,
                          child: const SizedBox(
                            height: 6,
                            child: ColoredBox(color: _coral),
                          ),
                        ),
                    ],
                  )
                : SizedBox(
                    height: 6,
                    width: double.infinity,
                    child: ColoredBox(
                      color: colors.surfaceContainerHighest
                          .withValues(alpha: 0.55),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              legendDot(_mint, '$goodPct% Baik'),
              legendDot(_orange, '$avgPct% Cukup'),
              legendDot(_coral, '$poorPct% Kurang'),
            ],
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
      category: 'Pemulihan Kualitas',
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
    final isDarkMode = colors.brightness == Brightness.dark;
    final tip = _tipForLatestRecord(latest);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDarkMode
              ? const [Color(0xFF231F2C), Color(0xFF171F33)]
              : [const Color(0xFFFFFBF2), colors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _orange.withValues(alpha: isDarkMode ? 0.28 : 0.35),
          width: 1.1,
        ),
        boxShadow: _cardShadow(context, tint: _orange),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              tip.icon,
              color: _orange,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: _orange.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'TIPS HARI INI',
                        style: TextStyle(
                          color: _orange,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Text(
                      tip.category,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tip.message,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12.8,
                    height: 1.5,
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

String getFirstName(String fullName) {
  final trimmed = fullName.trim();
  if (trimmed.isEmpty) return 'Pengguna';
  return trimmed.split(RegExp(r'\s+')).first;
}