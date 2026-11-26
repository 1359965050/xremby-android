import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/media_helper.dart';

/// 初始化入口，建议在 main.dart 中调用
Future<AudioHandler> initAudioService() => AudioService.init(
  builder: SystemAudioHandler.new,
  config: const AudioServiceConfig(
    // 修改为你的应用包名相关 ID
    androidNotificationChannelId: 'com.xianren.emby.channel.audio',
    androidNotificationChannelName: 'Emby Audio Service',
    androidNotificationOngoing: true,
    // 允许通知栏显示上一曲/下一曲按钮
    androidShowNotificationBadge: true,
  ),
);

/// 系统音频处理器
/// 负责协调 MediaKit 播放器与 Android 系统媒体中心的状态
class SystemAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  SystemAudioHandler() {
    _initPlayer();
    _setupListeners();
  }

  /// 是否正在受外部引擎 (如 MediaKit) 驱动
  bool _isExternalSourceActive = false;
  bool get isExternalSourceActive => _isExternalSourceActive;

  late final AudioPlayer _player;

  // 内部维护的播放列表引用，用于处理上一曲/下一曲逻辑
  List<EmbyItem> _queue = [];
  int _currentIndex = -1;
  
  // 外部控制钩子
  Future<void> Function()? onPlayExternal;
  Future<void> Function()? onPauseExternal;
  Future<void> Function(Duration)? onSeekExternal;
  Future<void> Function()? onSeekForwardExternal;
  Future<void> Function()? onSeekBackwardExternal;
  Future<void> Function()? onSkipToNextExternal;
  Future<void> Function()? onSkipToPreviousExternal;
  Future<void> Function()? onStopExternal;

  void _initPlayer() {
    // 创建全局唯一的播放器实例
    _player = AudioPlayer();
  }

  void _setupListeners() {
    // 1. 监听播放状态 (播放/暂停)
    _player.playerStateStream.listen((state) {
      if (_isExternalSourceActive) return;
      _broadcastState();

      // 监听播放结束 -> 自动播放下一曲
      if (state.playing == false &&
          state.processingState == ProcessingState.completed &&
          _player.duration != null &&
          _player.position == _player.duration) {
        if (_currentIndex < _queue.length - 1) {
          skipToNext();
        } else {
          stop();
        }
      }
    });

    // 2. 监听播放进度与缓冲
    _player.positionStream.listen((position) {
      if (_isExternalSourceActive) return;
      _broadcastState();
    });
    _player.bufferedPositionStream.listen((buffered) {
      if (_isExternalSourceActive) return;
      _broadcastState();
    });

    // 3. 监听总时长 -> 更新 MediaItem
    _player.durationStream.listen((duration) {
      final item = mediaItem.value;
      if (item != null && duration != null && duration != Duration.zero) {
        mediaItem.add(item.copyWith(duration: duration));
      }
    });
  }

  /// 核心：向系统广播当前的播放状态
  void _broadcastState() {
    final playing = _player.playing;
    final position = _player.position;
    final buffered = _player.bufferedPosition;

    // 确定当前可用的操作
    final controls = [
      if (_currentIndex > 0) MediaControl.skipToPrevious,
      if (playing) MediaControl.pause else MediaControl.play,
      if (_currentIndex < _queue.length - 1) MediaControl.skipToNext,
      MediaControl.stop,
    ];

    final systemActions = {
      MediaAction.seek,
      MediaAction.seekForward,
      MediaAction.seekBackward,
      MediaAction.play,
      MediaAction.pause,
      MediaAction.stop,
      if (_currentIndex > 0) MediaAction.skipToPrevious,
      if (_currentIndex < _queue.length - 1) MediaAction.skipToNext,
    };

    // 转换 just_audio 的处理状态到 audio_service 的处理状态
    AudioProcessingState mapProcessingState(ProcessingState state) {
      switch (state) {
        case ProcessingState.idle:
          return AudioProcessingState.idle;
        case ProcessingState.loading:
          return AudioProcessingState.loading;
        case ProcessingState.buffering:
          return AudioProcessingState.buffering;
        case ProcessingState.ready:
          return AudioProcessingState.ready;
        case ProcessingState.completed:
          return AudioProcessingState.completed;
      }
    }

    playbackState.add(
      playbackState.value.copyWith(
        controls: controls,
        systemActions: systemActions,
        androidCompactActionIndices: const [0, 1, 2], // 通知栏折叠时显示的按钮索引
        playing: playing,
        processingState: mapProcessingState(_player.processingState),
        updatePosition: position,
        bufferedPosition: buffered,
        speed: _player.speed,
        queueIndex: _currentIndex,
      ),
    );
  }

  /// 强制更新媒体信息 (供外部播放引擎如 MediaKit 使用)
  void setMediaItem(MediaItem item) {
    mediaItem.add(item);
  }

  /// 强制更新播放状态 (供外部播放引擎如 MediaKit 使用)
  void setPlaybackState(PlaybackState state, {bool activateExternal = true}) {
    if (activateExternal) _isExternalSourceActive = true;
    playbackState.add(state);
  }

  /// 结束外部驱动模式
  void deactivateExternalSource() {
    _isExternalSourceActive = false;
    stop(); // 确保清理状态
  }

  // --- 公共 API：供 AudioService 业务层调用 ---

  /// 播放单个条目 - 覆盖基类方法
  @override
  Future<void> playMediaItem(MediaItem item) async {
    // 从MediaItem重建EmbyItem
    final embyItem = EmbyItem(
      id: item.id,
      name: item.title,
      type: item.extras?['mediaType'] as String? ?? 'Movie',
      seriesName: item.album,
    );
    _queue = [embyItem];
    _currentIndex = 0;
    await _loadAndPlay(embyItem);
  }

  /// 播放单个EmbyItem条目 - 自定义方法，供应用内部使用
  Future<void> playEmbyItem(EmbyItem item) async {
    _queue = [item];
    _currentIndex = 0;
    await _loadAndPlay(item);
  }

  /// 播放列表
  Future<void> playQueue(List<EmbyItem> items, {int initialIndex = 0}) async {
    _queue = List.from(items);
    _currentIndex = initialIndex.clamp(0, _queue.length - 1);
    if (_queue.isNotEmpty) {
      await _loadAndPlay(_queue[_currentIndex]);
    }
  }

  /// 内部加载逻辑
  Future<void> _loadAndPlay(EmbyItem item) async {
    // 1. 更新系统通知栏元数据
    final newItem = _convertToMediaItem(item);
    mediaItem.add(newItem);

    // 2. 获取播放地址
    final url = await locator<MediaHelper>().getBestPlayUrl(item);

    // 3. 播放器加载
    await _player.setAudioSource(AudioSource.uri(Uri.parse(url)));
    await _player.play();

    // 4. 上报 Emby (可选，如果在 SystemAudioHandler 中处理上报)
    // 这里建议通过回调或 Stream 让业务层处理上报，保持 Handler 纯净
  }

  MediaItem _convertToMediaItem(EmbyItem item) {
    // 获取封面图 URL
    String? artUri;
    if (item.primaryImageTag != null) {
      artUri = locator<MediaHelper>().getImageUrl(item.id, tag: item.primaryImageTag);
    }

    return MediaItem(
      id: item.id,
      album: item.seriesName ?? item.collectionType ?? 'Emby',
      title: item.name,
      artist: item.type == 'Episode'
          ? (item.seriesName ?? 'TV Show')
          : (item.type == 'Audio'
                ? (item.mediaSources?.firstOrNull?.artist ?? 'Unknown')
                : 'Movie'),
      duration: item.runTimeTicks != null
          ? Duration(microseconds: item.runTimeTicks! ~/ 10)
          : null,
      artUri: artUri != null ? Uri.parse(artUri) : null,
      extras: {'sourceId': item.id, 'mediaType': item.type},
    );
  }

  // --- 系统回调重写 (System Callbacks) ---

  @override
  Future<void> play() {
    if (_isExternalSourceActive && onPlayExternal != null) {
      return onPlayExternal!();
    }
    return _player.play();
  }

  @override
  Future<void> pause() {
    if (_isExternalSourceActive && onPauseExternal != null) {
      return onPauseExternal!();
    }
    return _player.pause();
  }

  @override
  Future<void> stop() async {
    if (_isExternalSourceActive && onStopExternal != null) {
      await onStopExternal!();
    }
    await _player.stop();
    // 停止后重置状态
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.idle,
      ),
    );
    return super.stop();
  }

  @override
  Future<void> seek(Duration position) {
    if (_isExternalSourceActive && onSeekExternal != null) {
      return onSeekExternal!(position);
    }
    return _player.seek(position);
  }

  @override
  Future<void> fastForward() {
    if (_isExternalSourceActive && onSeekForwardExternal != null) {
      return onSeekForwardExternal!();
    }
    if (_isExternalSourceActive && onSeekExternal != null) {
      return onSeekExternal!(
        playbackState.value.updatePosition + const Duration(seconds: 15),
      );
    }
    return super.fastForward();
  }

  @override
  Future<void> rewind() {
    if (_isExternalSourceActive && onSeekBackwardExternal != null) {
      return onSeekBackwardExternal!();
    }
    if (_isExternalSourceActive && onSeekExternal != null) {
      final target =
          playbackState.value.updatePosition - const Duration(seconds: 15);
      return onSeekExternal!(target < Duration.zero ? Duration.zero : target);
    }
    return super.rewind();
  }

  @override
  Future<void> skipToNext() async {
    if (_isExternalSourceActive && onSkipToNextExternal != null) {
      return onSkipToNextExternal!();
    }
    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      await _loadAndPlay(_queue[_currentIndex]);
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_isExternalSourceActive && onSkipToPreviousExternal != null) {
      return onSkipToPreviousExternal!();
    }
    // 如果播放超过 3 秒，按上一曲通常是重播当前曲目
    if (_player.position.inSeconds > 3) {
      await seek(Duration.zero);
    } else if (_currentIndex > 0) {
      _currentIndex--;
      await _loadAndPlay(_queue[_currentIndex]);
    }
  }

  /// 暴露给外部获取当前播放器，以便做更细致的控制（如均衡器等）
  AudioPlayer get internalPlayer => _player;
}
