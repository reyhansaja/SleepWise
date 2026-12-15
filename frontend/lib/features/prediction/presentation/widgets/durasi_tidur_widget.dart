import 'package:flutter/material.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/widgets/section_card.dart';

class DurasiTidurWidget extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const DurasiTidurWidget({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.bedtime_rounded,
            title: 'Durasi Tidur',
            subtitle: 'Rencana istirahat semalam',
            trailing: _buildValueBadge(context),
          ),
          const SizedBox(height: AppTheme.spacingLg),
          _buildSlider(context),
          const SizedBox(height: AppTheme.spacingSm),
          _buildLabels(context),
        ],
      ),
    );
  }

  Widget _buildValueBadge(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: value.toStringAsFixed(1),
              style: TextStyle(
                color: colors.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextSpan(
              text: ' Jam',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final totalWidth = constraints.maxWidth;
                  final startFraction = (7 - 3) / (12 - 3);
                  final endFraction = (8 - 3) / (12 - 3);
                  final fraction = (value - 3) / (12 - 3);
                  return Stack(
                    children: [
                      Container(
                        key: const Key('sleep-duration-track'),
                        height: 6,
                        decoration: BoxDecoration(
                          color: colors.outlineVariant,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Positioned.fill(
                        child: Stack(
                          children: [
                            Positioned(
                              left: totalWidth * startFraction,
                              width: totalWidth * (endFraction - startFraction),
                              top: 0,
                              bottom: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.accent.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 6,
                        width: totalWidth * fraction,
                        decoration: BoxDecoration(
                          gradient: AppTheme.sliderGradient,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            SliderTheme(
              data: SliderThemeData(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: AppTheme.primaryLight,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 10,
                  elevation: 4,
                ),
                overlayColor: AppTheme.primary.withValues(alpha: 0.2),
                trackHeight: 0,
              ),
              child: Slider(
                value: value,
                min: 3,
                max: 12,
                divisions: 18,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                '🟢 Zona Ideal: 7 - 8 Jam',
                style: TextStyle(
                  color: AppTheme.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLabels(BuildContext context) {
    final labelColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('3 Jam', style: TextStyle(color: labelColor, fontSize: 11)),
          Text('12 Jam', style: TextStyle(color: labelColor, fontSize: 11)),
        ],
      ),
    );
  }
}
