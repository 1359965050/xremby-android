import 'package:flutter/material.dart';

/// 一个简单的装饰器，仅在 Windows 桌面端非全屏模式下添加 36px 的顶部内边距
/// 用于那些不适合直接使用 XrembyAppBar 的自定义头部页面
class XrembyWindowPadding extends StatelessWidget {
  const XrembyWindowPadding({
    super.key,
    required this.child,
    this.includeMobileSafeArea = true,
  });

  final Widget child;
  final bool includeMobileSafeArea;

  @override
  Widget build(BuildContext context) {
    final double mobilePadding = includeMobileSafeArea ? MediaQuery.paddingOf(context).top : 0.0;
    
    return Padding(
      padding: EdgeInsets.only(top: mobilePadding),
      child: child,
    );
  }
}
