import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/player/core/base_video_engine.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';

/// [渲染修复版] Media Kit 播放内核
/// 解决“能看到轨道但显示不出内容”的渲染冲突问题
class MediaKitEngine implements BaseVideoEngine {
  Player? _player;
  bool _isInitialized = false;

  @override
  Player get internalPlayer => _player!;

  @override
  bool get isInitialized => _isInitialized;

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;
    _player = Player(
      configuration: const PlayerConfiguration(
        logLevel: kDebugMode ? MPVLogLevel.info : MPVLogLevel.error,
      ),
    );
    
    final settings = locator<SettingsCubit>().state;
    _prepareFonts(); 

    if (kDebugMode) {
      _player!.stream.log.listen((event) {
        debugPrint('🎵 [MPV] ${event.prefix}: ${event.level} - ${event.text}');
      });
    }
    
    if (_player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;

      // 1. 基础渲染与硬件解码
      await native.setProperty('vo', 'gpu');
      await native.setProperty('gpu-context', 'android');
      String hwDecVal = 'no';
      if (settings.hwDec == HwDecType.mediacodec) hwDecVal = 'mediacodec';
      if (settings.hwDec == HwDecType.autoSafe) hwDecVal = 'auto-safe';
      await native.setProperty('hwdec', hwDecVal);
      
      // 2. 字幕渲染管线配置
      await native.setProperty('sub-visibility', 'yes');
      await native.setProperty('sub-auto', 'all');         
      await native.setProperty('sub-ass-shaper', 'complex'); 
      await native.setProperty('embeddedfonts', settings.isEmbeddedFontsEnabled ? 'yes' : 'no');    
      
      // 关键：混合模式设置 (部分设备设为 yes 可解决渲染层级问题，部分设备设为 no 可提高清晰度)
      await native.setProperty('blend-subtitles', settings.isSubtitleBlendingEnabled ? 'yes' : 'no'); 
      await native.setProperty('sub-ass-override', settings.subAssOverride);
      await native.setProperty('sub-use-margins', 'no');  
      
      // 3. 字体保底方案 (解决找不到字体不渲染的问题)
      await native.setProperty('sub-font-provider', 'auto'); 
      await native.setProperty('sub-font', 'sans-serif'); 
      await native.setProperty('sub-color', '#FFFFFF');  
      await native.setProperty('sub-font-size', '110');  
      
      // 4. MKV 与探测增强 (优化内封字幕缓冲)
      await native.setProperty('demuxer-mkv-subtitle-preroll', 'yes');
      await native.setProperty('demuxer-mkv-subtitle-preroll-secs', '5'); // 限制回溯到 5s，减少 Seek 后字幕重建耗时并符合开发规范
      await native.setProperty('probesize', '4M'); // 从 32M 降至 4M，大幅减少起播探测数据量
      
      // 5. 缓冲与秒播优化
      await native.setProperty('cache', 'yes');
      await native.setProperty('cache-secs', '120'); // 最多缓存 120 秒的前向数据
      await native.setProperty('cache-pause-initial', 'no'); // 起播零等待：真正启用无等待起播解码
      await native.setProperty('cache-pause-wait', '1'); // 缓冲恢复仅需 1 秒数据即继续播放
      await native.setProperty('demuxer-max-bytes', '${settings.maxCacheSizeMb * 1024 * 1024}');
      await native.setProperty('demuxer-max-back-bytes', '${(settings.maxCacheSizeMb / 4).floor() * 1024 * 1024}'); // 回读缓存
      await native.setProperty('demuxer-readahead-secs', '30'); // 预读设为 30s，平滑网络波动并加快起播响应
      await native.setProperty('demuxer-thread', 'yes'); // 启用独立解复用线程
      await native.setProperty('network-timeout', '15'); // 网络超时 15s，防止切网后死连接长时间卡死
      await native.setProperty(
        'stream-lavf-o',
        'reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1,reconnect_delay_max=3',
      ); // 允许 FFmpeg 在网络波动或切网后自动重连 HTTP 流
      await native.setProperty('video-sync', 'audio');
      
      // 6. SSL/TLS 证书校验配置
      // 默认允许非信任来源证书，以保证各种自签名或已过期直链媒体流的连通性
      await native.setProperty('tls-verify', 'no');
    }
    
