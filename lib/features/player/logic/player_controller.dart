import 'dart:async';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/connectivity_service.dart';
import 'package:xremby/core/services/local_progress_store.dart';
import 'package:xremby/core/services/pip_service.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/features/cast/cast_controller.dart';
import 'package:xremby/features/player/core/base_video_engine.dart';
import 'package:xremby/features/player/core/player_persist.dart';
import 'package:xremby/features/player/core/video_engine.dart';
import 'package:xremby/features/player/data/models/dandan_model.dart';
import 'package:xremby/features/player/logic/managers/danmu_manager.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/utils/logger.dart';

enum PlayerStatus { loading, buffering, playing, paused, error, completed }

enum PlayerRetryReason {
  none,
  hwDecFallback,
  networkDisconnected,
  networkSwitched,
  connectionInterrupted,
  loadingTimeout,
  noNextEpisode,
  noPreviousEpisode,
}

/// [修复版] 播放控制器 - 解决类型安全与 UI 依赖问题
class PlayerController extends ChangeNotifier {
  PlayerController({
    required this.videoEngine,
    required this.embyRepository,
    required this.mediaHelper,
    required this.logger,
    ConnectivityService? connectivityService,
    PlayerPersist? playerPersist,
    LocalProgressStore? localProgressStore,
  }) : danmuManager = DanmuManager(videoEngine: videoEngine, logger: logger),
       _connectivityService =
           connectivityService ??
           (locator.isRegistered<ConnectivityService>()
               ? locator<ConnectivityService>()
               : null),
       _playerPersist =
           playerPersist ??
           (locator.isRegistered<PlayerPersist>()
               ? locator<PlayerPersist>()
               : null),
       _localProgressStore =
           localProgressStore ??
           (locator.isRegistered<SharedPreferences>()
               ? LocalProgressStore.instance
               : null) {
    if (_connectivityService != null && !_connectivityService.isInitialized) {
      unawaited(_connectivityService.initialize());
    }
    if (videoEngine.isInitialized) {
      _attachListeners();
    }
  }

  final VideoEngine videoEngine;
  final EmbyRepository embyRepository;
  final MediaHelper mediaHelper;
  final LogService logger;
  final DanmuManager danmuManager;
  final ConnectivityService? _connectivityService;
  final PlayerPersist? _playerPersist;
  final LocalProgressStore? _localProgressStore;

  bool _isInPipMode = false;
  bool get isInPipMode => _isInPipMode;

  // --- 状态变量 ---
  PlayerStatus _status = PlayerStatus.loading;
  PlayerStatus get status => _status;

  Duration _position = Duration.zero;
  Duration get position => _position;

  Duration _duration = Duration.zero;
  Duration get duration => _duration;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double _playbackRate = 1.0;
  double get playbackRate => _playbackRate;

  double _volume = 100.0;
  double get volume => _volume;

  VideoAspectMode _aspectMode = VideoAspectMode.contain;
  VideoAspectMode get aspectMode => _aspectMode;

  BoxFit get boxFit => switch (_aspectMode) {
        VideoAspectMode.contain ||
        VideoAspectMode.original ||
        VideoAspectMode.ratio16x9 =>
          BoxFit.contain,
        VideoAspectMode.cover => BoxFit.cover,
        VideoAspectMode.fill => BoxFit.fill,
      };

  double? get aspectRatioOverride =>
      _aspectMode == VideoAspectMode.ratio16x9 ? 16 / 9 : null;

  final ValueNotifier<PlaybackStats> statsNotifier =
      ValueNotifier<PlaybackStats>(const PlaybackStats());
  bool _isStatsEnabled = false;
  bool get isStatsEnabled => _isStatsEnabled;
  Timer? _statsTimer;
  bool _isSamplingStats = false;
  bool _hasRestoredAspectMode = false;

  EmbyItem? _currentItem;
  EmbyItem? get currentItem => _currentItem;

  List<EmbyItem> _playlist = [];
  List<EmbyItem> get playlist => _playlist;
  
  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  String? _mediaSourceId;
  String? get mediaSourceId => _mediaSourceId;

  bool _autoAudioSelected = false;
  bool _autoSubtitleSelected = false;
  bool _isSelectingAudioTrack = false;
  bool _isSelectingSubtitleTrack = false;
  bool _hasRestoredSavedSpeed = false;
  int? _requestedAudioIndex;         // 记录详情页手动请求的音轨索引
  int? _requestedSubtitleIndex;      // 记录详情页手动请求的字幕索引
  String? _overrideMediaUrl;         // 记录外部直传的播放地址

  BaseVideoEngine get engine => videoEngine.engine;

  Stream<Duration> get positionStream => videoEngine.isInitialized
      ? engine.positionStream
      : const Stream<Duration>.empty();

  bool _showRetryOSD = false;
  bool get showRetryOSD => _showRetryOSD;

  String _retryOSDMessage = '';
  String get retryOSDMessage => _retryOSDMessage;

  PlayerRetryReason _retryReason = PlayerRetryReason.none;
  PlayerRetryReason get retryReason => _retryReason;

  int get retryAttempt => _networkRetryCount;
  int get maxRetryAttempts => _maxNetworkRetries;

  static const int _maxNetworkRetries = 4;

  bool _isDisposed = false;
  bool _listenersAttached = false;
  int _loadGeneration = 0;
  Duration? _pendingResumeTime;
  bool _hasStartedPlaying = false;
  int _networkRetryCount = 0;
  bool _isWaitingForNetwork = false;
  bool _isRecovering = false;
  String? _lastNetworkError;

  Future<void>? _playlistFetchFuture;
  String? _playlistFetchParentId;

  Timer? _networkRecoveryTimer;
  Timer? _networkDebounceTimer;
  Timer? _loadingWatchdogTimer;
  Timer? _hwFallbackOsdTimer;
  Timer? _boundaryOsdTimer;

  Timer? _playbackSafetyTimer;
  bool _isWithinSafetyWindow = false;

  void _startPlaybackSafetyTimer() {
    _isWithinSafetyWindow = true;
    _playbackSafetyTimer?.cancel();
    
    // 写入活跃状态至 SharedPreferences，以应对进程闪退
    final prefs = locator<SharedPreferences>();
    prefs.setBool('playback_active', true);
    prefs.setInt('playback_start_time', DateTime.now().millisecondsSinceEpoch);
    prefs.setInt('playback_hwdec_mode', locator<SettingsCubit>().state.hwDec.index);

    _playbackSafetyTimer = Timer(const Duration(seconds: 2), () async {
      _isWithinSafetyWindow = false;
      final prefs = locator<SharedPreferences>();
      await prefs.setBool('playback_active', false);
    });
  }

  void _clearPlaybackSafetyStatus() {
    _playbackSafetyTimer?.cancel();
    _playbackSafetyTimer = null;
    _isWithinSafetyWindow = false;
    final prefs = locator<SharedPreferences>();
    prefs.setBool('playback_active', false);
  }

  final ValueNotifier<double> networkSpeedNotifier = ValueNotifier<double>(0.0);
  double get networkSpeed => networkSpeedNotifier.value;
  bool get hasPrevious => _currentIndex > 0;
  bool get hasNext => _currentIndex >= 0 && _currentIndex < _playlist.length - 1;

  Timer? _networkSpeedTimer;
  bool _isSamplingSpeed = false;
  
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  String? _playSessionId;
  Timer? _reportTimer;

  bool _isPreloadingNext = false;
  String? _preloadedItemId;

