import 'package:flutter/widgets.dart';

/// 用于控制主导航栏显示/隐藏的通知
class ToggleNavigationNotification extends Notification {
  const ToggleNavigationNotification(this.isVisible);
  final bool isVisible;
}

/// 用于切换底部导航标签的通知
class SwitchTabNotification extends Notification {
  const SwitchTabNotification(this.index);
  final int index;
}
