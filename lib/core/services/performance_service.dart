import 'dart:async';
import 'package:flutter/foundation.dart';

/// 全局性能管理服务 (Performance Service)
///
/// 用于管理及广播全局性的性能状态（如：是否正在快速滚动、是否正在调整窗口大小）。
/// 允许渲染敏感组件（如磨砂玻璃、动态阴影）根据这些状态进行自适应降级。
class PerformanceService {
  /// 是否正在快速滚动 (滚动速度 > 阙值)
  final ValueNotifier<bool> isScrollingFast = ValueNotifier(false);

  /// 只要在滚动就触发 (用于暂停背景动画等轻量减负)
  final ValueNotifier<bool> isAnyScrolling = ValueNotifier(false);

  /// 是否正在进行复杂的路由切换 (如 SharedAxisTransition)
  /// 用于在路由动画期间挂起底层所有视口的毛玻璃渲染
  final ValueNotifier<bool> isTransitioning = ValueNotifier(false);

  /// 是否正在调整窗口大小 (针对桌面端优化)
  final ValueNotifier<bool> isResizing = ValueNotifier(false);

  Timer? _scrollStopTimer;
  Timer? _resizeStopTimer;

  /// 更新滚动状态并配置自动重置 (防抖)
  void setScrollingFast(bool isFast) {
    // 即使不是快速滚动，也标记为正在滚动
    if (isFast && !isAnyScrolling.value) {
      isAnyScrolling.value = true;
    }

    if (isScrollingFast.value == isFast && isFast) {
      // 正在持续滚动，重置计时器
      _scrollStopTimer?.cancel();
      _scrollStopTimer = Timer(const Duration(milliseconds: 200), () {
        isScrollingFast.value = false;
        isAnyScrolling.value = false;
      });
      return;
    }
    
    if (isScrollingFast.value != isFast) {
      isScrollingFast.value = isFast;
      if (isFast) isAnyScrolling.value = true;
    }

    if (isFast) {
      _scrollStopTimer?.cancel();
      _scrollStopTimer = Timer(const Duration(milliseconds: 200), () {
        isScrollingFast.value = false;
        isAnyScrolling.value = false;
      });
    }
  }

  /// 标记正在滚动 (不一定达到快速标准)
  void notifyScrolling() {
    if (!isAnyScrolling.value) {
      isAnyScrolling.value = true;
    }
    _scrollStopTimer?.cancel();
    _scrollStopTimer = Timer(const Duration(milliseconds: 250), () {
      isAnyScrolling.value = false;
      isScrollingFast.value = false;
    });
  }

  /// 同步记录滚动活动 (Alias for notifyScrolling)
  void recordScroll() => notifyScrolling();

  /// 更新窗口缩放状态
  void setResizing(bool resizing) {
    if (isResizing.value != resizing) {
      isResizing.value = resizing;
    }

    if (resizing) {
      _resizeStopTimer?.cancel();
      _resizeStopTimer = Timer(const Duration(milliseconds: 150), () {
        isResizing.value = false;
      });
    }
  }

  void dispose() {
    isScrollingFast.dispose();
    isAnyScrolling.dispose();
    isTransitioning.dispose();
    isResizing.dispose();
    _scrollStopTimer?.cancel();
    _resizeStopTimer?.cancel();
  }
}
