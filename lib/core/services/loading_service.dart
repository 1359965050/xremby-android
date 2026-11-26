import 'package:flutter/foundation.dart';

/// 全局加载状态级别
enum LoadingLevel {
  /// 无加载
  none,
  
  /// 静默加载 (通常用于后台 SWR 更新)
  silent,
  
  /// 线性加载 (用于页面非阻塞加载，如顶部进度条)
  linear,
  
  /// 模态加载 (用于阻塞式加载，如登录、切服、长耗时操作)
  modal,
}

/// [性能优化] 三级全局加载反馈服务
/// 
/// 遵循 Xremby 8px 原理与 iOS 风格设计。
class LoadingService {
  final ValueNotifier<LoadingLevel> level = ValueNotifier<LoadingLevel>(LoadingLevel.none);
  final ValueNotifier<String?> message = ValueNotifier<String?>(null);

  /// 开启加载
  void show(LoadingLevel newLevel, {String? msg}) {
    // 优先级提升逻辑：modal > linear > silent
    if (level.value.index < newLevel.index) {
      level.value = newLevel;
      message.value = msg;
    }
  }

  /// 关闭加载
  void hide() {
    level.value = LoadingLevel.none;
    message.value = null;
  }

  /// 快捷方法
  void showModal({String? msg}) => show(LoadingLevel.modal, msg: msg);
  void showLinear({String? msg}) => show(LoadingLevel.linear, msg: msg);
  void showSilent() => show(LoadingLevel.silent);
}
