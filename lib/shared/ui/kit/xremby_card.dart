import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

enum XrembyCardVariant {
  glass,
  solid,
}

class XrembyCard extends StatelessWidget {
  const XrembyCard({
    super.key,
    required this.child,
    this.variant = XrembyCardVariant.solid,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final XrembyCardVariant variant;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final radius = borderRadius ?? BorderRadius.circular(20);
    
    Widget current;
    
    if (variant == XrembyCardVariant.glass) {
      current = LiquidGlassContainer(
        borderRadius: radius,
        padding: padding,
        margin: margin,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        child: child,
      );
    } else {
      current = Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: backgroundColor ?? theme.surface,
          borderRadius: radius,
          border: Border.all(
            color: borderColor ?? theme.onSurface.withValues(alpha: 0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: theme.onSurface.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );
    }

    if (onTap != null) {
      return Padding(
        padding: margin ?? EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            child: variant == XrembyCardVariant.glass
                ? LiquidGlassContainer(
                    borderRadius: radius,
                    padding: padding,
                    backgroundColor: backgroundColor,
                    borderColor: borderColor,
                    child: child,
                  )
                : Container(
                    padding: padding,
                    decoration: BoxDecoration(
                      color: backgroundColor ?? theme.surface,
                      borderRadius: radius,
                      border: Border.all(
                        color: borderColor ?? theme.onSurface.withValues(alpha: 0.1),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.onSurface.withValues(alpha: 0.03),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: child,
                  ),
          ),
        ),
      );
    }

    return current;
  }
}
