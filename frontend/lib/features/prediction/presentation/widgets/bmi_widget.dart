import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/widgets/section_card.dart';

class BmiWidget extends StatelessWidget {
  final double? bmiValue;
  final String? category;
  final ValueChanged<String> onHeightChanged;
  final ValueChanged<String> onWeightChanged;

  const BmiWidget({
    super.key,
    required this.bmiValue,
    required this.category,
    required this.onHeightChanged,
    required this.onWeightChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.accessibility_new_rounded,
            title: 'Tinggi & Berat Badan',
            subtitle: 'Kategori BMI dihitung otomatis dengan standar WHO',
          ),
          const SizedBox(height: AppTheme.spacingLg),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('bmi-height-input'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: onHeightChanged,
                  decoration: const InputDecoration(
                    labelText: 'Tinggi badan',
                    hintText: '170',
                    suffixText: 'cm',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const ValueKey('bmi-weight-input'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: onWeightChanged,
                  decoration: const InputDecoration(
                    labelText: 'Berat badan',
                    hintText: '65',
                    suffixText: 'kg',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.monitor_weight_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    bmiValue == null || category == null
                        ? 'Masukkan tinggi dan berat untuk menghitung BMI'
                        : 'BMI ${bmiValue!.toStringAsFixed(1)} • $category',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13,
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