    _isInitialized = true;
  }

  Future<void> _prepareFonts() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fontsDir = Directory('${dir.path}/fonts');
      if (!fontsDir.existsSync()) fontsDir.createSync(recursive: true);
      
      final fontFile = File('${fontsDir.path}/8SXCSOPH.ttf');
      if (!fontFile.existsSync()) {
        final data = await rootBundle.load('assets/fonts/8SXCSOPH.ttf');
        fontFile.writeAsBytesSync(data.buffer.asUint8List());
      }
    } catch (_) {}
  }

  @override
  Future<void> open(String url, {Map<String, String>? headers, Duration? startTime}) async {
    await _player?.open(Media(url, httpHeaders: headers, start: startTime));
  }

  @override Future<void> play() async => _player?.play();
  @override Future<void> pause() async => _player?.pause();
  @override Future<void> stop() async => _player?.stop();
  @override Future<void> seek(Duration position) async => _player?.seek(position);
  @override Future<void> setRate(double rate) async => _player?.setRate(rate);
  @override Future<void> setVolume(double volume) async => _player?.setVolume(volume);

  @override
  Future<void> dispose() async {
    await _player?.dispose();
    _isInitialized = false;
  }

  @override
  Future<void> setHardwareDecoding(HwDecType type) async {
    if (_isInitialized && _player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;
      String val = 'auto-safe';
      if (type == HwDecType.mediacodec) val = 'mediacodec';
      if (type == HwDecType.no) val = 'no';
      await native.setProperty('hwdec', val);
    }
  }

  @override
  Future<void> setSubtitleBlending(bool enabled) async {
    if (_isInitialized && _player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;
      await native.setProperty('blend-subtitles', enabled ? 'yes' : 'no');
    }
  }

  @override
  Future<void> setEmbeddedFonts(bool enabled) async {
    if (_isInitialized && _player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;
      await native.setProperty('embeddedfonts', enabled ? 'yes' : 'no');
    }
  }

  @override
  Future<void> setSubAssOverride(String mode) async {
    if (_isInitialized && _player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;
      await native.setProperty('sub-ass-override', mode);
    }
  }

  @override
  Future<void> addExternalSubtitle(
    String uri, {
    String? title,
    String? language,
  }) async {
    if (!_isInitialized || _player == null || uri.isEmpty) return;
    await _player!.setSubtitleTrack(
      SubtitleTrack.uri(uri, title: title, language: language),
    );
  }

  @override
  Future<void> setVideoAspectOverride(String aspect) async {
    if (_isInitialized && _player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;
      await native.setProperty('video-aspect-override', aspect);
    }
  }

  @override Stream<Duration> get positionStream => _player!.stream.position;
  @override Stream<Duration> get durationStream => _player!.stream.duration;
  @override Stream<bool> get playingStream => _player!.stream.playing;
  @override Stream<bool> get bufferingStream => _player!.stream.buffering;
  @override Stream<bool> get completedStream => _player!.stream.completed;
  @override Stream<String> get errorStream => _player!.stream.error;
  @override Stream<void> get tracksStream => _player!.stream.tracks;
  @override Stream<double> get rateStream => _player!.stream.rate;

  @override
  Future<double> getNetworkSpeedBytesPerSec() async {
    if (!_isInitialized || _player == null) return 0.0;
    if (_player!.platform is NativePlayer) {
      try {
        final native = _player!.platform as NativePlayer;
        final raw = await native.getProperty('cache-speed');
        final parsed = double.tryParse(raw.trim());
        if (parsed != null && parsed >= 0) return parsed;
      } catch (_) {}
    }
    return 0.0;
  }

  @override
  Future<PlaybackStats> getPlaybackStats() async {
    if (!_isInitialized || _player == null) return const PlaybackStats();

    var width = _player!.state.width ?? 0;
    var height = _player!.state.height ?? 0;
    var videoCodec = _player!.state.track.video.codec ?? '--';
    var audioCodec = _player!.state.track.audio.codec ?? '--';
    var hwdecCurrent = '--';
    var bufferDuration = 0.0;
    var speedBytes = 0.0;
    var droppedFrames = 0;
    var fps = 0.0;

    if (_player!.platform is NativePlayer) {
      final native = _player!.platform as NativePlayer;
      Future<String> safeProp(String name) async {
        try {
          return (await native.getProperty(name)).trim();
        } catch (_) {
          return '';
        }
      }

      final values = await Future.wait<String>([
        safeProp('video-params/w'),
        safeProp('video-params/h'),
        safeProp('video-codec'),
        safeProp('audio-codec-name'),
        safeProp('hwdec-current'),
        safeProp('demuxer-cache-duration'),
        safeProp('cache-speed'),
        safeProp('frame-drop-count'),
        safeProp('decoder-frame-drop-count'),
        safeProp('estimated-vf-fps'),
      ]);

      final parsedW = int.tryParse(values[0]);
      final parsedH = int.tryParse(values[1]);
      if (parsedW != null && parsedW > 0) width = parsedW;
      if (parsedH != null && parsedH > 0) height = parsedH;
      if (values[2].isNotEmpty) videoCodec = values[2];
      if (values[3].isNotEmpty) audioCodec = values[3];
      if (values[4].isNotEmpty) hwdecCurrent = values[4];
      bufferDuration = double.tryParse(values[5]) ?? 0.0;
      speedBytes = double.tryParse(values[6]) ?? 0.0;
      final voDrops = int.tryParse(values[7]) ?? 0;
      final decDrops = int.tryParse(values[8]) ?? 0;
      droppedFrames = voDrops + decDrops;
      fps = double.tryParse(values[9]) ?? 0.0;
    }

    return PlaybackStats(
      videoWidth: width,
      videoHeight: height,
      videoCodec: videoCodec,
      audioCodec: audioCodec,
      hwdecCurrent: hwdecCurrent,
      demuxerCacheDuration: bufferDuration < 0 ? 0.0 : bufferDuration,
      networkSpeedBytesPerSec: speedBytes < 0 ? 0.0 : speedBytes,
      droppedFrames: droppedFrames < 0 ? 0 : droppedFrames,
      fps: fps < 0 ? 0.0 : fps,
    );
  }

  @override
  PlaybackSnapshot get snapshot => PlaybackSnapshot(
    position: _player!.state.position,
    isPlaying: _player!.state.playing,
    rate: _player!.state.rate,
    volume: _player!.state.volume,
  );
}
