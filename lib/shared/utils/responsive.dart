import 'package:flutter/material.dart';

/// 响应式布局工具 (移动端专用)
class Responsive {
  /// 是否为桌面端设备 (在移动端项目中固定为 false)
  static bool get isDesktopDevice => false;

  /// 是否为移动端设备 (在移动端项目中固定为 true)
  static bool get isMobileDevice => true;

  /// 判断当前是否应展示移动端布局
  static bool isMobile(BuildContext context) => true;

  /// 判断当前是否应展示桌面端布局
  static bool isDesktop(BuildContext context) => false;
}
