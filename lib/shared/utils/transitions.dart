import 'package:flutter/material.dart';

/// 通用滑动切换动画逻辑
/// 
/// 用于 showGeneralDialog 或自定义路由中，提供高性能的平滑切入效果。
Widget slideTransition(
  BuildContext context,
  Animation<double> animation1,
  Animation<double> animation2,
  Widget child, {
  AxisDirection direction = AxisDirection.up,
}) {
  Offset begin;
  switch (direction) {
    case AxisDirection.up:
      begin = const Offset(0, 1);
      break;
    case AxisDirection.down:
      begin = const Offset(0, -1);
      break;
    case AxisDirection.left:
      begin = const Offset(1, 0);
      break;
    case AxisDirection.right:
      begin = const Offset(-1, 0);
      break;
  }

  return SlideTransition(
    position: Tween<Offset>(
      begin: begin,
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: animation1,
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInQuart,
      ),
    ),
    child: child,
  );
}
