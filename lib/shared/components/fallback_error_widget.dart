import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/error/error_handler.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 统一的 Fallback 错误 Widget (iOS / Liquid Glass 风格)
///
/// 当发生未处理的异常或业务加载失败时显示友好的错误提示界面。
class FallbackErrorWidget extends StatelessWidget {
  const FallbackErrorWidget({
    required this.error,
    this.onRetry,
    this.title,
    this.compact = false,
    super.key,
  });

  /// 错误对象
  final Object? error;

  /// 重试回调
  final VoidCallback? onRetry;

  /// 自定义标题
  final String? title;

  /// 紧凑模式（用于列表项等小区域）
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final friendlyMessage = UserFriendlyError.getMessage(error);

    if (compact) {
      return _buildCompact(theme, friendlyMessage);
    }

    return _buildFull(theme, friendlyMessage);
  }

  /// 紧凑模式 - 用于列表项等小区域 (iOS 通条风格)
  Widget _buildCompact(AppTheme theme, String message) => LiquidGlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: theme.error, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: theme.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(width: 8),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                onPressed: onRetry,
                child: Icon(Icons.refresh_rounded, color: theme.primary, size: 22),
              ),
            ],
          ],
        ),
      );

  /// 完整模式 - 页面级错误 (iOS 磨砂居中卡片风格)
  Widget _buildFull(AppTheme theme, String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: LiquidGlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            borderRadius: BorderRadius.circular(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 错误图标 (iOS SF Symbols Style)
                Icon(
                  Icons.report_gmailerrorred_rounded,
                  size: 56,
                  color: theme.error.withValues(alpha: 0.9),
                ),
                const SizedBox(height: 24),

                // 标题
                Text(
                  title ?? '出错了',
                  style: TextStyle(
                    color: theme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                // 错误信息
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.onSurface.withValues(alpha: 0.6),
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 32),

                // 重试按钮 (iOS 大按钮风格)
                if (onRetry != null)
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: theme.primary,
                      borderRadius: BorderRadius.circular(16),
                      onPressed: onRetry,
                      child: const Text(
                        '重新加载',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                // 调试模式详细信息
                if (kDebugMode) ...[
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Debug Info: $error',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: theme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );

  // --- 静态辅助方法 (从 ErrorDisplay 迁移并优化) ---

  /// 显示 iOS 风格的错误 SnackBar
  static void showSnackBar(BuildContext context, dynamic error) {
    final message = UserFriendlyError.getMessage(error);
    final theme = locator<ThemeManager>().current;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: LiquidGlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderRadius: BorderRadius.circular(16),
          backgroundColor: theme.error.withValues(alpha: 0.9),
          child: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 显示 iOS 风格的错误对话框
  static Future<void> showSimpleDialog(
    BuildContext context,
    dynamic error, {
    String? title,
  }) {
    final message = UserFriendlyError.getMessage(error);
    return showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title ?? '提示'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(message),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('确定'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

/// 全局 ErrorWidget.builder 插件
Widget buildGlobalErrorWidget(FlutterErrorDetails details) =>
    FallbackErrorWidget(error: details.exception, title: '界面渲染出错');
