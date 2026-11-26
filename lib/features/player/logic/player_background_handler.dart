import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/audio/audio_service.dart';
import 'package:xremby/data/services/audio/system_audio_service.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';

/// 负责将 PlayerController 的播放状态、进度和元数据同步到系统的 AudioHandler
/// 使其在后台播放时在锁屏界面可见并可控
class PlayerBackgroundHandler {
  PlayerBackgroundHandler(this.controller);

  final PlayerController controller;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _isSyncing = false;
  bool _isStopped = false;
  bool _engineStreamsBound = false;
  bool _pausedByAudioInterruption = false;
  String? _lastItemId;
  Duration _lastDuration = Duration.zero;
  bool? _lastHasPrevious;
  bool? _lastHasNext;
  DateTime? _lastPositionSyncAt;
  AudioSession? _audioSession;

  /// 将 PlayerStatus 映射为 Android AudioProcessingState
  /// 注意：暂停态必须保持 AudioProcessingState.ready，若设为 idle 会导致锁屏卡片消失
  static AudioProcessingState resolveProcessingState(PlayerStatus status) {
    switch (status) {
      case PlayerStatus.loading:
      case PlayerStatus.buffering:
        return AudioProcessingState.buffering;
      case PlayerStatus.completed:
        return AudioProcessingState.completed;
      case PlayerStatus.playing:
      case PlayerStatus.paused:
      case PlayerStatus.error:
        return AudioProcessingState.ready;
    }
  }

  /// 构建用于锁屏与系统通知栏的 PlaybackState（含上一集/播放暂停/下一集及 Seek）
  static PlaybackState buildPlaybackState(
    PlayerController controller, {
    required bool isPlaying,
    Duration? position,
  }) {
    final controls = <MediaControl>[
      if (controller.hasPrevious) MediaControl.skipToPrevious,
      if (isPlaying) MediaControl.pause else MediaControl.play,
      if (controller.hasNext) MediaControl.skipToNext,
      MediaControl.stop,
    ];

    final compactCount = controls.length >= 3 ? 3 : controls.length;
    final compactIndices = List<int>.generate(compactCount, (i) => i);

    final systemActions = <MediaAction>{
      MediaAction.seek,
      MediaAction.seekForward,
      MediaAction.seekBackward,
      MediaAction.play,
      MediaAction.pause,
      MediaAction.playPause,
      MediaAction.stop,
      if (controller.hasPrevious) MediaAction.skipToPrevious,
      if (controller.hasNext) MediaAction.skipToNext,
    };

    return PlaybackState(
      controls: controls,
      systemActions: systemActions,
      androidCompactActionIndices: compactIndices,
      playing: isPlaying,
      processingState: resolveProcessingState(controller.status),
      updatePosition: position ?? controller.position,
      speed: controller.playbackRate,
    );
  }

