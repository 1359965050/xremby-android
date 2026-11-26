import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class XrembySlider extends StatelessWidget {
  const XrembySlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.label,
    this.activeColor,
    this.inactiveColor,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final Color? activeColor;
  final Color? inactiveColor;

  @override
  Widget build(BuildContext context) {
    final appTheme = locator<ThemeManager>().current;
    final theme = Theme.of(context);
    final primaryColor = activeColor ?? appTheme.primary;

    return SliderTheme(
      data: theme.sliderTheme.copyWith(
        activeTrackColor: primaryColor,
        inactiveTrackColor: inactiveColor ?? primaryColor.withValues(alpha: 0.2),
        thumbColor: appTheme.onPrimary,
        overlayColor: primaryColor.withValues(alpha: 0.1),
        trackHeight: 6.0,
        thumbShape: const RoundSliderThumbShape(
          elevation: 4,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20.0),
        valueIndicatorShape: const RectangularSliderValueIndicatorShape(),
        valueIndicatorTextStyle: TextStyle(color: appTheme.onPrimary),
      ),
      child: Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        onChanged: onChanged,
      ),
    );
  }
}
