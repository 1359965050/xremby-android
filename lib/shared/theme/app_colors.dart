import 'package:flutter/material.dart';

/// 应用颜色常量 (iOS 系统色板)
///
/// 统一管理应用中使用的所有颜色常量，对齐 Apple Human Interface Guidelines。
/// 使用示例：`AppColors.cardBackground`
abstract final class AppColors {
  // ==================== 背景颜色 (iOS Dark Mode) ====================

  /// 主背景色 - 纯黑 (iOS Pure Black)
  static const Color background = Color(0xFF000000);

  /// 次级背景色 - 系统灰 (iOS Secondary System Background)
  static const Color backgroundSecondary = Color(0xFF1C1C1E);

  /// 卡片背景色 (iOS Elevated Surface)
  static const Color cardBackground = Color(0xFF1C1C1E);

  /// 卡片背景变体 (iOS Tertiary System Fill)
  static const Color cardBackgroundVariant = Color(0xFF2C2C2E);

  /// 表面颜色 (iOS System Background - Elevated)
  static const Color surface = Color(0xFF1C1C1E);

  /// 表面变体 (iOS Grouped Background)
  static const Color surfaceVariant = Color(0xFF2C2C2E);

  // ==================== 播放器相关 ====================

  /// 播放器遮罩层
  static const Color playerOverlay = Color(0xFF000000);

  /// 缓冲指示器背景
  static const Color bufferingBackground = Color(0xFF1C1C1E);

  /// 缓冲指示器背景变体
  static const Color bufferingBackgroundVariant = Color(0xFF2C2C2E);

  // ==================== 主题色 (iOS System Colors) ====================

  /// 主色 - iOS 系统蓝
  static const Color primary = Color(0xFF007AFF);

  /// 次要色 - iOS 系统紫
  static const Color secondary = Color(0xFF5856D6);

  /// 强调色 - iOS 系统橙
  static const Color accent = Color(0xFFFF9500);

  /// 错误色 - iOS 系统红
  static const Color error = Color(0xFFFF3B30);

  // ==================== 辅助方法 ====================

  /// 获取带透明度的卡片背景渐变
  static LinearGradient get cardGradient => const LinearGradient(
    colors: [cardBackground, cardBackgroundVariant],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// 获取缓冲指示器渐变
  static LinearGradient get bufferingGradient => const LinearGradient(
    colors: [bufferingBackground, bufferingBackgroundVariant],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
