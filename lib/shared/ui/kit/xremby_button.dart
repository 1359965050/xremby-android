import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

enum XrembyButtonStyle {
  filled,
  ghost,
  outline,
}

class XrembyButton extends StatelessWidget {
  const XrembyButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style = XrembyButtonStyle.filled,
    this.padding,
    this.width,
    this.height = 50,
    this.color,
    this.foregroundColor,
    this.borderRadius = 12.0,
    this.isLoading = false,
    this.focusNode,
    this.autofocus = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final XrembyButtonStyle style;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double height;
  final Color? color;
  final Color? foregroundColor;
  final double borderRadius;
  final bool isLoading;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final appTheme = locator<ThemeManager>().current;
    final primaryColor = color ?? appTheme.primary;
    final onPrimaryColor = foregroundColor ?? appTheme.onPrimary;

    Widget current;

    switch (style) {
      case XrembyButtonStyle.filled:
        current = FilledButton(
          onPressed: isLoading ? null : onPressed,
          focusNode: focusNode,
          autofocus: autofocus,
          style: FilledButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: onPrimaryColor,
            minimumSize: Size(width ?? 0, height),
            padding: padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            elevation: 0,
          ),
          child: isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(onPrimaryColor),
                  ),
                )
              : child,
        );
        break;
      case XrembyButtonStyle.ghost:
        current = TextButton(
          onPressed: isLoading ? null : onPressed,
          focusNode: focusNode,
          autofocus: autofocus,
          style: TextButton.styleFrom(
            foregroundColor: primaryColor,
            minimumSize: Size(width ?? 0, height),
            padding: padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: child,
        );
        break;
      case XrembyButtonStyle.outline:
        current = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          focusNode: focusNode,
          autofocus: autofocus,
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryColor,
            side: BorderSide(color: primaryColor.withValues(alpha: 0.5), width: 1.5),
            minimumSize: Size(width ?? 0, height),
            padding: padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: child,
        );
        break;
    }

    if (width != null) {
      return SizedBox(width: width, child: current);
    }
    return current;
  }
}
