import 'package:flutter/material.dart';

/// 响应式布局构建器 (移动端专用)
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.mobileBuilder,
    this.desktopBuilder,
  });

  final WidgetBuilder mobileBuilder;
  final WidgetBuilder? desktopBuilder;

  @override
  Widget build(BuildContext context) => mobileBuilder(context);
}