  // --- 核心业务：加载与切换 ---
  Future<void> loadAndPlay(
    EmbyItem item, {
    List<EmbyItem>? episodes, // 改名为 episodes 以适配旧代码调用
    String? mediaSourceId, // 修正为 String?
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    String? mediaUrl,
    Duration? startTime,
  }) async {
    if (_isDisposed) return;

    final int generation = ++_loadGeneration;
    _cancelRecoveryTimers();
    _boundaryOsdTimer?.cancel();
    _networkRetryCount = 0;
    _isWaitingForNetwork = false;
    _isRecovering = false;
    _hasStartedPlaying = false;
    _lastNetworkError = null;
    _showRetryOSD = false;
    _retryOSDMessage = '';
    _retryReason = PlayerRetryReason.none;

    // 先异步停止上一集的进度上报，避免网络请求阻塞切集响应
    unawaited(_stopReporting(pauseEngine: false));

    _playSessionId = _generateSessionId();
    _isPreloadingNext = false;
    _preloadedItemId = null;

    // 同步更新当前播放项与列表索引，确保快速连点下一集时索引准确递增
    _currentItem = item;
    _mediaSourceId = mediaSourceId;
    _position = Duration.zero;
    _duration = Duration.zero;
    _autoAudioSelected = false;
    _autoSubtitleSelected = false; // 切换集数时重置自动选轨标记
    _isSelectingAudioTrack = false;
    _isSelectingSubtitleTrack = false;
    _requestedAudioIndex = audioStreamIndex;
    _requestedSubtitleIndex = subtitleStreamIndex; // 记录手动请求
    _overrideMediaUrl = mediaUrl;

    if (episodes != null && episodes.isNotEmpty) {
      _playlist = List<EmbyItem>.from(episodes);
    } else if (_playlist.isEmpty) {
      _playlist = [item];
    }
    _currentIndex = _resolvePlaylistIndex(_playlist, item);
    if (_currentIndex == -1 && _playlist.length <= 1) {
      _playlist = [item];
      _currentIndex = 0;
    }

    // 立即进入加载状态并同步刷新标题与上/下一集按钮状态
    _status = PlayerStatus.loading;
    _errorMessage = null;
    notifyListeners();

    _startPlaybackSafetyTimer();

    // 若从首页等入口进入未带剧集列表，后台自动拉取同剧集列表以支持下一集
    if (item.type == 'Episode' && (_playlist.length <= 1 || _currentIndex == -1)) {
      unawaited(_ensureEpisodePlaylist(item));
    }

    Duration? resumeTime = startTime;
    if (resumeTime == null && item.userData?.playbackPositionTicks != null) {
      final ticks = item.userData!.playbackPositionTicks.toInt();
      if (ticks > 0) {
        final runTimeTicks = item.runTimeTicks ?? 0;
        final double progress = runTimeTicks > 0 ? (ticks / runTimeTicks) : 0.0;
        if (runTimeTicks <= 0 || (progress > 0.01 && progress < 0.95)) {
          resumeTime = Duration(microseconds: ticks ~/ 10);
          logger.i('👀 [PlayerController] 自动恢复播放进度: ${resumeTime.inSeconds} 秒 (ticks: $ticks)');
        }
      }
    }

    // 若服务端无续播进度，兜底读取本地 SQLite 缓存的离线断点
    if (resumeTime == null && _playerPersist != null) {
      final localPos = await _playerPersist.getPlaybackPosition(item.id);
      if (_isDisposed || generation != _loadGeneration) return;
      if (localPos != null && localPos > const Duration(seconds: 5)) {
        final runTimeTicks = item.runTimeTicks ?? 0;
        final localTicks = localPos.inMicroseconds * 10;
        if (runTimeTicks <= 0 || localTicks < runTimeTicks * 0.95) {
          resumeTime = localPos;
          logger.i('💾 [PlayerController] 使用本地离线断点恢复: ${resumeTime.inSeconds} 秒');
        }
      }
    }
    _pendingResumeTime = resumeTime;

    await _executeLoad(
      item,
      mediaSourceId: mediaSourceId,
      startTime: resumeTime,
      generation: generation,
      forceRefreshUrl: false,
    );
  }

  /// 手动触发重新加载（用于出错后用户点击重试）
  Future<void> retry() async {
    if (_isDisposed || _currentItem == null) return;

    _cancelRecoveryTimers();
    _networkRetryCount = 0;
    _isWaitingForNetwork = false;
    _isRecovering = false;
    _lastNetworkError = null;
    _showRetryOSD = false;
    _retryOSDMessage = '';
    _retryReason = PlayerRetryReason.none;
    _errorMessage = null;
    _status = _hasStartedPlaying ? PlayerStatus.buffering : PlayerStatus.loading;
    notifyListeners();

    final int generation = ++_loadGeneration;
    await _executeLoad(
      _currentItem!,
      mediaSourceId: _mediaSourceId,
      startTime: _currentResumePosition(),
      generation: generation,
      forceRefreshUrl: true,
    );
  }

  Future<void> _executeLoad(
    EmbyItem item, {
    String? mediaSourceId,
    Duration? startTime,
    required int generation,
    required bool forceRefreshUrl,
  }) async {
    if (_isDisposed || generation != _loadGeneration) return;
    _startLoadingWatchdog(generation);

    try {
      if (!videoEngine.isInitialized) {
        await videoEngine.ensureInitialized();
        if (_isDisposed || generation != _loadGeneration) return;
      }
      _attachListeners();

      // 初始化弹幕管理器以加载最新的本地持久化状态并开始播放同步监听
      await danmuManager.init();
      if (_isDisposed || generation != _loadGeneration) return;

      final String url;
      if (!forceRefreshUrl &&
          _overrideMediaUrl != null &&
          _overrideMediaUrl!.isNotEmpty) {
        url = _overrideMediaUrl!;
      } else {
        _overrideMediaUrl = null;
        url = await mediaHelper.getBestPlayUrl(
          item,
          mediaSourceId: mediaSourceId,
          forceRefresh: forceRefreshUrl,
        );
      }
      if (_isDisposed || generation != _loadGeneration) return;

      final headers = mediaHelper.getPlaybackHeaders(url: url);

      if (forceRefreshUrl) {
        // 先中止挂起在旧网络套接字上的流请求，确保在新网络上重新建连
        await engine.stop();
        if (_isDisposed || generation != _loadGeneration) return;
      }

      await engine.open(url, headers: headers, startTime: startTime);
      if (_isDisposed || generation != _loadGeneration) return;

      await engine.play();
      if (_isDisposed || generation != _loadGeneration) return;

      // 首次进入播放器时恢复记忆的播放倍速
      if (!_hasRestoredSavedSpeed && _playerPersist != null) {
        _hasRestoredSavedSpeed = true;
        final savedRate = await _playerPersist.getPlaybackSpeed();
        if (_isDisposed || generation != _loadGeneration) return;
        if (savedRate > 0 && (savedRate - _playbackRate).abs() > 0.01) {
          await setPlaybackRate(savedRate, persist: false);
        }
      }
      if (!_hasRestoredAspectMode && _playerPersist != null) {
        _hasRestoredAspectMode = true;
        final savedModeName = await _playerPersist.getVideoAspectMode();
        if (_isDisposed || generation != _loadGeneration) return;
        if (savedModeName != null) {
          final matchedMode = VideoAspectMode.values.firstWhereOrNull(
            (m) => m.name == savedModeName,
          );
          if (matchedMode != null && matchedMode != _aspectMode) {
            await setAspectMode(matchedMode, persist: false);
          }
        }
      }
      unawaited(_playerPersist?.saveLastPlayedItem(item.id));

      unawaited(_loadDanmuForItem(item, generation));

      // 开始上报：播放器启动
      if (!forceRefreshUrl || _playSessionId == null) {
        _playSessionId ??= _generateSessionId();
        unawaited(_startReporting());
      }
    } catch (e) {
      if (_isDisposed || generation != _loadGeneration) return;
      _loadingWatchdogTimer?.cancel();
      final errStr = e.toString();
      logger.w('⚠️ [PlayerController] 播放加载失败 (forceRefresh=$forceRefreshUrl): $errStr');

      if (_isWithinSafetyWindow &&
          locator<SettingsCubit>().state.hwDec == HwDecType.mediacodec &&
          _isDecoderError(errStr)) {
        await _fallbackHwDecAndRetry(item, startTime: startTime);
      } else if (!_isAuthError(errStr) &&
          (_isRecoverableNetworkError(errStr) ||
              !(_connectivityService?.isConnected ?? true) ||
              !forceRefreshUrl)) {
        _scheduleNetworkRecovery(
          reason: PlayerRetryReason.connectionInterrupted,
          rawError: errStr,
        );
      } else {
        _failPlayback(errStr);
      }
    }
  }

  String _generateSessionId() {
    final auth = locator<AuthService>();
    // 使用随机 UUID 作为播放会话 ID，提高服务器识别率
    final rnd = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
    return '${auth.deviceId}_$rnd';
  }

