import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 统一管理移动端全屏状态和系统 UI (移动端专用)
class WindowManagerService extends ChangeNotifier {
  WindowManagerService() {
    _init();
  }

  bool _isFullScreen = false;
  bool get isFullScreen => _isFullScreen;

  // 移动端暂不涉及最大化/最小化等桌面端状态
  bool get isMaximized => false;
  bool get isMinimized => false;
  bool get isFocused => true;
  bool get isResizing => false;

  Future<void> _init() async {
    // 移动端初次默认为普通模式 (竖屏)
    _isFullScreen = false;
    _applyMobileSystemUI(false);
    _safeNotifyListeners();
  }


  void _updateFullScreen(bool val) {
    if (_isFullScreen != val) {
      _isFullScreen = val;
      _safeNotifyListeners();
    }
  }

  void _safeNotifyListeners() {
    if (!hasListeners) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (hasListeners) {
        notifyListeners();
      }
    });
  }

  bool _isFullScreenBusy = false;

  /// 切换全屏状态
  Future<void> toggleFullScreen() async {
    await setFullScreen(!_isFullScreen);
  }

  /// 设置全屏状态
  Future<void> setFullScreen(bool value) async {
    if (_isFullScreen == value || _isFullScreenBusy) return;

    _isFullScreenBusy = true;
    try {
      _isFullScreen = value;
      _safeNotifyListeners();
      _applyMobileSystemUI(value);
    } finally {
      Future.microtask(() => _isFullScreenBusy = false);
    }
  }
  
  /// 恢复系统默认 UI
  void restoreMobileSystemUINormal() {
    _applyMobileSystemUI(false);
    _updateFullScreen(false);
  }

  void _applyMobileSystemUI(bool fullscreen) {
    if (fullscreen) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
      ));
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ));
    }
  }
}
