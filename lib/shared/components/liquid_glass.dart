import 'dart:ui';

import 'package:flutter/foundation.dart' as foundation;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 液态玻璃容器组件 (Liquid Glass Container)
///
/// 基于 BackdropFilter 实现 iOS 风格的磨砂玻璃效果。
/// 适用于：底部导航栏、搜索栏、弹窗背景等半静态区域。
///
/// 性能注意事项：
/// - 自动包裹 RepaintBoundary 隔离重绘
/// - 模糊半径默认 sigma: 20，不建议在滚动列表内使用
/// - 使用 clipBehavior 限制模糊范围
class LiquidGlassContainer extends StatelessWidget {
  const LiquidGlassContainer({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.blurSigma,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 0.5,
    this.shape = BoxShape.rectangle,
    this.boxShadow,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final double? blurSigma;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final BoxShape shape;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;

          final sigma = blurSigma ?? 12.0;
          final bgColor = backgroundColor ?? theme.liquidGlassColor;
          final bColor = borderColor ?? theme.liquidGlassBorderColor;
          final radius = borderRadius ?? BorderRadius.circular(20);

          // 针对多平台优化阴影开销
          final optimizedShadow =
              boxShadow ??
              [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ];

          return RepaintBoundary(
            child: Container(
              width: width,
              height: height,
              margin: margin,
              decoration: BoxDecoration(
                borderRadius: shape == BoxShape.rectangle ? radius : null,
                shape: shape,
                boxShadow: optimizedShadow,
              ),
              child: ClipRRect(
                borderRadius: shape == BoxShape.rectangle
                    ? radius
                    : BorderRadius.circular(1000),
                child: Builder(
                  builder: (context) {
                    final perfMode =
                        context.select<SettingsCubit, UiPerformanceMode>(
                      (c) => c.state.uiPerformanceMode,
                    );

                    // 性能模式分级计算
                    double finalSigma = sigma;
                    Color finalBgColor = bgColor;
                    bool forceDowngrade = false;

                    switch (perfMode) {
                      case UiPerformanceMode.extremePerformance:
                        forceDowngrade = true;
                        finalBgColor = bgColor.withValues(alpha: 0.95);
                        break;
                      case UiPerformanceMode.balanced:
                        finalSigma = sigma * 0.3; // 降低模糊强度减小计算量
                        finalBgColor = bgColor.withValues(alpha: 0.85);
                        break;
                      case UiPerformanceMode.high:
                        break;
                    }

                    return ValueListenableBuilder<bool>(
                      valueListenable: locator.performance.isResizing,
                      builder: (context, isResizing, _) =>
                          ValueListenableBuilder<bool>(
                        valueListenable: locator.performance.isAnyScrolling,
                        builder: (context, isScrolling, _) {
                          const bool isTest = foundation.kDebugMode;

                          final bool shouldDowngrade = forceDowngrade ||
                              (isResizing || isScrolling || finalSigma <= 0) &&
                                  !isTest;

                          if (shouldDowngrade || (isTest && finalSigma <= 0)) {
                            return Container(
                              padding: padding,
                              decoration: BoxDecoration(
                                color: finalBgColor.withValues(alpha: 0.92),
                                borderRadius: shape == BoxShape.rectangle
                                    ? radius
                                    : null,
                                shape: shape,
                                border: Border.all(
                                  color: bColor,
                                  width: borderWidth,
                                ),
                              ),
                              child: child,
                            );
                          }

                          return BackdropFilter(
                            filter: ImageFilter.blur(
                              sigmaX: finalSigma,
                              sigmaY: finalSigma,
                            ),
                            child: Container(
                              padding: padding,
                              decoration: BoxDecoration(
                                color: finalBgColor,
                                borderRadius: shape == BoxShape.rectangle
                                    ? radius
                                    : null,
                                shape: shape,
                                border: Border.all(
                                  color: bColor,
                                  width: borderWidth,
                                ),
                              ),
                              child: child,
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      );
}
