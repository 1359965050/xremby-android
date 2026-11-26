import 'package:flutter/material.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';

/// 统一的加载状态组件
///
/// 支持加载样式：
/// 1. 默认加载指示器（AppLoadingIndicator - iOS 风格）
class LoadingStateWidget extends StatelessWidget {
  const LoadingStateWidget({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
    this.showBackground = false,
  });

  /// 是否正在加载
  final bool isLoading;

  /// 子组件（加载完成后显示）
  final Widget child;

  /// 加载提示消息
  final String? message;

  /// 是否显示磨砂背景 (iOS 风格)
  final bool showBackground;

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    return AppLoadingIndicator(
      message: message,
      showBackground: showBackground,
    );
  }
}
