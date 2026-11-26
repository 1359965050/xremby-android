import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

import 'package:xremby/shared/utils/image_preloader.dart';

/// 滚动状态管理器，用于跟踪滚动状态并通知图片加载组件
class ScrollStateManager {
  factory ScrollStateManager() => _instance;
  
  ScrollStateManager._internal();
  static final ScrollStateManager _instance = ScrollStateManager._internal();
  
  /// 当前是否正在快速滚动
  bool _isScrollingFast = false;
  
  /// 快速滚动的回调列表
  final List<VoidCallback> _scrollCallbacks = [];
  
  /// 获取当前滚动状态
  bool get isScrollingFast => _isScrollingFast;
  
  /// 设置滚动状态
  set isScrollingFast(bool value) {
    if (_isScrollingFast != value) {
      _isScrollingFast = value;
      // 桥接智能预加载器：快速滑动时挂起，停止时恢复
      if (value) {
        ImagePreloadScheduler.instance.pause();
      } else {
        ImagePreloadScheduler.instance.resume();
      }
      _notifyCallbacks();
    }
  }
  
  /// 注册滚动状态变化回调
  void registerCallback(VoidCallback callback) {
    _scrollCallbacks.add(callback);
  }
  
  /// 取消注册滚动状态变化回调
  void unregisterCallback(VoidCallback callback) {
    _scrollCallbacks.remove(callback);
  }
  
  /// 通知所有回调
  void _notifyCallbacks() {
    for (final callback in _scrollCallbacks) {
      callback();
    }
  }
  
  /// 重置所有状态
  void reset() {
    _isScrollingFast = false;
    _notifyCallbacks();
  }
}

/// 滚动控制器扩展，用于自动管理滚动状态
/// 使用方法：
/// final controller = ScrollController();
/// controller.autoManageScrollState();
extension ScrollControllerExtension on ScrollController {
  /// 自动管理滚动状态
  void autoManageScrollState() {
    // 设置一个定时器，用于在滚动停止后重置滚动状态
    Timer? scrollTimer;
    
    addListener(() {
      // 只要滚动位置在变化，就认为正在快速滚动
      ScrollStateManager().isScrollingFast = true;
      
      // 清除之前的定时器
      scrollTimer?.cancel();
      
      // 设置一个新的定时器，100ms后如果没有新的滚动事件，就认为滚动已停止
      scrollTimer = Timer(const Duration(milliseconds: 100), () {
        ScrollStateManager().isScrollingFast = false;
      });
    });
  }
}
