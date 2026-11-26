import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart' as mk;
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/player/core/base_video_engine.dart';
import 'package:xremby/features/player/core/media_kit_engine.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';

/// 极简播放引擎 (Nexus 纯 MPV 版)
class VideoEngine extends ChangeNotifier {
  BaseVideoEngine? _engine;
  mk.VideoController? _mediaKitController;
  
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  BaseVideoEngine get engine => _engine ?? (throw StateError('Engine not initialized'));

  /// 获取用于 UI 渲染的控制器
  dynamic get controllerOrNull {
    if (!isInitialized) return null;
    return engine.internalPlayer;
  }

  /// 初始化引擎
  Future<void> ensureInitialized() async {
    if (_isInitialized && _engine is MediaKitEngine) return;
    
    // 如果已有引擎，先释放
    await _engine?.dispose();
    
    _engine = MediaKitEngine();
    await _engine!.initialize();
    // [关键] 持久化缓存控制器，防止由于 Provider 导致的 UI 重绘产生闪烁
    _mediaKitController = mk.VideoController(_engine!.internalPlayer as Player);
    
    _isInitialized = true;
    notifyListeners();
  }

  /// [代理] 设置硬件解码模式
  Future<void> setHardwareDecoding(HwDecType type) async {
    if (_isInitialized) {
      await _engine?.setHardwareDecoding(type);
    }
  }

  /// 统一的视频渲染组件构建
  Widget buildVideoWidget(
    BuildContext context, {
    Key? key,
    BoxFit fit = BoxFit.contain,
    double? aspectRatio,
  }) {
    if (!_isInitialized) return const SizedBox.shrink();

    if (_mediaKitController != null) {
      final video = mk.Video(
        key: const ValueKey('Nexus_Video_Surface'),
        controller: _mediaKitController!,
        controls: (state) => const SizedBox.shrink(),
        subtitleViewConfiguration: const mk.SubtitleViewConfiguration(
          style: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Color(0xFFFFFFFF),
            shadows: [
              Shadow(blurRadius: 8, offset: Offset(2, 2)),
            ],
          ),
        ),
        fit: aspectRatio != null ? BoxFit.fill : fit,
      );

      return Focus(
        key: key,
        canRequestFocus: false,
        descendantsAreFocusable: false,
        child: aspectRatio != null
            ? Center(
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: video,
                ),
              )
            : video,
      );
    }

    return const ColoredBox(color: Color(0xFF000000));
  }

  @override
  @mustCallSuper
  void dispose() {
    locator.logger.i('🧹 [VideoEngine] 释放播放器资源', tag: 'VideoEngine');
    _engine?.dispose();
    _mediaKitController = null;
    _engine = null;
    _isInitialized = false;
    super.dispose();
  }
}
