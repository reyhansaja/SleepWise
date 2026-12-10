import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/theme/theme_provider.dart';
import 'package:frontend/core/widgets/sleepwise_logo.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import 'package:frontend/features/history/presentation/pages/history_page.dart';
import 'package:frontend/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:frontend/features/prediction/data/repositories/remote_prediction_repository.dart';
import 'package:frontend/features/prediction/domain/entities/prediction_input.dart';
import 'package:frontend/features/prediction/domain/entities/prediction_result.dart';
import 'package:frontend/features/prediction/domain/usecases/predict_sleep_quality.dart';
import 'package:frontend/features/prediction/presentation/widgets/bmi_widget.dart';
import 'package:frontend/features/prediction/presentation/widgets/detak_jantung_widget.dart';
import 'package:frontend/features/prediction/presentation/widgets/durasi_tidur_widget.dart';
import 'package:frontend/features/prediction/presentation/widgets/profil_klinis_widget.dart';
import 'package:frontend/features/prediction/presentation/widgets/tingkat_stres_widget.dart';
import 'package:frontend/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:frontend/features/wearable/presentation/providers/ble_wearable_provider.dart';

class PredictionPage extends ConsumerStatefulWidget {
  const PredictionPage({super.key});

  @override
  ConsumerState<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends ConsumerState<PredictionPage>
    with SingleTickerProviderStateMixin {
  // ── State variabel: 7 fitur utama dataset SleepWise ──
  double _durasiTidur = 7.5;
  double _tingkatStres = 4;
  int _detakJantung = 68;
  int _bmiIndex = 1; // Normal
  int _langkahHarian = 7000;

  bool _loading = false;
  String? _error;
  PredictionResult? _result;

  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    final ble = ref.read(bleWearableProvider);
    if (ble.isConnected) {
      if (ble.heartRate != null) _detakJantung = ble.heartRate!;
      if (ble.dailySteps != null) _langkahHarian = ble.dailySteps!.clamp(0, 20000);
    }
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeModeProvider);
    final profile = ref.watch(userProfileProvider);
    final usia = profile.age;
    final ble = ref.watch(bleWearableProvider);