  Future<void> _startReporting() async {
    _reportTimer?.cancel();
    _reportTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _reportProgress();
    });

    if (_currentItem != null && _playSessionId != null) {
      final itemId = _currentItem!.id;
      final sid = _playSessionId!;
      final mid = _mediaSourceId ?? itemId;
      final pos = _position.inMicroseconds * 10;
      try {
        await embyRepository.reportPlaybackStart(
          itemId: itemId,
          mediaSourceId: mid,
          positionTicks: pos,
          playSessionId: sid,
        );
        logger.i('✅ Playback start reported for $itemId');
      } catch (e) {
        logger.w('⚠️ Failed to report playback start: $e');
      }
    }
  }

  Future<void> stop() async {
    ++_loadGeneration;
    _cancelRecoveryTimers();
    _stopNetworkSpeedPolling();
    _stopStatsPolling();
    _isWaitingForNetwork = false;
    _isRecovering = false;
    await _stopReporting();
    if (videoEngine.isInitialized) {
      await engine.stop();
    }
  }

  Future<void> _stopReporting({
    bool isCompleted = false,
    bool pauseEngine = true,
  }) async {
    _clearPlaybackSafetyStatus();
    _reportTimer?.cancel();
    _reportTimer = null;

    if (_currentItem != null && _playSessionId != null) {
      final item = _currentItem!;
      final itemId = item.id;
      final sid = _playSessionId!;
      final mid = _mediaSourceId ?? item.id;

      // 先重置 ID，防止重入或并发冲突
      _playSessionId = null;

      // 停止时先暂停（切集场景不触发暂停，避免与新集起播竞态）
      if (pauseEngine && videoEngine.isInitialized) {
        unawaited(engine.pause());
      }

      int pos = _position.inMicroseconds * 10;
      final int totalTicks = _duration > Duration.zero
          ? (_duration.inMicroseconds * 10)
          : (item.runTimeTicks ?? 0);

      // 如果明确完成或者播放进度已经超过 90%
      final bool completed = isCompleted || (totalTicks > 0 && pos >= totalTicks * 0.9);
      if (completed && totalTicks > 0) {
        pos = totalTicks;
      }

      try {
        // 停止时上报 Stopped
        await embyRepository.reportPlaybackStopped(
          itemId: itemId,
          mediaSourceId: mid,
          positionTicks: pos,
          playSessionId: sid,
        );
        logger.i('✅ Playback stopped reported for $itemId (pos: $pos, completed: $completed)');
        unawaited(_persistLocalProgress(item, Duration(microseconds: pos ~/ 10), isSynced: true, isFinished: completed));

        if (completed) {
          // 视频播放完成，显式通知服务器与本地标记为已观看，确保生成播放历史与更新状态
          try {
            await embyRepository.togglePlayed(itemId, true);
          } catch (e) {
            logger.w('⚠️ Failed to mark item as played: $e');
          }
        }
      } catch (e) {
        logger.w('❌ Failed to report playback stopped, saving offline pending sync: $e');
        unawaited(_persistLocalProgress(item, Duration(microseconds: pos ~/ 10), isSynced: false, isFinished: completed));
        unawaited(
          _saveOfflinePendingProgress(
            itemId: itemId,
            mediaSourceId: mid,
            positionTicks: pos,
            playSessionId: sid,
            isStopped: true,
          ),
        );
      }
    }
  }

  Future<void> _reportProgress({String eventName = 'TimeUpdate', Duration? customPosition}) async {
    if (_currentItem == null || _playSessionId == null) return;
    if (_status != PlayerStatus.playing && eventName == 'TimeUpdate') return;

    final item = _currentItem!;
    final sid = _playSessionId!;
    final mid = _mediaSourceId ?? item.id;
    final reportPosition = customPosition ?? _position;
    final positionTicks = reportPosition.inMicroseconds * 10;

    try {
      await embyRepository.reportPlaybackProgress(
        itemId: item.id,
        mediaSourceId: mid,
        positionTicks: positionTicks,
        playSessionId: sid,
        isPaused: _status == PlayerStatus.paused,
        eventName: eventName,
      );
      unawaited(_persistLocalProgress(item, reportPosition, isSynced: true));
    } catch (e) {
      logger.w('Failed to report playback progress, saving locally: $e');
      unawaited(_persistLocalProgress(item, reportPosition, isSynced: false));
      unawaited(
        _saveOfflinePendingProgress(
          itemId: item.id,
          mediaSourceId: mid,
          positionTicks: positionTicks,
          playSessionId: sid,
          isStopped: false,
        ),
      );
    }
  }

  Future<void> _persistLocalProgress(
    EmbyItem item,
    Duration pos, {
    required bool isSynced,
    bool isFinished = false,
  }) async {
    final persist = _playerPersist;
    if (persist == null) return;
    if (isFinished) {
      await persist.markAsFinished(item.id, isSynced: isSynced);
    } else {
      await persist.savePlaybackPosition(
        item.id,
        pos,
        isSynced: isSynced,
        name: item.name,
        type: item.type,
        primaryImageTag: item.primaryImageTag,
        backdropImageTag: item.backdropImageTag,
        seriesName: item.seriesName,
        seriesId: item.seriesId,
        seasonNumber: item.parentIndexNumber,
        episodeNumber: item.indexNumber,
      );
    }
  }

  Future<void> _saveOfflinePendingProgress({
    required String itemId,
    required String mediaSourceId,
    required int positionTicks,
    required String playSessionId,
    required bool isStopped,
  }) async {
    final store = _localProgressStore;
    if (store == null) return;
    final serverId = locator.isRegistered<ServerManager>()
        ? locator<ServerManager>().activeServer?.id
        : null;
    await store.savePendingProgress(
      PendingProgress(
        itemId: itemId,
        mediaSourceId: mediaSourceId,
        positionTicks: positionTicks,
        timestamp: DateTime.now(),
        serverId: serverId,
        playSessionId: playSessionId,
        isStopped: isStopped,
      ),
    );
  }

  Future<void> switchMediaSource(String id) async {
    if (_currentItem == null) return;
    final pos = _position;
    await loadAndPlay(_currentItem!, mediaSourceId: id, startTime: pos);
  }

  // --- 播放控制 ---
  Future<void> togglePlayPause() async {
    if (_status == PlayerStatus.playing) {
      await engine.pause();
      _reportProgress(eventName: 'Pause');
    } else {
      await engine.play();
      _reportProgress(eventName: 'Play');
    }
  }

  Future<void> play() async {
    await engine.play();
    _reportProgress(eventName: 'Play');
  }

  Future<void> pause() async {
    await engine.pause();
    _reportProgress(eventName: 'Pause');
  }

  Future<void> seekTo(Duration pos) async {
    await engine.seek(pos);
    _position = pos;
    _reportProgress(eventName: 'Seek', customPosition: pos);
  }

  Future<void> seekRelative(Duration offset) async {
    Duration targetPos = _position + offset;
    if (targetPos < Duration.zero) {
      targetPos = Duration.zero;
    } else if (_duration > Duration.zero && targetPos > _duration) {
      targetPos = _duration;
    }
    await engine.seek(targetPos);
    _position = targetPos;
    unawaited(_reportProgress(eventName: 'Seek', customPosition: targetPos));
  }
  
  Future<void> setPlaybackRate(double rate, {bool persist = true}) async {
    _playbackRate = rate;
    _hasRestoredSavedSpeed = true;
    await engine.setRate(rate);
    if (persist) {
      unawaited(_playerPersist?.savePlaybackSpeed(rate));
    }
    notifyListeners();
  }

  Future<void> setVolume(double val) async {
    _volume = val;
    await engine.setVolume(val);
    notifyListeners();
  }

  Future<void> setBoxFit(BoxFit fit) async {
    final mode = switch (fit) {
      BoxFit.cover => VideoAspectMode.cover,
      BoxFit.fill => VideoAspectMode.fill,
      _ => VideoAspectMode.contain,
    };
    await setAspectMode(mode);
  }

  /// 设置并记忆画面显示比例模式（适应/填充/拉伸/16:9/原始比例）
  Future<void> setAspectMode(VideoAspectMode mode, {bool persist = true}) async {
    _aspectMode = mode;
    if (videoEngine.isInitialized) {
      final aspectProp = mode == VideoAspectMode.ratio16x9 ? '16:9' : '-1';
      await engine.setVideoAspectOverride(aspectProp);
    }
    if (persist) {
      unawaited(_playerPersist?.saveVideoAspectMode(mode.name));
    }
    notifyListeners();
  }

  void toggleStats() => setStatsEnabled(!_isStatsEnabled);

  void setStatsEnabled(bool enabled) {
    if (_isStatsEnabled == enabled || _isDisposed) return;
    _isStatsEnabled = enabled;
    if (enabled) {
      unawaited(_samplePlaybackStats());
      _statsTimer?.cancel();
      _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        unawaited(_samplePlaybackStats());
      });
    } else {
      _stopStatsPolling();
    }
    notifyListeners();
  }

  void _stopStatsPolling() {
    _statsTimer?.cancel();
    _statsTimer = null;
  }

  Future<void> _samplePlaybackStats() async {
    if (_isDisposed || !_isStatsEnabled || _isSamplingStats || !videoEngine.isInitialized) {
      return;
    }
    _isSamplingStats = true;
    try {
      final stats = await engine.getPlaybackStats();
      if (!_isDisposed && _isStatsEnabled) {
        statsNotifier.value = stats;
      }
    } catch (_) {
      // 忽略单次采集失败
    } finally {
      _isSamplingStats = false;
    }
  }

  // --- 列表导航 ---
  int _resolvePlaylistIndex(List<EmbyItem> list, EmbyItem item) {
    final byId = list.indexWhere((e) => e.id == item.id);
    if (byId != -1) return byId;

    if (item.type == 'Episode' && item.indexNumber != null) {
      final sNum = item.parentIndexNumber ?? 1;
      return list.indexWhere(
        (e) =>
            (e.parentIndexNumber ?? 1) == sNum &&
            e.indexNumber == item.indexNumber,
      );
    }
    return -1;
  }

  Future<void> _ensureEpisodePlaylist(EmbyItem item) {
    final seriesParentId =
        (item.seriesId != null && item.seriesId!.isNotEmpty)
            ? item.seriesId!
            : (item.parentId ?? '');
    if (seriesParentId.isEmpty) return Future<void>.value();

    if (_playlistFetchFuture != null &&
        _playlistFetchParentId == seriesParentId) {
      return _playlistFetchFuture!;
    }

    _playlistFetchParentId = seriesParentId;
    final future = () async {
      try {
        final episodes = await embyRepository.getItems(
          parentId: seriesParentId,
          recursive: true,
          includeItemTypes: 'Episode',
          sortBy: 'ParentIndexNumber,IndexNumber',
          fields:
              'Overview,Path,MediaSources,RunTimeTicks,IndexNumber,ParentIndexNumber,UserData,SeriesName,SeriesId,SeriesPrimaryImageTag,PrimaryImageAspectRatio,ProductionYear,CommunityRating,ImageTags',
        );
        if (_isDisposed || episodes.isEmpty || _currentItem == null) return;

        final sorted = List<EmbyItem>.from(episodes)
          ..sort((a, b) {
            final sComp =
                (a.parentIndexNumber ?? 1).compareTo(b.parentIndexNumber ?? 1);
            if (sComp != 0) return sComp;
            return (a.indexNumber ?? 0).compareTo(b.indexNumber ?? 0);
          });

        final activeItem = _currentItem!;
        final activeParentId =
            (activeItem.seriesId != null && activeItem.seriesId!.isNotEmpty)
                ? activeItem.seriesId
                : activeItem.parentId;
        if (activeParentId != seriesParentId &&
            _resolvePlaylistIndex(sorted, activeItem) == -1) {
          return;
        }

        _playlist = sorted;
        final resolvedIndex = _resolvePlaylistIndex(_playlist, activeItem);
        if (resolvedIndex != -1) {
          _currentIndex = resolvedIndex;
        }
        notifyListeners();
      } catch (e) {
        logger.w('⚠️ [PlayerController] 自动补全剧集列表失败: $e');
      } finally {
        if (_playlistFetchParentId == seriesParentId) {
          _playlistFetchFuture = null;
        }
      }
    }();

    _playlistFetchFuture = future;
    return future;
  }

  void _showBoundaryNotice(PlayerRetryReason reason, String fallbackMessage) {
    if (_isDisposed || _isRecovering || _isWaitingForNetwork) return;
    _boundaryOsdTimer?.cancel();
    _showRetryOSD = true;
    _retryReason = reason;
    _retryOSDMessage = fallbackMessage;
    notifyListeners();

    _boundaryOsdTimer = Timer(const Duration(seconds: 2), () {
      if (_isDisposed) return;
      if (_retryReason == reason) {
        _showRetryOSD = false;
        _retryReason = PlayerRetryReason.none;
        _retryOSDMessage = '';
        notifyListeners();
      }
    });
  }

  Future<void> playNext() async {
    if (_isDisposed || _currentItem == null) return;
    final targetItem = _currentItem!;

    if (!hasNext && targetItem.type == 'Episode') {
      if (_playlistFetchFuture != null) {
        await _playlistFetchFuture;
      }
      if (!_isDisposed && !hasNext && _playlist.length <= 1) {
        await _ensureEpisodePlaylist(targetItem);
      }
    }

    if (_isDisposed) return;
    if (hasNext) {
      await loadAndPlay(_playlist[_currentIndex + 1]);
    } else {
      _showBoundaryNotice(PlayerRetryReason.noNextEpisode, '已经是最后一集了');
    }
  }

  Future<void> playPrevious() async {
    if (_isDisposed || _currentItem == null) return;
    final targetItem = _currentItem!;

    if (!hasPrevious && targetItem.type == 'Episode') {
      if (_playlistFetchFuture != null) {
        await _playlistFetchFuture;
      }
      if (!_isDisposed && !hasPrevious && _playlist.length <= 1) {
        await _ensureEpisodePlaylist(targetItem);
      }
    }

    if (_isDisposed) return;
    if (hasPrevious) {
      await loadAndPlay(_playlist[_currentIndex - 1]);
    } else {
      _showBoundaryNotice(PlayerRetryReason.noPreviousEpisode, '已经是第一集了');
    }
  }

  Future<void> jumpToEpisode(int index) async {
    if (index >= 0 && index < _playlist.length) {
      await loadAndPlay(_playlist[index]);
    }
  }

  // --- 轨道管理 ---
  Player get _native => engine.internalPlayer as Player;
  
  List<AudioTrack> get audioTracks => _native.state.tracks.audio;
  AudioTrack? get currentAudioTrack => _native.state.track.audio;
  Future<void> setAudioTrack(AudioTrack track) async {
    await _native.setAudioTrack(track);
    final item = _currentItem;
    if (item != null) {
      unawaited(
        _playerPersist?.saveTrackPreference(
          _trackPrefKey(item),
          'audio',
          track.language,
          track.title,
        ),
      );
    }
  }

  List<SubtitleTrack> get subtitleTracks => _native.state.tracks.subtitle;
  SubtitleTrack? get currentSubtitleTrack => _native.state.track.subtitle;
  Future<void> setSubtitleTrack(SubtitleTrack track) async {
    await _native.setSubtitleTrack(track);
    final item = _currentItem;
    if (item != null) {
      final isDisabled = track.id == 'no';
      unawaited(
        _playerPersist?.saveTrackPreference(
          _trackPrefKey(item),
          'subtitle',
          isDisabled ? 'no' : track.language,
          isDisabled ? 'no' : track.title,
        ),
      );
    }
  }

  String _trackPrefKey(EmbyItem item) =>
      (item.seriesId != null && item.seriesId!.isNotEmpty)
          ? item.seriesId!
          : item.id;

  static const Set<String> _supportedSubtitleExtensions = {
    'ass',
    'srt',
    'vtt',
    'ssa',
  };

  /// 获取当前片源在 Emby 服务端登记的外挂字幕流
  List<MediaStream> get embyExternalSubtitles {
    final item = _currentItem;
    if (item == null) return const [];
    final activeSource =
        item.mediaSources?.firstWhereOrNull((s) => s.id == _mediaSourceId) ??
        item.mediaSources?.firstOrNull;
    if (activeSource == null) return const [];
    return activeSource.mediaStreams
        .where((s) => s.isSubtitle && s.isExternal)
        .toList();
  }

  String _buildEmbySubtitleUrl(
    EmbyItem item,
    MediaSource source,
    MediaStream stream,
  ) {
    final rawDelivery = stream.deliveryUrl;
    if (rawDelivery != null && rawDelivery.isNotEmpty) {
      String fullUrl;
      if (rawDelivery.startsWith('http://') || rawDelivery.startsWith('https://')) {
        fullUrl = rawDelivery;
      } else {
        final base = mediaHelper.baseUrl.endsWith('/')
            ? mediaHelper.baseUrl.substring(0, mediaHelper.baseUrl.length - 1)
            : mediaHelper.baseUrl;
        final path = rawDelivery.startsWith('/') ? rawDelivery : '/$rawDelivery';
        fullUrl = '$base$path';
      }
      if (!fullUrl.contains('api_key=') && mediaHelper.apiKey.isNotEmpty) {
        fullUrl = '$fullUrl${fullUrl.contains('?') ? '&' : '?'}api_key=${mediaHelper.apiKey}';
      }
      return fullUrl;
    }
    return mediaHelper.getSubtitleUrl(
      item.id,
      source.id,
      stream.index,
      stream.codec ?? 'srt',
    );
  }

  /// 从 Emby 远端字幕流手动挂载外挂字幕
  Future<bool> loadEmbyExternalSubtitle(MediaStream stream) async {
    final item = _currentItem;
    if (item == null || !videoEngine.isInitialized) return false;
    final activeSource =
        item.mediaSources?.firstWhereOrNull((s) => s.id == _mediaSourceId) ??
        item.mediaSources?.firstOrNull;
    if (activeSource == null) return false;

    final url = _buildEmbySubtitleUrl(item, activeSource, stream);
    if (url.isEmpty) return false;

    final title = stream.displayTitle ??
        stream.displayLanguage ??
        stream.language ??
        'Subtitle #${stream.index}';
    await engine.addExternalSubtitle(
      url,
      title: title,
      language: stream.language,
    );
    unawaited(
      _playerPersist?.saveTrackPreference(
        _trackPrefKey(item),
        'subtitle',
        stream.language,
        title,
      ),
    );
    notifyListeners();
    return true;
  }

  /// 从本地文件路径加载外挂字幕 (.ass / .srt / .vtt)
  Future<bool> loadExternalSubtitleFile(String filePath, {String? title}) async {
    if (filePath.trim().isEmpty || !videoEngine.isInitialized) return false;
    final dotIndex = filePath.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == filePath.length - 1) return false;
    final ext = filePath.substring(dotIndex + 1).toLowerCase();
    if (!_supportedSubtitleExtensions.contains(ext)) return false;

    final normalizedUri =
        filePath.contains('://') ? filePath : Uri.file(filePath).toString();
    final slashIdx = filePath.replaceAll('\\', '/').lastIndexOf('/');
    final fileName = slashIdx != -1 ? filePath.substring(slashIdx + 1) : filePath;
    final effectiveTitle =
        (title != null && title.isNotEmpty) ? title : fileName;

    await engine.addExternalSubtitle(normalizedUri, title: effectiveTitle);
    final item = _currentItem;
    if (item != null) {
      unawaited(
        _playerPersist?.saveTrackPreference(
          _trackPrefKey(item),
          'subtitle',
          null,
          effectiveTitle,
        ),
      );
    }
    notifyListeners();
    return true;
  }

  Future<void> _loadDanmuForItem(EmbyItem item, int generation) async {
    final isEpisode = item.type == 'Episode';
    final danmuTitle = isEpisode ? (item.seriesName ?? item.name) : item.name;
    final seasonNumber = isEpisode ? item.parentIndexNumber : null;
    final episodeNumber = isEpisode ? item.indexNumber : null;

    if (_playerPersist != null) {
      final remembered = await _playerPersist.getDanmuPreference(
        _trackPrefKey(item),
      );
      if (_isDisposed || generation != _loadGeneration) return;
      if (remembered != null) {
        final loaded = await danmuManager.loadFromRememberedAnime(
          remembered.animeId,
          animeTitle: remembered.animeTitle,
          episodeNumber: episodeNumber,
          episodeOffset: remembered.episodeOffset,
        );
        if (loaded || _isDisposed || generation != _loadGeneration) {
          return;
        }
      }
    }

    await danmuManager.autoLoadDanmu(
      danmuTitle,
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
    );
    if (_isDisposed || generation != _loadGeneration) return;

    final rememberEnabled = locator.isRegistered<SettingsCubit>() &&
        locator<SettingsCubit>().state.isRememberDanmuSourceEnabled;
    final match = danmuManager.lastMatchResult;
    if (rememberEnabled &&
        _playerPersist != null &&
        match != null &&
        match.animeId != null &&
        match.animeId! > 0) {
      unawaited(
        _playerPersist.saveDanmuPreference(
          _trackPrefKey(item),
          animeId: match.animeId!,
          animeTitle: match.animeTitle ?? danmuTitle,
        ),
      );
    }
  }

  /// 手动选择弹幕剧集后保存 seriesId 跨集弹幕源记忆并立即加载
  Future<void> onDanmuEpisodeManuallySelected(
    DandanAnime anime,
    DandanEpisode episode,
  ) async {
    final item = _currentItem;
    if (item != null && _playerPersist != null) {
      final epNum = item.indexNumber;
      final dandanNum = double.tryParse(episode.episodeNumber)?.round();
      final offset = (epNum != null && dandanNum != null) ? (dandanNum - epNum) : 0;
      unawaited(
        _playerPersist.saveDanmuPreference(
          _trackPrefKey(item),
          animeId: anime.animeId,
          animeTitle: anime.animeTitle,
          episodeOffset: offset,
        ),
      );
    }
    await danmuManager.selectManualEpisode(anime, episode);
  }

  // --- 占位与清理 ---
  void shutdown() { engine.stop(); }
  
  Future<void> castCurrentMedia() async { 
    if (_currentItem == null) return;
    final castController = locator<CastController>();
    if (!castController.isConnected) {
      logger.i('Cast device not connected');
      return;
    }
    
    final url = await mediaHelper.getBestPlayUrl(_currentItem!, mediaSourceId: _mediaSourceId);
    await castController.castUrl(url, title: _currentItem!.name);
    await engine.pause(); // 投屏后暂停本地播放
    _reportProgress(eventName: 'Pause');
    logger.i('Casting to ${castController.selectedDevice?.name}');
  }
  
  // 适配 Delegate 的 VoidCallback 需求
  Future<void> enterPictureInPicture() async { 
    try {
      final double safeWidth = (_native.state.width ?? 1920).toDouble();
      final double safeHeight = (_native.state.height ?? 1080).toDouble();
      final double aspectRatio = (safeWidth > 0 && safeHeight > 0) ? (safeWidth / safeHeight) : 1.77;
      await PipService.enterPip(aspectRatio: aspectRatio);
    } catch (e) {
      logger.e('Failed to enter PiP: $e');
    }
  }

  void _attachListeners() {
    if (_listenersAttached || _isDisposed || !videoEngine.isInitialized) {
      return;
    }
    _listenersAttached = true;

    _startNetworkSpeedPolling();

    if (_connectivityService != null) {
      _subscriptions.add(
        _connectivityService.networkChangeStream.listen(_handleNetworkChange),
      );
    }

    _subscriptions.add(
      PipService.onPipModeChanged.listen((inPip) {
        if (_isDisposed) return;
        _isInPipMode = inPip;
        notifyListeners();
      }),
    );

    _subscriptions.add(engine.errorStream.listen(_handlePlaybackError));
    _subscriptions.add(engine.positionStream.listen((p) { 
      _position = p;
      if (p > Duration.zero) {
        _hasStartedPlaying = true;
        _loadingWatchdogTimer?.cancel();
      }
      _checkAndPreloadNextEpisode();
      // 优化：不再此处调用 notifyListeners() 以避免全屏 UI 每一帧都重绘。
      // 进度条应直接监听 engine.positionStream。
    }));
    _subscriptions.add(engine.durationStream.listen((d) { 
      _duration = d; 
      notifyListeners(); 
    }));
    _subscriptions.add(engine.playingStream.listen((p) {
      if (p) {
        _status = PlayerStatus.playing;
        _hasStartedPlaying = true;
        _markRecoverySucceeded();
        notifyListeners();
      } else if (!_isRecovering &&
          _status != PlayerStatus.loading &&
          _status != PlayerStatus.error &&
          _status != PlayerStatus.completed) {
        _status = PlayerStatus.paused;
        notifyListeners();
      }
    }));
    _subscriptions.add(engine.bufferingStream.listen((b) {
      if (b) {
        if (_status != PlayerStatus.loading) {
          _status = PlayerStatus.buffering;
        }
        notifyListeners();
      } else if (_native.state.playing) {
        _status = PlayerStatus.playing;
        _hasStartedPlaying = true;
        _markRecoverySucceeded();
        notifyListeners();
      } else if (!_isRecovering &&
          _status != PlayerStatus.loading &&
          _status != PlayerStatus.error &&
          _status != PlayerStatus.completed) {
        _status = PlayerStatus.paused;
        notifyListeners();
      }
    }));
    
    _subscriptions.add(engine.rateStream.listen((r) {
      _playbackRate = r;
      notifyListeners();
    }));

    _subscriptions.add(engine.completedStream.listen((c) async {
      if (c && _status != PlayerStatus.loading) {
        logger.i('🎬 [PlayerController] 视频播放结束，上报完成');
        await _stopReporting(isCompleted: true); // 播放完成上报 Stop 并标记已观看
        if (hasNext) {
          logger.i('🎬 [PlayerController] 当前视频播放完毕，自动播放下一集');
          await playNext();
        } else {
          _status = PlayerStatus.completed;
          networkSpeedNotifier.value = 0.0;
          notifyListeners();
        }
      }
    }));

    // 监听轨道变化以同步 UI 状态 (解决进入播放后字幕按钮未及时亮起的问题)
    _subscriptions.add(_native.stream.track.listen((_) {
      notifyListeners();
    }));

    // 监听全局设置变化并实时同步到播放内核
    final settingsCubit = locator<SettingsCubit>();
    _subscriptions.add(settingsCubit.stream.listen((state) {
      engine.setSubtitleBlending(state.isSubtitleBlendingEnabled);
      engine.setEmbeddedFonts(state.isEmbeddedFontsEnabled);
      engine.setSubAssOverride(state.subAssOverride);
      engine.setHardwareDecoding(state.hwDec);
    }));

    // 自动/手动选择音轨与字幕轨道（支持详情页传入的索引与持久化偏好记忆）
    _subscriptions.add(engine.tracksStream.listen((_) {
      unawaited(_applyInitialTracks());
    }));
  }

  Future<void> _applyInitialTracks() async {
    if (_isDisposed || _currentItem == null) return;
    final item = _currentItem!;
    final activeSource =
        item.mediaSources?.firstWhereOrNull((s) => s.id == _mediaSourceId) ??
        item.mediaSources?.firstOrNull;

    await _applyInitialAudioTrack(item, activeSource);
    if (_isDisposed || _currentItem?.id != item.id) return;
    await _applyInitialSubtitleTrack(item, activeSource);
  }

  Future<void> _applyInitialAudioTrack(
    EmbyItem item,
    MediaSource? activeSource,
  ) async {
    if (_autoAudioSelected || _isSelectingAudioTrack) return;
    final tracks = _native.state.tracks.audio;
    final physical = tracks.where((t) => t.id != 'no' && t.id != 'auto').toList();
    if (physical.isEmpty) return;

    _isSelectingAudioTrack = true;
    try {
      if (_requestedAudioIndex != null && _requestedAudioIndex! >= 0) {
        final embyAudios =
            activeSource?.mediaStreams.where((s) => s.isAudio).toList() ?? [];
        final target = _matchTrackByEmbyIndex<AudioTrack>(
          requestedIndex: _requestedAudioIndex!,
          embyStreams: embyAudios,
          allTracks: tracks,
          physicalTracks: physical,
          getId: (t) => t.id,
          getLang: (t) => t.language,
          getTitle: (t) => t.title,
        );
        if (target != null) {
          await _native.setAudioTrack(target);
        }
        _autoAudioSelected = true;
        return;
      }

      if (_playerPersist != null) {
        final pref = await _playerPersist.getTrackPreference(
          _trackPrefKey(item),
          'audio',
        );
        if (_isDisposed || _currentItem?.id != item.id) return;
        if (pref != null) {
          final matched = _matchTrackByPreference<AudioTrack>(
            physicalTracks: physical,
            language: pref['language'] as String?,
            title: pref['title'] as String?,
            getLang: (t) => t.language,
            getTitle: (t) => t.title,
          );
          if (matched != null) {
            await _native.setAudioTrack(matched);
          }
        }
      }
      _autoAudioSelected = true;
    } finally {
      _isSelectingAudioTrack = false;
    }
  }

  Future<void> _applyInitialSubtitleTrack(
    EmbyItem item,
    MediaSource? activeSource,
  ) async {
    if (_autoSubtitleSelected || _isSelectingSubtitleTrack) return;
    final tracks = _native.state.tracks.subtitle;
    final physical = tracks.where((t) => t.id != 'no' && t.id != 'auto').toList();
    final externalSubs = activeSource?.mediaStreams
            .where((s) => s.isSubtitle && s.isExternal)
            .toList() ??
        const <MediaStream>[];
    if (physical.isEmpty && externalSubs.isEmpty) return;

    _isSelectingSubtitleTrack = true;
    try {
      if (_requestedSubtitleIndex != null && _requestedSubtitleIndex! >= 0) {
        final embySubs =
            activeSource?.mediaStreams.where((s) => s.isSubtitle).toList() ?? [];
        final target = _matchTrackByEmbyIndex<SubtitleTrack>(
          requestedIndex: _requestedSubtitleIndex!,
          embyStreams: embySubs,
          allTracks: tracks,
          physicalTracks: physical,
          getId: (t) => t.id,
          getLang: (t) => t.language,
          getTitle: (t) => t.title,
        );
        if (target != null) {
          await _native.setSubtitleTrack(target);
        } else {
          final requestedExternal = externalSubs.firstWhereOrNull(
            (s) => s.index == _requestedSubtitleIndex,
          );
          if (requestedExternal != null) {
            await loadEmbyExternalSubtitle(requestedExternal);
          } else if (physical.isNotEmpty) {
            await _native.setSubtitleTrack(physical.first);
          }
        }
        _autoSubtitleSelected = true;
        return;
      }

      if (_playerPersist != null) {
        final pref = await _playerPersist.getTrackPreference(
          _trackPrefKey(item),
          'subtitle',
        );
        if (_isDisposed || _currentItem?.id != item.id) return;
        if (pref != null) {
          final lang = pref['language'] as String?;
          final title = pref['title'] as String?;
          if (lang == 'no' || title == 'no') {
            await _native.setSubtitleTrack(SubtitleTrack.no());
            _autoSubtitleSelected = true;
            return;
          }
          final matched = _matchTrackByPreference<SubtitleTrack>(
            physicalTracks: physical,
            language: lang,
            title: title,
            getLang: (t) => t.language,
            getTitle: (t) => t.title,
          );
          if (matched != null) {
            await _native.setSubtitleTrack(matched);
            _autoSubtitleSelected = true;
            return;
          }
          final matchedExternal = _matchTrackByPreference<MediaStream>(
            physicalTracks: externalSubs,
            language: lang,
            title: title,
            getLang: (s) => s.language,
            getTitle: (s) => s.displayTitle ?? s.displayLanguage,
          );
          if (matchedExternal != null) {
            await loadEmbyExternalSubtitle(matchedExternal);
            _autoSubtitleSelected = true;
            return;
          }
        }
      }

      // 默认逻辑：优先选第一个真实的物理轨道，其次远端外挂字幕
      if (physical.isNotEmpty) {
        await _native.setSubtitleTrack(physical.first);
      } else if (externalSubs.isNotEmpty) {
        await loadEmbyExternalSubtitle(externalSubs.first);
      }
      _autoSubtitleSelected = true;
    } finally {
      _isSelectingSubtitleTrack = false;
    }
  }

  T? _matchTrackByEmbyIndex<T>({
    required int requestedIndex,
    required List<MediaStream> embyStreams,
    required List<T> allTracks,
    required List<T> physicalTracks,
    required String Function(T) getId,
    required String? Function(T) getLang,
    required String? Function(T) getTitle,
  }) {
    if (embyStreams.isNotEmpty) {
      final relativeIdx = embyStreams.indexWhere((s) => s.index == requestedIndex);
      if (relativeIdx != -1) {
        if (relativeIdx < physicalTracks.length) {
          return physicalTracks[relativeIdx];
        }
        final stream = embyStreams[relativeIdx];
        final matched = _matchTrackByPreference<T>(
          physicalTracks: physicalTracks,
          language: stream.language,
          title: stream.displayTitle,
          getLang: getLang,
          getTitle: getTitle,
        );
        if (matched != null) return matched;
      }
    }

    final byId = physicalTracks.firstWhereOrNull(
      (t) => getId(t) == (requestedIndex + 1).toString() || getId(t) == requestedIndex.toString(),
    );
    if (byId != null) return byId;

    if (requestedIndex < allTracks.length) {
      return allTracks[requestedIndex];
    }
    return null;
  }

  T? _matchTrackByPreference<T>({
    required List<T> physicalTracks,
    required String? language,
    required String? title,
    required String? Function(T) getLang,
    required String? Function(T) getTitle,
  }) {
    final normalizedTitle = (title == null || title == 'null' || title.isEmpty) ? null : title;
    final normalizedLang = (language == null || language == 'null' || language.isEmpty) ? null : language;

    if (normalizedTitle != null) {
      final byTitle = physicalTracks.firstWhereOrNull((t) => getTitle(t) == normalizedTitle);
      if (byTitle != null) return byTitle;
    }
    if (normalizedLang != null) {
      final byLang = physicalTracks.firstWhereOrNull(
        (t) => getLang(t)?.toLowerCase() == normalizedLang.toLowerCase(),
      );
      if (byLang != null) return byLang;

      final canonicalTarget = _normalizeLanguageCode(normalizedLang);
      if (canonicalTarget != null) {
        final byNormalizedLang = physicalTracks.firstWhereOrNull(
          (t) => _normalizeLanguageCode(getLang(t)) == canonicalTarget,
        );
        if (byNormalizedLang != null) return byNormalizedLang;
      }
    }
    return null;
  }

  String? _normalizeLanguageCode(String? raw) {
    if (raw == null || raw.isEmpty || raw == 'null') return null;
    final lower = raw.trim().toLowerCase();
    return switch (lower) {
      'zh' || 'zho' || 'chi' || 'chs' || 'cht' || 'zh-cn' || 'zh-tw' || 'zh-hk' || 'zh-hans' || 'zh-hant' || 'cmn' => 'zh',
      'en' || 'eng' || 'en-us' || 'en-gb' => 'en',
      'ja' || 'jpn' || 'jp' || 'ja-jp' => 'ja',
      'ko' || 'kor' || 'ko-kr' => 'ko',
      _ => lower,
    };
  }

  void _handlePlaybackError(String err) {
    if (_isDisposed || _currentItem == null) return;
    logger.e('Playback error received: $err', tag: 'PlayerController');

    if (_isWithinSafetyWindow &&
        locator<SettingsCubit>().state.hwDec == HwDecType.mediacodec &&
        _isDecoderError(err)) {
      unawaited(_fallbackHwDecAndRetry(_currentItem!, startTime: _currentResumePosition()));
      return;
    }

    if (!_isAuthError(err) &&
        (_isRecoverableNetworkError(err) ||
            !(_connectivityService?.isConnected ?? true) ||
            _status == PlayerStatus.loading ||
            _status == PlayerStatus.buffering)) {
      _loadingWatchdogTimer?.cancel();
      _scheduleNetworkRecovery(
        reason: PlayerRetryReason.connectionInterrupted,
        rawError: err,
      );
      return;
    }

    _failPlayback(err);
  }

  void _handleNetworkChange(NetworkChangeEvent event) {
    if (_isDisposed || _currentItem == null) return;

    if (!event.isConnected) {
      if (_status == PlayerStatus.loading ||
          _status == PlayerStatus.buffering ||
          _isRecovering) {
        logger.w('📡 [PlayerController] 播放加载期间网络断开 (${event.reason})，等待网络恢复...', tag: 'PlayerController');
        _isWaitingForNetwork = true;
        _networkRecoveryTimer?.cancel();
        _networkDebounceTimer?.cancel();
        _loadingWatchdogTimer?.cancel();
        _showRetryOSD = true;
        _retryReason = PlayerRetryReason.networkDisconnected;
        _retryOSDMessage = '网络已断开，等待重新连接...';
        notifyListeners();
      }
      return;
    }

    // 仅在加载、缓冲、等待网络或因网络失败后，响应网络切换/重连
    final bool shouldRecover =
        _isWaitingForNetwork ||
        _status == PlayerStatus.loading ||
        _status == PlayerStatus.buffering ||
        (_status == PlayerStatus.error && _lastNetworkError != null);

    if (!shouldRecover) return;

    logger.i('📡 [PlayerController] 检测到网络切换/恢复 (${event.reason})，准备恢复播放加载...', tag: 'PlayerController');

    _networkDebounceTimer?.cancel();
    final delay = (_status == PlayerStatus.buffering && !_isWaitingForNetwork)
        ? const Duration(milliseconds: 800)
        : const Duration(milliseconds: 400);

    _networkDebounceTimer = Timer(delay, () {
      if (_isDisposed || _currentItem == null) return;
      if (_status == PlayerStatus.playing && !_isWaitingForNetwork) {
        _markRecoverySucceeded();
        return;
      }
      _isWaitingForNetwork = false;
      // 切换到新网络后重置重试配额，避免旧网络耗尽次数
      _networkRetryCount = 0;
      _scheduleNetworkRecovery(
        reason: PlayerRetryReason.networkSwitched,
        immediate: true,
      );
    });
  }

  void _scheduleNetworkRecovery({
    required PlayerRetryReason reason,
    String? rawError,
    bool immediate = false,
  }) {
    if (_isDisposed || _currentItem == null) return;
    if (rawError != null) {
      _lastNetworkError = rawError;
    }

    // 若当前无网络连接，挂起等待网络可用通知
    if (_connectivityService != null && !_connectivityService.isConnected) {
      _isWaitingForNetwork = true;
      _isRecovering = true;
      _networkRecoveryTimer?.cancel();
      _loadingWatchdogTimer?.cancel();
      _status = _hasStartedPlaying ? PlayerStatus.buffering : PlayerStatus.loading;
      _showRetryOSD = true;
      _retryReason = PlayerRetryReason.networkDisconnected;
      _retryOSDMessage = '网络已断开，等待重新连接...';
      notifyListeners();
      return;
    }

    if (_networkRetryCount >= _maxNetworkRetries) {
      logger.e('❌ [PlayerController] 网络恢复重试次数已耗尽 ($_maxNetworkRetries)', tag: 'PlayerController');
      _failPlayback(_lastNetworkError ?? rawError ?? 'Network connection failed');
      return;
    }

    if (_isRecovering && !immediate) {
      // 已有恢复定时器在排队，避免重复叠加
      return;
    }

    _networkRecoveryTimer?.cancel();
    _loadingWatchdogTimer?.cancel();
    _isRecovering = true;
    _networkRetryCount++;

    final int delayMs = immediate
        ? 0
        : switch (_networkRetryCount) {
            1 => 800,
            2 => 2000,
            3 => 3500,
            _ => 5000,
          };

    _status = _hasStartedPlaying ? PlayerStatus.buffering : PlayerStatus.loading;
    _errorMessage = null;
    _showRetryOSD = true;
    _retryReason = reason;
    _retryOSDMessage = '正在重新连接 ($_networkRetryCount/$_maxNetworkRetries)...';
    notifyListeners();

    logger.i(
      '🔄 [PlayerController] 调度网络恢复重试 ($_networkRetryCount/$_maxNetworkRetries), delay=${delayMs}ms, reason=$reason',
      tag: 'PlayerController',
    );

    void triggerReload() {
      if (_isDisposed || _currentItem == null) return;
      final int generation = ++_loadGeneration;
      unawaited(
        _executeLoad(
          _currentItem!,
          mediaSourceId: _mediaSourceId,
          startTime: _currentResumePosition(),
          generation: generation,
          forceRefreshUrl: true,
        ),
      );
    }

    if (delayMs == 0) {
      triggerReload();
    } else {
      _networkRecoveryTimer = Timer(Duration(milliseconds: delayMs), triggerReload);
    }
  }

  void _startLoadingWatchdog(int generation) {
    _loadingWatchdogTimer?.cancel();
    _loadingWatchdogTimer = Timer(const Duration(seconds: 20), () {
      if (_isDisposed || generation != _loadGeneration || _currentItem == null) {
        return;
      }
      final bool isStillStuckLoading =
          _status == PlayerStatus.loading ||
          (_status == PlayerStatus.buffering && !_hasStartedPlaying);
      if (isStillStuckLoading && _native.state.buffer == Duration.zero) {
        logger.w('⏱️ [PlayerController] 起播加载超时 (20s)，触发自动重连...', tag: 'PlayerController');
        _scheduleNetworkRecovery(
          reason: PlayerRetryReason.loadingTimeout,
          rawError: 'Loading timeout',
        );
      }
    });
  }

  void _markRecoverySucceeded() {
    _loadingWatchdogTimer?.cancel();
    _networkRecoveryTimer?.cancel();
    _networkDebounceTimer?.cancel();
    _networkRetryCount = 0;
    _isWaitingForNetwork = false;
    _isRecovering = false;
    _lastNetworkError = null;
    if (_showRetryOSD && _retryReason != PlayerRetryReason.hwDecFallback) {
      _showRetryOSD = false;
      _retryReason = PlayerRetryReason.none;
      _retryOSDMessage = '';
    }
  }

  void _failPlayback(String err) {
    _cancelRecoveryTimers();
    _isWaitingForNetwork = false;
    _isRecovering = false;
    _showRetryOSD = false;
    _retryReason = PlayerRetryReason.none;
    _retryOSDMessage = '';
    _status = PlayerStatus.error;
    _errorMessage = err;
    notifyListeners();
  }

  void _cancelRecoveryTimers() {
    _networkRecoveryTimer?.cancel();
    _networkRecoveryTimer = null;
    _networkDebounceTimer?.cancel();
    _networkDebounceTimer = null;
    _loadingWatchdogTimer?.cancel();
    _loadingWatchdogTimer = null;
    _hwFallbackOsdTimer?.cancel();
    _hwFallbackOsdTimer = null;
    _boundaryOsdTimer?.cancel();
    _boundaryOsdTimer = null;
  }

  Duration? _currentResumePosition() =>
      _position > Duration.zero ? _position : _pendingResumeTime;

  bool _isAuthError(String err) =>
      err.contains('401') || err.contains('Unauthorized');

  bool _isDecoderError(String err) {
    final lower = err.toLowerCase();
    return lower.contains('codec') ||
        lower.contains('hardware_limit') ||
        lower.contains('no_exceeds_capabilities') ||
        lower.contains('decoder failed') ||
        lower.contains('mediacodec');
  }

  bool _isRecoverableNetworkError(String err) {
    final lower = err.toLowerCase();
    return lower.contains('failed to open') ||
        lower.contains('error opening') ||
        lower.contains('ffurl_read') ||
        lower.contains('0xffffff92') ||
        lower.contains('timeout') ||
        lower.contains('timed out') ||
        lower.contains('connection') ||
        lower.contains('network') ||
        lower.contains('unreachable') ||
        lower.contains('broken pipe') ||
        lower.contains('reset by peer') ||
        lower.contains('abort') ||
        lower.contains('resolve') ||
        lower.contains('host') ||
        lower.contains('socket') ||
        lower.contains('end of file') ||
        lower.contains('403') ||
        lower.contains('forbidden') ||
        lower.contains('500') ||
        lower.contains('502') ||
        lower.contains('503') ||
        lower.contains('504') ||
        lower.contains('tls') ||
        lower.contains('ssl') ||
        lower.contains('handshake') ||
        lower.contains('dioexception') ||
        lower.contains('networkexception') ||
        err.contains('外部直链');
  }

  Future<void> _fallbackHwDecAndRetry(EmbyItem item, {Duration? startTime}) async {
    _clearPlaybackSafetyStatus();
    
    // 回退至 autoSafe
    final settingsCubit = locator<SettingsCubit>();
    await settingsCubit.updateHwDec(HwDecType.autoSafe);
    
    // 显示 OSD 提示
    _showRetryOSD = true;
    _retryReason = PlayerRetryReason.hwDecFallback;
    _retryOSDMessage = '检测到硬解兼容性问题，已自动切换为兼容模式';
    notifyListeners();

    // 重新加载播放
    final int generation = ++_loadGeneration;
    _status = PlayerStatus.loading;
    notifyListeners();
    await _executeLoad(
      item,
      mediaSourceId: _mediaSourceId,
      startTime: startTime,
      generation: generation,
      forceRefreshUrl: false,
    );

    // 4 秒后隐藏 OSD
    _hwFallbackOsdTimer?.cancel();
    _hwFallbackOsdTimer = Timer(const Duration(seconds: 4), () {
      if (_isDisposed) return;
      if (_retryReason == PlayerRetryReason.hwDecFallback) {
        _showRetryOSD = false;
        _retryReason = PlayerRetryReason.none;
        _retryOSDMessage = '';
        notifyListeners();
      }
    });
  }

  /// 检查并在播放进度达到 85% 或剩余不足 60 秒时自动预解析下一集直链
  void _checkAndPreloadNextEpisode() {
    if (!hasNext || _isPreloadingNext || _duration == Duration.zero) return;

    final nextItem = _playlist[_currentIndex + 1];
    if (_preloadedItemId == nextItem.id) return;

    final settings = locator<SettingsCubit>().state;
    if (!settings.isPreloadNextEpisodeEnabled) return;

    final double progress = _position.inMilliseconds / _duration.inMilliseconds;
    final int remainingSeconds = (_duration - _position).inSeconds;
    if (progress >= 0.85 || remainingSeconds <= 60) {
      _isPreloadingNext = true;
      _preloadedItemId = nextItem.id;
      logger.i('🚀 [PlayerController] 触发下一集直链预解析: ${nextItem.name}');

      unawaited(
        mediaHelper.getBestPlayUrl(nextItem).then((url) {
          logger.i('✅ [PlayerController] 下一集直链预解析完成: ${nextItem.name}');
        }).catchError((Object e) {
          logger.w('⚠️ [PlayerController] 下一集直链预解析失败: $e');
        }).whenComplete(() {
          _isPreloadingNext = false;
        }),
      );
    }
  }

  void _startNetworkSpeedPolling() {
    _networkSpeedTimer?.cancel();
    _networkSpeedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(_sampleNetworkSpeed());
    });
  }

  void _stopNetworkSpeedPolling() {
    _networkSpeedTimer?.cancel();
    _networkSpeedTimer = null;
    if (networkSpeedNotifier.value != 0.0) {
      networkSpeedNotifier.value = 0.0;
    }
  }

  Future<void> _sampleNetworkSpeed() async {
    if (_isDisposed || _isSamplingSpeed || !videoEngine.isInitialized) return;
    final bool isActiveTransfer =
        _status == PlayerStatus.playing ||
        _status == PlayerStatus.buffering ||
        _status == PlayerStatus.loading;
    if (!isActiveTransfer) {
      if (networkSpeedNotifier.value != 0.0) {
        networkSpeedNotifier.value = 0.0;
      }
      return;
    }

    _isSamplingSpeed = true;
    try {
      final speed = await engine.getNetworkSpeedBytesPerSec();
      if (!_isDisposed && networkSpeedNotifier.value != speed) {
        networkSpeedNotifier.value = speed;
      }
    } catch (_) {
      // 忽略单次采样失败
    } finally {
      _isSamplingSpeed = false;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    ++_loadGeneration;
    _cancelRecoveryTimers();
    _stopNetworkSpeedPolling();
    _stopStatsPolling();
    networkSpeedNotifier.dispose();
    statsNotifier.dispose();
    _clearPlaybackSafetyStatus();
    unawaited(_stopReporting()); // 销毁时开始上报 Stopped
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    danmuManager.dispose();
    super.dispose();
  }
}

extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (final element in this) { 
      if (test(element)) return element; 
    }
    return null;
  }
}
