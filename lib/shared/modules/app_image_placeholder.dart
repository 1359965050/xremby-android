import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// iOS 风格的统一图片占位符 & 错误组件
class AppImagePlaceholder extends StatelessWidget {
  const AppImagePlaceholder({
    super.key,
    this.width,
    this.height,
    this.icon,
    this.isError = false,
    this.borderRadius,
  });

  final double? width;
  final double? height;
  final IconData? icon;
  final bool isError;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    
    // 计算图标大小：取宽高的 30%，但不超过 48，不小于 20
    double iconSize = 24;
    if (width != null && width! > 0 && width!.isFinite) {
      iconSize = (width! * 0.3).clamp(20.0, 48.0);
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.surfaceVariant,
        borderRadius: borderRadius ?? BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon ?? (isError ? Icons.image_not_supported_rounded : Icons.image_rounded),
        size: iconSize,
        color: theme.onSurfaceVariant.withValues(alpha: isError ? 0.2 : 0.1),
      ),
    );
  }
}