    ref.listen<BleWearableState>(bleWearableProvider, (prev, next) {
      if (!mounted) return;
      if (next.heartRate != null && next.heartRate != prev?.heartRate) {
        setState(() => _detakJantung = next.heartRate!);
      }
      if (next.dailySteps != null && next.dailySteps != prev?.dailySteps) {
        setState(() => _langkahHarian = next.dailySteps!.clamp(0, 20000));
      }
    });

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── App Bar ──
            SliverToBoxAdapter(child: _buildHeader(isDarkMode)),
            // ── Content ──
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 12),
                  _buildTitleSection(),
                  if (ble.isConnected) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(color: AppTheme.success.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bluetooth_connected, color: AppTheme.success, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Smartwatch terhubung (${ble.deviceName ?? 'BLE'})'
                              '${ble.heartRate != null ? ' • HR: ${ble.heartRate} bpm' : ''}'
                              '${ble.dailySteps != null ? ' • Steps: ${ble.dailySteps}' : ''}',
                              style: const TextStyle(
                                color: AppTheme.success,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  DurasiTidurWidget(
                    value: _durasiTidur,
                    onChanged: (v) => setState(() => _durasiTidur = v),
                  ),
                  const SizedBox(height: 12),
                  TingkatStresWidget(
                    value: _tingkatStres,
                    onChanged: (v) => setState(() => _tingkatStres = v),
                  ),
                  const SizedBox(height: 12),
                  DetakJantungWidget(
                    value: _detakJantung,
                    onChanged: (v) => setState(() => _detakJantung = v),
                  ),
                  const SizedBox(height: 12),
                  BmiWidget(
                    selectedIndex: _bmiIndex,
                    onChanged: (v) => setState(() => _bmiIndex = v),
                  ),
                  const SizedBox(height: 12),
                  ProfilKlinisWidget(
                    gender: profile.modelGender,
                    age: usia,
                    dailySteps: _langkahHarian,
                    onDailyStepsChanged: (v) => setState(() => _langkahHarian = v),
                  ),
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    _buildErrorBox(),
                    const SizedBox(height: 16),
                  ],
                  if (_result != null) ...[
                    _buildResultCard(),
                    const SizedBox(height: 16),
                  ],
                  _buildBioFeedbackPreview(),
                  const SizedBox(height: 20),
                  _buildCtaButton(),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ──
  Widget _buildHeader(bool isDarkMode) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          // Logo
          const SleepWiseLogo(size: 38, borderRadius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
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
                  'Prediksi Kualitas',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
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
        ],
      ),
    );
  }

  // ── Title Section ──
  Widget _buildTitleSection() {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => AppTheme.primaryGradient.createShader(
            Rect.fromLTWH(0, 0, bounds.width, bounds.height),
          ),
          child: Text(
            'Prediksi Kualitas Tidur',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Masukkan metrik harian untuk kalkulasi biomarker istirahat & pemulihan saraf Anda malam ini.',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ── Bio-Feedback Preview ──
  Widget _buildBioFeedbackPreview() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Text(
              'BIO-FEEDBACK PREVIEW',
              style: TextStyle(
                color: AppTheme.primaryLight,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Data Siap Dikomputasi',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sistem akan memetakan risiko gangguan kualitas tidur Anda.',
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ── CTA Button ──
  Widget _buildCtaButton() {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final glowOpacity = 0.3 + (_glowController.value * 0.4);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: glowOpacity),
                blurRadius: 20,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _loading ? null : _runPrediction,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: AppTheme.ctaGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 20,
                                ),
                          const SizedBox(width: 8),
                          Text(
                            _loading
                                ? 'Menghitung...'
                                : 'Prediksi Kualitas Tidur Sekarang',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '⚡ Dihitung otomatis di server • Hasil tersimpan untuk riwayat',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _runPrediction() async {
    final profile = ref.read(userProfileProvider);
    final input = PredictionInput(
      gender: profile.modelGender,
      age: profile.age,
      sleepDuration: _durasiTidur,
      stressLevel: _tingkatStres.round().clamp(1, 10).toInt(),
      bmiCategory: const ['Underweight', 'Normal', 'Overweight', 'Obese'][
          _bmiIndex.clamp(0, 3).toInt()],
      heartRate: _detakJantung,
      dailySteps: _langkahHarian,
    );

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final predict = PredictSleepQuality(ref.read(predictionRepositoryProvider));
      final token = ref.read(authSessionProvider)?.token;
      final result = await predict(input, token: token);
      if (!mounted) return;
      ref.invalidate(historyProvider);
      ref.read(onboardingProvider.notifier).completeStep('first_predict');
      setState(() {
        _result = result;
        _loading = false;
      });
    } on PredictionException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Prediksi gagal: $error';
        _loading = false;
      });
    }
  }

  // ── Kartu hasil inferensi model ──
  Widget _buildResultCard() {
    final result = _result!;
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result.label,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${result.confidencePercent}%',
                style: const TextStyle(
                  color: AppTheme.primaryLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            result.guardrailApplied
                ? 'Hasil disesuaikan ke "Poor" berdasarkan aturan klinis'
                : 'Tingkat keyakinan analisis • ${result.confidencePercent}%',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
          ),
          const SizedBox(height: 12),
          for (final item in result.recommendations)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: colors.primary, fontSize: 13)),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (result.outOfRange.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppTheme.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(color: AppTheme.warning.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Input di luar rentang data latih',
                    style: TextStyle(
                      color: AppTheme.warning,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final note in result.outOfRange)
                    Text(
                      '• $note',
                      style: const TextStyle(
                        color: AppTheme.warning,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.4)),
      ),
      child: Text(
        _error!,
        style: const TextStyle(color: AppTheme.error, fontSize: 12, height: 1.4),
      ),
    );
  }
}