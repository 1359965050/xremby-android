import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// Xremby 统一排版系统
class XrembyTypography {
  XrembyTypography._();

  /// 大标题样式 (iOS Large Title 风格)
  /// 字号使用全局标准字号 (24px)
  static TextStyle title(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    final theme = Theme.of(context);
    
    return TextStyle(
      fontSize: AppTheme.defaultLargeTitleFontSize,
      fontWeight: fontWeight ?? FontWeight.w800,
      color: color ?? theme.colorScheme.onSurface,
      letterSpacing: -0.5,
      height: 1.2,
    );
  }

  /// 副标题样式
  static TextStyle subtitle(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: color ?? theme.colorScheme.onSurface,
      letterSpacing: -0.2,
    );
  }

  /// 正文样式
  static TextStyle body(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.normal,
      color: color ?? theme.colorScheme.onSurface,
    );
  }

  /// 说明文字样式
  static TextStyle caption(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.normal,
      color: color ?? theme.colorScheme.onSurfaceVariant,
    );
  }
}
