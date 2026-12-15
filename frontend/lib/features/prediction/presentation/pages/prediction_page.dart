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
import 'package:frontend/features/prediction/domain/usecases/bmi_category.dart';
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
  String _heightInput = '';
  String _weightInput = '';
  int _langkahHarian = 7000;

  bool _loading = false;
  String? _error;

  late AnimationController _glowController;

  double? _parseBmiInput(String input) =>
      double.tryParse(input.trim().replaceAll(',', '.'));

  double? get _bmiValue {
    final heightCm = _parseBmiInput(_heightInput);
    final weightKg = _parseBmiInput(_weightInput);
    if (heightCm == null ||
        weightKg == null ||
        heightCm < 80 ||
        heightCm > 250 ||
        weightKg < 20 ||
        weightKg > 300) {
      return null;
    }

    return calculateBmiValue(heightCm: heightCm, weightKg: weightKg);
  }

  String? get _bmiCategory {
    final bmi = _bmiValue;
    return bmi == null ? null : bmiCategoryForValue(bmi);
  }

  @override
  void initState() {
    super.initState();
    final ble = ref.read(bleWearableProvider);
    if (ble.isConnected) {
      if (ble.heartRate != null) {
        _detakJantung = ble.heartRate!;
      }
      if (ble.dailySteps != null) {
        _langkahHarian = ble.dailySteps!.clamp(0, 20000);
      }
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(
                          color: AppTheme.success.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.bluetooth_connected,
                            color: AppTheme.success,
                            size: 16,
                          ),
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
                    bmiValue: _bmiValue,
                    category: _bmiCategory,
                    onHeightChanged: (value) => setState(() {
                      _heightInput = value;
                      _error = null;
                    }),
                    onWeightChanged: (value) => setState(() {
                      _weightInput = value;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  ProfilKlinisWidget(
                    gender: profile.modelGender,
                    age: usia,
                    dailySteps: _langkahHarian,
                    onDailyStepsChanged: (v) =>
                        setState(() => _langkahHarian = v),
                  ),
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    _buildErrorBox(),
                    const SizedBox(height: 16),
                  ],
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
      ],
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
    final heightCm = _parseBmiInput(_heightInput);
    final weightKg = _parseBmiInput(_weightInput);
    if (heightCm == null || weightKg == null) {
      setState(() {
        _error = 'Masukkan tinggi badan dan berat badan untuk menghitung BMI.';
      });
      return;
    }
    if (heightCm < 80 || heightCm > 250) {
      setState(() {
        _error = 'Tinggi badan harus antara 80–250 cm.';
      });
      return;
    }
    if (weightKg < 20 || weightKg > 300) {
      setState(() {
        _error = 'Berat badan harus antara 20–300 kg.';
      });
      return;
    }

    final bmi = calculateBmiValue(heightCm: heightCm, weightKg: weightKg);
    final profile = ref.read(userProfileProvider);
    final input = PredictionInput(
      gender: profile.modelGender,
      age: profile.age,
      sleepDuration: _durasiTidur,
      stressLevel: _tingkatStres.round().clamp(1, 10).toInt(),
      bmiCategory: bmiCategoryForValue(bmi),
      heartRate: _detakJantung,
      dailySteps: _langkahHarian,
    );

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final predict = PredictSleepQuality(
        ref.read(predictionRepositoryProvider),
      );
      final token = ref.read(authSessionProvider)?.token;
      final result = await predict(input, token: token);
      if (!mounted) return;
      ref.invalidate(historyProvider);
      ref.read(onboardingProvider.notifier).completeStep('first_predict');
      setState(() => _loading = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _buildResultDialog(dialogContext, result),
      );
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

  Widget _buildResultDialog(
    BuildContext dialogContext,
    PredictionResult result,
  ) {
    final colors = Theme.of(dialogContext).colorScheme;
    final statusColor = result.guardrailApplied || result.label == 'Poor'
        ? AppTheme.error
        : result.label == 'Average'
        ? AppTheme.warning
        : AppTheme.success;
    final statusIcon = result.label == 'Good'
        ? Icons.nights_stay_rounded
        : result.label == 'Average'
        ? Icons.bedtime_rounded
        : Icons.self_improvement_rounded;

    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 700),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Tutup hasil',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(statusIcon, color: Colors.white, size: 34),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hasil Prediksi Tidur',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ringkasan kualitas tidur dan rekomendasi untukmu',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kualitas tidur',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            result.label,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (result.guardrailApplied) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Hasil disesuaikan berdasarkan aturan klinis.',
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 11,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (result.recommendations.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Rekomendasi untukmu',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in result.recommendations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.withValues(
                          alpha: 0.55,
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: colors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.tune_rounded),
                label: const Text('Kembali ke input'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ),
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
        style: const TextStyle(
          color: AppTheme.error,
          fontSize: 12,
          height: 1.4,
        ),
      ),
    );
  }
}
