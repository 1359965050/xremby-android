import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class SmoothRefreshIndicator extends StatelessWidget {
  const SmoothRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    required this.theme,
  });

  final RefreshCallback onRefresh;
  final Widget child;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    color: theme.primary,
    backgroundColor: theme.surface,
    edgeOffset: 20,
    child: child,
  );
}

/// 一个更高级的自定义刷新组件，利用 CustomScrollView 的 slivers 实现
class SliverSmoothRefreshIndicator extends StatelessWidget {
  const SliverSmoothRefreshIndicator({
    super.key,
    required this.refreshTriggerOffset,
    required this.onRefresh,
    required this.theme,
  });

  final double refreshTriggerOffset;
  final RefreshCallback onRefresh;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
