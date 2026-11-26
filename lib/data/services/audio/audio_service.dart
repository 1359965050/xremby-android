import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/audio/system_audio_service.dart';

/// 全局音频服务核心 (The Audio Core)
/// 负责后台音乐播放、列表管理和 Emby 播放上报
class AppAudioService {
  factory AppAudioService() => _instance;

  AppAudioService._internal();
  static final AppAudioService _instance = AppAudioService._internal();

  // AudioHandler实例
  AudioHandler? _audioHandler;
  AudioHandler? get handler => _audioHandler;

  // late final Player _player;

  List<EmbyItem> _playlist = [];
  int _currentIndex = -1;

  double _volume = 100.0;
  final bool _isMuted = false;

  Stream<bool> get playingStream =>
      _audioHandler?.playbackState.map((state) => state.playing).distinct() ??
      Stream.value(false);

  Stream<Duration> get positionStream =>
      _audioHandler?.playbackState.map((state) => state.updatePosition) ??
      Stream.value(Duration.zero);

  final StreamController<EmbyItem?> _currentItemController =
      StreamController.broadcast();
  Stream<EmbyItem?> get currentItemStream => _currentItemController.stream;

  EmbyItem? get currentItem =>
      (_currentIndex >= 0 && _currentIndex < _playlist.length)
      ? _playlist[_currentIndex]
      : null;

  bool get isPlaying => _audioHandler?.playbackState.value.playing ?? false;

  // 音量控制相关getter
  double get volume => _volume;
  bool get isMuted => _isMuted;

  // --- 初始化 ---
  Future<void> init() async {
    _audioHandler ??= await initAudioService();
  }

  // --- 公共控制方法 ---

  Future<void> playItem(EmbyItem item) async {
    await init();
    final mediaItem = _convertToMediaItem(item);
    await _audioHandler!.playMediaItem(mediaItem);

    _playlist = [item];
    _currentIndex = 0;
    _currentItemController.add(item);
  }

  Future<void> playPlaylist(List<EmbyItem> items, {int startIndex = 0}) async {
    await init();
    // 这里需要扩展 SystemAudioHandler 支持播放列表传递，
    // 暂时简化为播放点击的那一项，后续建议在 Handler 中实现 addQueueItem
    if (items.isNotEmpty) {
      await playItem(items[startIndex.clamp(0, items.length - 1)]);
    }
  }

  Future<void> pause() async {
    await _audioHandler?.pause();
  }

  Future<void> resume() async {
    await _audioHandler?.play();
  }

  Future<void> next() async {
    await _audioHandler?.skipToNext();
    if (_currentIndex < _playlist.length - 1) {
      _currentIndex++;
      final nextItem = _playlist[_currentIndex];
      _currentItemController.add(nextItem);
    }
  }

  Future<void> previous() async {
    await _audioHandler?.skipToPrevious();
    if (_currentIndex > 0) {
      _currentIndex--;
      final prevItem = _playlist[_currentIndex];
      _currentItemController.add(prevItem);
    }
  }

  /// 跳转进度
  Future<void> seek(Duration position) async {
    await _audioHandler?.seek(position);
  }

  /// 停止播放 (清理资源)
  Future<void> stop() async {
    await _audioHandler?.stop();
    _playlist = [];
    _currentIndex = -1;
    _currentItemController.add(null);
  }

  // 辅助转换方法
  MediaItem _convertToMediaItem(EmbyItem item) => MediaItem(
    id: item.id,
    title: item.name,
    album: item.seriesName ?? '',
    extras: {'mediaType': item.type, 'sourceId': item.id},
  );

  /// 设置音量
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 100.0);
    // 音量控制的简单实现，实际应该调用平台原生API或扩展audio_service
    // 这里只做占位符，避免编译错误
  }

  /// 调整音量
  Future<void> adjustVolume(double delta) async {
    final double newVolume = (_volume + delta).clamp(0.0, 100.0);
    await setVolume(newVolume);
  }

  /// 销毁服务 (通常 App 退出时调用，但在 Dart 单例中很少用到)
  void dispose() {
    _currentItemController.close();
    // AudioHandler由AudioService框架管理生命周期，不需要手动dispose
  }
}
