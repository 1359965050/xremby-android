import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// 画中画 (PiP) 服务
///
/// 提供跨平台的画中画功能接口
/// - Android: 通过平台通道调用原生 PiP API
/// - Windows: 暂不支持，预留接口
class PipService {
  static const MethodChannel _channel = MethodChannel(
    'com.xianren.xremby/pip',
  );

  static final StreamController<bool> _statusController = StreamController<bool>.broadcast();
  static bool _isInPipMode = false;

  /// 当前是否处于画中画模式（由原生事件同步）
  static bool get isInPipMode => _isInPipMode;
  
  /// 监听画中画状态变化
  static Stream<bool> get onPipModeChanged => _statusController.stream;

  /// 初始化服务并设置原生监听器
  static void init() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPipModeChanged') {
        final bool? isInPip = call.arguments as bool?;
        if (isInPip != null) {
          _isInPipMode = isInPip;
          _statusController.add(isInPip);
        }
      }
    });
  }

  /// 检查当前平台是否支持 PiP
  static Future<bool> isSupported() async {
    if (Platform.isAndroid) {
      try {
        final result = await _channel.invokeMethod<bool>('isPipSupported');
        return result ?? false;
      } catch (e) {
        return false;
      }
    }
    // Windows/其他平台暂不支持
    return false;
  }

  /// 进入画中画模式
  ///
  /// [aspectRatio] 视频宽高比，默认 16:9
  /// 返回 true 表示成功进入 PiP 模式
  static Future<bool> enterPip({double aspectRatio = 16 / 9}) async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _channel.invokeMethod<bool>('enterPip', {
        'aspectRatio': aspectRatio,
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// 检查当前是否处于 PiP 模式
  static Future<bool> isPipActive() async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _channel.invokeMethod<bool>('isPipActive');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
}
