import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_saver/file_saver.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/theme/theme_provider.dart';
import 'package:frontend/core/widgets/sleepwise_logo.dart';
import 'package:frontend/features/statistics/data/statistics_provider.dart';
import 'package:frontend/features/statistics/domain/entities/sleep_stats.dart';
import 'package:frontend/features/statistics/presentation/widgets/ai_insight_card.dart';
import 'package:frontend/features/statistics/presentation/widgets/metric_summary_cards.dart';
import 'package:frontend/features/statistics/presentation/widgets/sleep_correlation_card.dart';
import 'package:frontend/features/statistics/presentation/widgets/sleep_distribution_card.dart';
import 'package:frontend/features/statistics/presentation/widgets/weekly_trend_chart_card.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  int _selectedFilterIndex = 0; // 0: 7 Hari, 1: 30 Hari, 2: Semua

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(statisticsProvider(_selectedFilterIndex));

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header Top Bar
            SliverToBoxAdapter(child: _buildHeader()),

            // Main Content
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: statsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 80),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _buildError(error),
                  data: (stats) => _buildContent(stats),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(SleepStats stats) {
    return Column(
      children: [
        const SizedBox(height: 12),

        // Circadian Analysis Title & Synced ML Badge
        _buildTitleSection(stats),
        const SizedBox(height: 16),

        // Filter Pills (7 Hari, 30 Hari, Semua)
        _buildTimeframeFilter(),
        const SizedBox(height: 16),

        // 3 Metric Cards Row
        MetricSummaryCards(stats: stats),
        const SizedBox(height: 16),

        // Distribusi Kualitas Tidur Card
        SleepDistributionCard(
          stats: stats,
          periodLabel: statisticsFilterOptions[_selectedFilterIndex],
        ),
        const SizedBox(height: 16),

        // Tren Durasi Mingguan Card
        WeeklyTrendChartCard(weekData: stats.weekly),
        const SizedBox(height: 16),

        // Korelasi Faktor Tidur (ML) Card
        SleepCorrelationCard(stats: stats),
        const SizedBox(height: 16),

        // Insight & Kesimpulan AI Card
        AiInsightCard(stats: stats),
        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _downloadPdf(stats),
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Unduh Laporan PDF'),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Future<void> _downloadPdf(SleepStats stats) async {
    try {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (_) => [
            pw.Text(
              'Laporan Statistik Tidur SleepWise',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Periode: ${statisticsFilterOptions[_selectedFilterIndex]}',
            ),
            pw.Text('Dibuat: ${DateTime.now().toLocal()}'),
            pw.SizedBox(height: 18),
            pw.Text(
              'Ringkasan',
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            pw.Bullet(text: 'Jumlah prediksi: ${stats.total}'),
            pw.Bullet(
              text:
                  'Rata-rata durasi tidur: ${stats.avgDuration.toStringAsFixed(1)} jam',
            ),
            pw.Bullet(
              text:
                  'Rata-rata detak jantung: ${stats.avgHeartRate.toStringAsFixed(0)} bpm',
            ),
            pw.Bullet(
              text:
                  'Rata-rata tingkat stres: ${stats.avgStress.toStringAsFixed(1)}',
            ),
            pw.Bullet(
              text:
                  'Kualitas baik: ${(stats.goodPercent * 100).toStringAsFixed(0)}%',
            ),
            pw.Bullet(
              text:
                  'Kualitas cukup: ${(stats.averagePercent * 100).toStringAsFixed(0)}%',
            ),
            pw.Bullet(
              text:
                  'Kualitas buruk: ${(stats.poorPercent * 100).toStringAsFixed(0)}%',
            ),
            pw.Bullet(text: 'Model dominan: ${stats.dominantModel}'),
            pw.SizedBox(height: 18),
            pw.Text(
              'Tren Durasi Tidur Minggu Ini',
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            pw.TableHelper.fromTextArray(
              headers: const ['Hari', 'Durasi (jam)'],
              data: stats.weekly
                  .map((day) => [day.dayName, day.duration.toStringAsFixed(1)])
                  .toList(),
            ),
          ],
        ),
      );
      final savedPath = await FileSaver.instance.saveAs(
        name: 'sleepwise_statistik_${DateTime.now().millisecondsSinceEpoch}',
        bytes: await pdf.save(),
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        dialogTitle: 'Simpan laporan statistik',
      );
      if (savedPath != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan PDF berhasil disimpan.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan laporan PDF: $error')),
        );
      }
    }
  }

  Widget _buildError(Object error) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, color: colors.error, size: 40),
          const SizedBox(height: 12),
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () =>
                ref.invalidate(statisticsProvider(_selectedFilterIndex)),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Header App Bar
  Widget _buildHeader() {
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
                    'Statistik',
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

  // Circadian Analysis Title & Synced ML Badge
  Widget _buildTitleSection(SleepStats stats) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ANALISIS SIRKADIAN',
          style: TextStyle(
            color: Color(0xFF8E8AF7),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Statistik & Tren Tidur',
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                border: Border.all(
                  color: AppTheme.accent.withValues(alpha: 0.3),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppTheme.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    stats.total == 0
                        ? 'Belum ada data'
                        : 'Dari ${stats.total} prediksi',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Timeframe Filter Bar (7 Hari, 30 Hari, Semua)
  Widget _buildTimeframeFilter() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: colors.outline.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: List.generate(statisticsFilterOptions.length, (index) {
          final isSelected = _selectedFilterIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedFilterIndex = index;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  statisticsFilterOptions[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