  /// 开始同步状态到系统媒体中心
  void start() {
    final settings = locator.isRegistered<SettingsCubit>()
        ? locator<SettingsCubit>().state
        : null;
    if (settings != null && !settings.isBackgroundPlaybackEnabled) return;

    if (_isSyncing) return;
    _isSyncing = true;
    _isStopped = false;

    unawaited(_initAudioSession());

    // 获取全局 AudioHandler
    final audioService = locator<AppAudioService>();
    unawaited(
      audioService.init().then((_) {
        if (_isStopped || !_isSyncing) return;
        final handler = audioService.handler;
        if (handler is! SystemAudioHandler) return;

        _setupCallbacks(handler);
        _setupListeners(handler);
      }).catchError((Object _) {
        _isSyncing = false;
      }),
    );
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      if (_isStopped || !_isSyncing) return;
      _audioSession = session;
      await session.configure(const AudioSessionConfiguration.music());
      await session.setActive(true);

      _subscriptions.add(
        session.becomingNoisyEventStream.listen((_) {
          if (controller.status == PlayerStatus.playing) {
            unawaited(controller.pause());
          }
        }),
      );

      _subscriptions.add(
        session.interruptionEventStream.listen((event) {
          if (event.begin) {
            if (controller.status == PlayerStatus.playing) {
              _pausedByAudioInterruption = true;
              unawaited(controller.pause());
            }
          } else if (_pausedByAudioInterruption &&
              event.type == AudioInterruptionType.pause) {
            _pausedByAudioInterruption = false;
            unawaited(controller.play());
          } else {
            _pausedByAudioInterruption = false;
          }
        }),
      );
    } catch (_) {
      // 测试环境或非移动平台忽略 audio_session 未实现异常
    }
  }

  void _setupCallbacks(SystemAudioHandler handler) {
    handler.onPlayExternal = controller.play;
    handler.onPauseExternal = controller.pause;
    handler.onSeekExternal = controller.seekTo;
    handler.onSeekForwardExternal = () {
      final sec = locator.isRegistered<SettingsCubit>()
          ? locator<SettingsCubit>().state.fastForwardSeconds
          : 15;
      return controller.seekRelative(Duration(seconds: sec));
    };
    handler.onSeekBackwardExternal = () {
      final sec = locator.isRegistered<SettingsCubit>()
          ? locator<SettingsCubit>().state.fastBackwardSeconds
          : 15;
      return controller.seekRelative(Duration(seconds: -sec));
    };
    handler.onSkipToNextExternal = controller.playNext;
    handler.onSkipToPreviousExternal = controller.playPrevious;
    handler.onStopExternal = () async => controller.shutdown();
  }

  void _setupListeners(SystemAudioHandler handler) {
    controller.removeListener(_onControllerChanged);
    controller.addListener(_onControllerChanged);

    final item = controller.currentItem;
    if (item != null) {
      _lastItemId = item.id;
      _lastDuration = controller.duration;
      _lastHasPrevious = controller.hasPrevious;
      _lastHasNext = controller.hasNext;
      _updateMetadata(handler, item);
      _updatePlaybackState(
        handler,
        controller.status == PlayerStatus.playing,
        force: true,
      );
    }

    _bindEngineStreams(handler);
  }

  void _bindEngineStreams(SystemAudioHandler handler) {
    if (_engineStreamsBound || !controller.videoEngine.isInitialized) return;
    _engineStreamsBound = true;

    // 1. 监听播放状态
    _subscriptions.add(controller.videoEngine.engine.playingStream.listen((playing) {
      _updatePlaybackState(handler, playing, force: true);
    }));

    // 2. 监听进度 (1 秒节流，减少跨平台通知栏刷屏)
    _subscriptions.add(controller.videoEngine.engine.positionStream.listen((pos) {
      if (controller.status == PlayerStatus.playing) {
        _updatePlaybackState(handler, true, position: pos);
      }
    }));

    // 3. 监听缓冲状态
    _subscriptions.add(controller.videoEngine.engine.bufferingStream.listen((buffering) {
      _updatePlaybackState(
        handler,
        controller.status == PlayerStatus.playing,
        force: true,
      );
    }));
  }

  void _onControllerChanged() {
    if (_isStopped || !_isSyncing) return;
    final handler = locator<AppAudioService>().handler;
    if (handler is! SystemAudioHandler) return;

    _bindEngineStreams(handler);

    final item = controller.currentItem;
    final navChanged = _lastHasPrevious != controller.hasPrevious ||
        _lastHasNext != controller.hasNext;
    if (item != null &&
        (item.id != _lastItemId || controller.duration != _lastDuration)) {
      _lastItemId = item.id;
      _lastDuration = controller.duration;
      _updateMetadata(handler, item);
      _updatePlaybackState(
        handler,
        controller.status == PlayerStatus.playing,
        force: true,
      );
    } else if (navChanged) {
      _lastHasPrevious = controller.hasPrevious;
      _lastHasNext = controller.hasNext;
      _updatePlaybackState(
        handler,
        controller.status == PlayerStatus.playing,
        force: true,
      );
    }
  }

  void _updateMetadata(SystemAudioHandler handler, EmbyItem item) {
    final mediaHelper = locator<MediaHelper>();
    final artUri = item.primaryImageTag != null
        ? mediaHelper.getImageUrl(item.id, tag: item.primaryImageTag)
        : null;

    final mediaItem = MediaItem(
      id: item.id,
      album: item.seriesName ?? item.collectionType ?? 'Emby',
      title: item.name,
      artist: item.type == 'Episode'
          ? (item.seriesName ?? 'TV Show')
          : (item.type == 'Audio' ? 'Music' : 'Movie'),
      duration: controller.duration > Duration.zero ? controller.duration : null,
      artUri: (artUri != null && artUri.isNotEmpty) ? Uri.parse(artUri) : null,
      extras: {'sourceId': item.id, 'mediaType': item.type},
    );

    handler.setMediaItem(mediaItem);
  }

  void _updatePlaybackState(
    SystemAudioHandler handler,
    bool isPlaying, {
    Duration? position,
    bool force = false,
  }) {
    final now = DateTime.now();
    if (!force &&
        _lastPositionSyncAt != null &&
        now.difference(_lastPositionSyncAt!) < const Duration(seconds: 1)) {
      return;
    }
    _lastPositionSyncAt = now;
    _lastHasPrevious = controller.hasPrevious;
    _lastHasNext = controller.hasNext;

    handler.setPlaybackState(
      buildPlaybackState(controller, isPlaying: isPlaying, position: position),
    );
  }

  /// 停止同步并清理
  void stop() {
    _isStopped = true;
    _engineStreamsBound = false;
    _pausedByAudioInterruption = false;
    _lastPositionSyncAt = null;
    controller.removeListener(_onControllerChanged);

    try {
      unawaited(_audioSession?.setActive(false));
    } catch (_) {}
    _audioSession = null;

    if (locator.isRegistered<AppAudioService>()) {
      final audioService = locator<AppAudioService>();
      final handler = audioService.handler;
      if (handler is SystemAudioHandler) {
        handler.onPlayExternal = null;
        handler.onPauseExternal = null;
        handler.onSeekExternal = null;
        handler.onSeekForwardExternal = null;
        handler.onSeekBackwardExternal = null;
        handler.onSkipToNextExternal = null;
        handler.onSkipToPreviousExternal = null;
        handler.onStopExternal = null;
        handler.deactivateExternalSource();
      }
    }

    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    _lastItemId = null;
    _lastDuration = Duration.zero;
    _lastHasPrevious = null;
    _lastHasNext = null;
    _isSyncing = false;
  }
}
