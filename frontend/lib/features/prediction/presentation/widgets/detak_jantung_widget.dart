import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/widgets/section_card.dart';

class DetakJantungWidget extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const DetakJantungWidget({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<DetakJantungWidget> createState() => _DetakJantungWidgetState();
}

class _DetakJantungWidgetState extends State<DetakJantungWidget> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.value}');
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        final parsed = int.tryParse(_controller.text);
        if (parsed == null) {
          _controller.text = '${widget.value}';
        } else {
          final clamped = parsed.clamp(30, 220);
          if (clamped != parsed) {
            _controller.text = '$clamped';
            widget.onChanged(clamped);
          }
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant DetakJantungWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_focusNode.hasFocus) {
      _controller.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _statusText {
    if (widget.value >= 60 && widget.value <= 100) return 'Normal: 60-100';
    if (widget.value < 60) return 'Rendah';
    return 'Tinggi';
  }

  Color get _statusColor {
    if (widget.value >= 60 && widget.value <= 100) return AppTheme.success;
    return AppTheme.warning;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentPink.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppTheme.accentPink,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Detak Jantung Istirahat',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSm,
                            ),
                          ),
                          child: Text(
                            _statusText,
                            style: TextStyle(
                              color: _statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Resting Heart Rate (RHR)',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingLg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // BPM input
              Container(
                width: 100,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (text) {
                    final parsed = int.tryParse(text);
                    if (parsed != null) widget.onChanged(parsed);
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spacingMd),
              Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'bpm',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
              ),
              const Spacer(),
              // Heart icon
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Icon(
                  Icons.monitor_heart_rounded,
                  color: AppTheme.accentPink.withValues(alpha: 0.5),
                  size: 32,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Slider(
            value: widget.value.clamp(40, 140).toDouble(),
            min: 40,
            max: 140,
            divisions: 100,
            activeColor: AppTheme.accentPink,
            onChanged: (v) {
              final rounded = v.round();
              _focusNode.unfocus();
              _controller.text = '$rounded';
              widget.onChanged(rounded);
            },
          ),
        ],
      ),
    );
  }
}
