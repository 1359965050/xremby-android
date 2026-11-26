import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';

/// iOS 风格的极致模糊容器 (Liquid Glass)
/// 
/// [高性能适配] 在 Windows 桌面端由于原生渲染瓶颈，会自动降级为渐变模拟方案，
/// 彻底避免 BackdropFilter 导致的黑屏崩溃。
class MobileIOSBlurContainer extends StatelessWidget {
  const MobileIOSBlurContainer({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.margin,
    this.border,
    this.backgroundColor,
    this.sigma = 30,
    this.width,
    this.height,
    this.shape,
    this.forceBlur = false,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BoxBorder? border;
  final Color? backgroundColor;
  final double sigma;
  final double? width;
  final double? height;
  final BoxShape? shape;
  final bool forceBlur;

  @override
  Widget build(BuildContext context) {
    final perfMode = context.select<SettingsCubit, UiPerformanceMode>(
        (c) => c.state.uiPerformanceMode);

    // 极限性能模式下跳过 BackdropFilter
    if (!forceBlur && perfMode == UiPerformanceMode.extremePerformance) {
      return _buildStableContainer();
    }

    final double finalSigma = perfMode == UiPerformanceMode.balanced ? sigma * 0.3 : sigma;

    return Container(
      margin: margin,
      width: width,
      height: height,
      child: ClipPath(
        clipper: shape == BoxShape.circle ? _CircleClipper() : null,
        child: ClipRRect(
          borderRadius: shape == BoxShape.circle
              ? BorderRadius.circular(width ?? 1000)
              : (borderRadius ?? BorderRadius.circular(16)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: finalSigma, sigmaY: finalSigma),
            child: _buildDecorativeContainer(),
          ),
        ),
      ),
    );
  }

  /// 适用于桌面端的稳定版容器（无滤镜，依靠渐变和阴影维持质感）
  Widget _buildStableContainer() => Container(
    margin: margin,
    width: width,
    height: height,
    padding: padding,
    decoration: BoxDecoration(
      color: backgroundColor ?? Colors.black.withValues(alpha: 0.8),
      borderRadius: shape == BoxShape.circle ? null : (borderRadius ?? BorderRadius.circular(16)),
      shape: shape ?? BoxShape.rectangle,
      border: border ??
          Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 0.5,
          ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.4),
          blurRadius: 20,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );

  /// 基础装饰容器
  Widget _buildDecorativeContainer() => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: backgroundColor ?? Colors.white.withValues(alpha: 0.03),
      borderRadius: shape == BoxShape.circle ? null : (borderRadius ?? BorderRadius.circular(16)),
      shape: shape ?? BoxShape.rectangle,
      border: border ??
          Border.all(
            color: Colors.white.withValues(alpha: 0.05),
            width: 0.5,
          ),
    ),
    child: child,
  );
}

class _CircleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()..addOval(Rect.fromLTWH(0, 0, size.width, size.height));
  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
