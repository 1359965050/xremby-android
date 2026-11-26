import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 画中画控制器
///
/// 提供画中画 (Picture-in-Picture) 功能的跨平台封装。
/// 当前支持 Android 平台，桌面端暂不支持。
class PipController extends ChangeNotifier {
  factory PipController() => _instance;
  PipController._internal();
  static final PipController _instance = PipController._internal();

  final LogService _logger = LogService();

  // 平台通道
  static const _channel = MethodChannel('xianren_emby/pip');

  // 状态
  bool _isInPipMode = false;
  bool _isPipAvailable = false;
  bool _isEnabled = true; // 用户偏好设置

  // Getters
  bool get isInPipMode => _isInPipMode;
  bool get isPipAvailable => _isPipAvailable && _isEnabled;
  bool get isEnabled => _isEnabled;

  /// 检查画中画是否可用
  ///
  /// 仅在 Android 8.0+ (API 26+) 上可用
  Future<bool> checkAvailability() async {
    if (!Platform.isAndroid) {
      _isPipAvailable = false;
      return false;
    }

    try {
      final result = await _channel.invokeMethod<bool>('isPipAvailable');
      _isPipAvailable = result ?? false;
      _logger.i('画中画可用性: $_isPipAvailable', tag: 'PipController');
      return _isPipAvailable;
    } catch (e) {
      _logger.w('画中画检查失败: $e', tag: 'PipController');
      _isPipAvailable = false;
      return false;
    }
  }

  /// 进入画中画模式
  ///
  /// [aspectRatio] 画中画窗口的宽高比，默认 16:9
  Future<bool> enterPipMode({double aspectRatio = 16 / 9}) async {
    if (!isPipAvailable) {
      _logger.w('画中画不可用', tag: 'PipController');
      return false;
    }

    try {
      final result = await _channel.invokeMethod<bool>('enterPipMode', {
        'aspectRatioNumerator': (aspectRatio * 100).toInt(),
        'aspectRatioDenominator': 100,
      });

      if (result == true) {
        _isInPipMode = true;
        notifyListeners();
        _logger.i('进入画中画模式', tag: 'PipController');
      }

      return result ?? false;
    } catch (e) {
      _logger.e('进入画中画失败', error: e, tag: 'PipController');
      return false;
    }
  }

  /// 自动进入画中画模式
  ///
  /// 当用户按下 Home 键时自动进入画中画
  Future<void> setAutoEnterEnabled(bool enabled) async {
    if (!Platform.isAndroid) return;

    try {
      await _channel.invokeMethod('setAutoEnterEnabled', {'enabled': enabled});
      _logger.d('自动画中画: $enabled', tag: 'PipController');
    } catch (e) {
      _logger.w('设置自动画中画失败: $e', tag: 'PipController');
    }
  }

  /// 更新画中画参数
  ///
  /// 例如在视频尺寸变化时更新宽高比
  Future<void> updatePipParams({double? aspectRatio}) async {
    if (!_isInPipMode || !Platform.isAndroid) return;

    try {
      await _channel.invokeMethod('updatePipParams', {
        if (aspectRatio != null)
          'aspectRatioNumerator': (aspectRatio * 100).toInt(),
        if (aspectRatio != null) 'aspectRatioDenominator': 100,
      });
    } catch (e) {
      _logger.w('更新画中画参数失败: $e', tag: 'PipController');
    }
  }

  /// 设置启用/禁用画中画
  void setEnabled(bool enabled) {
    if (_isEnabled != enabled) {
      _isEnabled = enabled;
      notifyListeners();
      _logger.i('画中画功能: ${enabled ? "启用" : "禁用"}', tag: 'PipController');
    }
  }

  /// 处理画中画模式变化回调
  ///
  /// 应在 Android 原生代码中调用此方法
  void onPipModeChanged(bool isInPipMode) {
    if (_isInPipMode != isInPipMode) {
      _isInPipMode = isInPipMode;
      notifyListeners();
      _logger.d('画中画模式变化: $isInPipMode', tag: 'PipController');
    }
  }

  /// 初始化
  Future<void> init() async {
    await checkAvailability();

    // 设置平台回调
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPipModeChanged') {
        final isInPip = call.arguments as bool? ?? false;
        onPipModeChanged(isInPip);
      }
    });
  }
}
