import 'package:xremby/features/settings/logic/settings_state.dart';

/// 播放器画面显示比例与裁剪模式
enum VideoAspectMode {
  contain,
  cover,
  fill,
  ratio16x9,
  original,
}

/// 播放器实时性能与解码诊断统计 (Stats for Nerds)
class PlaybackStats {
  const PlaybackStats({
    this.videoWidth = 0,
    this.videoHeight = 0,
    this.videoCodec = '--',
    this.audioCodec = '--',
    this.hwdecCurrent = '--',
    this.demuxerCacheDuration = 0.0,
    this.networkSpeedBytesPerSec = 0.0,
    this.droppedFrames = 0,
    this.fps = 0.0,
  });

  final int videoWidth;
  final int videoHeight;
  final String videoCodec;
  final String audioCodec;
  final String hwdecCurrent;
  final double demuxerCacheDuration;
  final double networkSpeedBytesPerSec;
  final int droppedFrames;
  final double fps;

  String get resolutionLabel =>
      (videoWidth > 0 && videoHeight > 0) ? '${videoWidth}x$videoHeight' : '--';
}

/// 播放器内核抽象基类 - 极简回归版
abstract class BaseVideoEngine {
  bool get isInitialized;
  dynamic get internalPlayer;

  Future<void> initialize();
  Future<void> dispose();
  
  Future<void> open(String url, {Map<String, String>? headers, Duration? startTime});
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setRate(double rate);
  Future<void> setVolume(double volume);
  
  Future<void> setHardwareDecoding(HwDecType type);
  Future<void> setSubtitleBlending(bool enabled);
  Future<void> setEmbeddedFonts(bool enabled);
  Future<void> setSubAssOverride(String mode);
  Future<void> addExternalSubtitle(
    String uri, {
    String? title,
    String? language,
  }) async {}
  Future<void> setVideoAspectOverride(String aspect) async {}

  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<bool> get completedStream;
  Stream<String> get errorStream;
  Stream<void> get tracksStream;
  Stream<double> get rateStream;

  Future<double> getNetworkSpeedBytesPerSec() async => 0.0;
  Future<PlaybackStats> getPlaybackStats() async => const PlaybackStats();

  PlaybackSnapshot get snapshot;
}

class PlaybackSnapshot {
  const PlaybackSnapshot({
    required this.position,
    required this.isPlaying,
    required this.rate,
    required this.volume,
  });

  final Duration position;
  final bool isPlaying;
  final double rate;
  final double volume;
}
