import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/shared/components/liquid_glass.dart';

/// iOS 风格的统一加载指示器
/// 
/// 结合了 CupertinoActivityIndicator 和 LiquidGlass 背景。
/// 严格遵循 8px 间距原则。
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.message,
    this.radius = 15,
    this.showBackground = false,
  });

  /// 加载提示文本
  final String? message;

  /// 指示器半径
  final double radius;

  /// 是否显示磨砂玻璃背景
  final bool showBackground;

  @override
  Widget build(BuildContext context) {
    final Widget indicator = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CupertinoActivityIndicator(radius: radius),
        if (message != null) ...[
          const SizedBox(height: 16), // 8 * 2
          Text(
            message!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ],
    );

    if (showBackground) {
      return Center(
        child: LiquidGlassContainer(
          padding: const EdgeInsets.all(24), // 8 * 3
          borderRadius: BorderRadius.circular(16), // iOS standard
          child: indicator,
        ),
      );
    }

    return Center(child: indicator);
  }
}

/// 快捷显示全局加载 Overlay 的方法 (可选实现)
/// 未来可扩展为基于 Overlay 的显示逻辑
