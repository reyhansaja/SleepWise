import 'package:flutter/material.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/widgets/section_card.dart';

/// Field profil & aktivitas langkah untuk model 7 fitur SleepWise:
/// gender & usia (otomatis dari profil), serta langkah harian.
class ProfilKlinisWidget extends StatelessWidget {
  final String gender;
  final int age;
  final int dailySteps;
  final ValueChanged<int> onDailyStepsChanged;

  const ProfilKlinisWidget({
    super.key,
    required this.gender,
    required this.age,
    required this.dailySteps,
    required this.onDailyStepsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final genderLabel = gender == 'Female' ? 'Perempuan' : 'Laki-laki';

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.badge_rounded,
            title: 'Profil & Langkah Harian',
            subtitle: 'Gender & usia (otomatis dari profil), serta langkah harian',
          ),
          const SizedBox(height: AppTheme.spacingLg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Gender (dari Profil)',
                      style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
                    ),
                    Text(
                      genderLabel,
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Usia (dari Profil)',
                      style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
                    ),
                    Text(
                      '$age tahun',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingSm),
          _buildSlider(
            context,
            label: 'Langkah harian',
            valueText: '$dailySteps langkah',
            value: dailySteps.toDouble(),
            min: 0,
            max: 20000,
            divisions: 40,
            onChanged: (v) => onDailyStepsChanged(v.round()),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider(
    BuildContext context, {
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
            ),
            Text(
              valueText,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
