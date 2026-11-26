import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:xremby/features/player/core/video_engine.dart';
import 'package:xremby/features/player/data/models/dandan_model.dart';
import 'package:xremby/features/player/data/models/danmu_model.dart';
import 'package:xremby/features/player/data/models/danmu_source.dart';
import 'package:xremby/features/player/data/services/danmu_service.dart';
import 'package:xremby/features/player/data/services/danmu_settings.dart';
import 'package:xremby/features/player/vendor/danmaku_vendor.dart';
import 'package:xremby/shared/utils/logger.dart';

class DanmuManager extends ChangeNotifier {
  DanmuManager({required this.videoEngine, required this.logger})
    : _service = DanmuService() {
    controller = DanmakuController();
  }

  final VideoEngine videoEngine;
  final LogService logger;
  final DanmuService _service;

  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  MatchResult? _lastMatchResult;
  MatchResult? get lastMatchResult => _lastMatchResult;

  late final DanmakuController controller;
  // final List<DanmakuItem> _bufferedItems = []; // No longer needed

  StreamSubscription<Duration>? _posSubscription;
  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<double>? _rateSubscription; 

  bool _isEnabled = true;

  bool get isUserEnabled => _isEnabled;

  bool _isBlocked = false;
  bool get isBlocked => _isBlocked;

  bool get isEnabled => _isEnabled && !_isBlocked;

  // View registration no longer needed as DanmakuView handles its own link to the persistent controller

  Future<void> init() async {
    if (DanmuSettings.isInitialized) {
      _isEnabled = DanmuSettings.instance.showDanmu;
    } else {
      _isEnabled = DanmuSettings.instance.showDanmu;
    }


    if (!videoEngine.isInitialized) return;

    await _posSubscription?.cancel();
    await _playingSubscription?.cancel();
    await _rateSubscription?.cancel();

    if (videoEngine.isInitialized) {
      final snapshot = videoEngine.engine.snapshot;
      if (snapshot.rate != 1.0) {
        controller.playbackRate = snapshot.rate;
      }
      if (snapshot.isPlaying && _isEnabled) {
        controller.resume();
        controller.seek(snapshot.position.inMilliseconds);
      }
    }

    final engine = videoEngine.engine;

    _playingSubscription = engine.playingStream.listen((playing) {
      if (!_isEnabled) return;
      if (playing) {
        controller.resume();
      } else {
        controller.pause();
      }
    });

    _posSubscription = engine.positionStream.listen((pos) {
      if (!_isDisposed) {
        final ms = pos.inMilliseconds;
        controller.updateTime(ms, maxCount: DanmuSettings.instance.maxCount);
      }
    });

    _rateSubscription = engine.rateStream.listen((rate) {
      if (!_isDisposed) {
        controller.playbackRate = rate;
      }
    });
  }

  Future<void> load(String query) async {
    if (query.isEmpty || _isDisposed) return;

    logger.d('🔍 [Danmu] Loading for: $query', tag: 'DanmuManager');
    _lastMatchResult = null;
    notifyListeners();

    try {
      final danmus = await _service.fetchDanmu(query);
      if (_isDisposed) return;
      if (danmus.isNotEmpty) {
        _addDanmusToController(danmus, clear: true);
      }
    } catch (e) {
      if (!_isDisposed) {
        logger.e('❌ [Danmu] Load failed', error: e, tag: 'DanmuManager');
      }
    }
  }

  Future<List<DandanAnime>> searchAnime(String keyword) async {
    if (_isDisposed) return [];
    return _service.searchAnime(keyword);
  }

  Future<List<DandanEpisode>> getEpisodes(int animeId) async {
    if (_isDisposed) return [];
    return _service.getEpisodes(animeId);
  }

  Future<void> loadEpisode(int episodeId) async {
    if (_isDisposed) return;
    logger.d('🔍 [Danmu] Loading episode: $episodeId', tag: 'DanmuManager');
    try {
      final danmus = await _service.getComments(episodeId);
      if (_isDisposed) return;
      _addDanmusToController(danmus, clear: true);
    } catch (e) {
      if (!_isDisposed) {
        logger.e(
          '❌ [Danmu] Load episode failed',
          error: e,
          tag: 'DanmuManager',
        );
      }
    }
  }

  /// 手动选择弹幕剧集，更新当前匹配元信息并加载弹幕
  Future<void> selectManualEpisode(
    DandanAnime anime,
    DandanEpisode episode,
  ) async {
    if (_isDisposed) return;
    try {
      final danmus = await _service.getComments(episode.episodeId);
      if (_isDisposed) return;
      _lastMatchResult = MatchResult(
        isMatched: true,
        animeId: anime.animeId,
        animeTitle: anime.animeTitle,
        episodeId: episode.episodeId,
        episodeTitle: episode.episodeTitle,
        episodeNumber: episode.episodeNumber,
        count: danmus.length,
      );
      if (danmus.isNotEmpty) {
        _addDanmusToController(danmus, clear: true);
      } else {
        notifyListeners();
      }
    } catch (e) {
      if (!_isDisposed) {
        logger.e('❌ [Danmu] Select manual episode failed', error: e, tag: 'DanmuManager');
      }
    }
  }

  /// 基于已记忆的番剧 ID 自动定位对应集数的弹幕
  Future<bool> loadFromRememberedAnime(
    int animeId, {
    required String animeTitle,
    int? episodeNumber,
    int episodeOffset = 0,
  }) async {
    if (animeId <= 0 || _isDisposed || _isBlocked) return false;
    try {
      final episodes = await _service.getEpisodes(animeId);
      if (_isDisposed || episodes.isEmpty) return false;

      final targetNum = episodeNumber != null ? episodeNumber + episodeOffset : null;
      DandanEpisode selected = episodes.first;
      if (targetNum != null) {
        for (final ep in episodes) {
          final parsed = double.tryParse(ep.episodeNumber);
          if (parsed != null && (parsed - targetNum).abs() < 0.1) {
            selected = ep;
            break;
          }
        }
      }

      final danmus = await _service.getComments(selected.episodeId);
      if (_isDisposed) return false;

      _lastMatchResult = MatchResult(
        isMatched: true,
        animeId: animeId,
        animeTitle: animeTitle,
        episodeId: selected.episodeId,
        episodeTitle: selected.episodeTitle,
        episodeNumber: selected.episodeNumber,
        count: danmus.length,
      );
      if (danmus.isNotEmpty) {
        _addDanmusToController(danmus, clear: true);
      } else {
        notifyListeners();
      }
      logger.i(
        '🎯 [Danmu] 继承记忆弹幕源: $animeTitle (#$animeId) -> ${selected.episodeTitle} (${danmus.length}条)',
        tag: 'DanmuManager',
      );
      return danmus.isNotEmpty;
    } catch (e) {
      if (!_isDisposed) {
        logger.w('⚠️ [Danmu] 记忆弹幕源加载失败: $e', tag: 'DanmuManager');
      }
      return false;
    }
  }

  Future<bool> autoLoadDanmu(
    String mediaTitle, {
    int? seasonNumber,
    int? episodeNumber,
  }) async {
    if (mediaTitle.isEmpty || _isDisposed) return false;

    logger.d(
      '🔍 [Danmu] Auto matching: $mediaTitle (S$seasonNumber E$episodeNumber)',
      tag: 'DanmuManager',
    );
    _lastMatchResult = null;
    notifyListeners();

    try {
      final danmus = await _service.fetchDanmu(
        mediaTitle,
        seasonNumber: seasonNumber,
        episodeNumber: episodeNumber,
        onMatch: (result) {
          if (_isDisposed) return;
          _lastMatchResult = result;
          notifyListeners();
        },
      );

      if (_isDisposed) return false;
      if (danmus.isNotEmpty) {
        _addDanmusToController(danmus, clear: true);

        if (_lastMatchResult != null) {
          _lastMatchResult = _lastMatchResult!.copyWith(count: danmus.length);
          notifyListeners();
        }

        return true;
      } else {
        logger.d(
          '⚠️ [Danmu] No match found for: $mediaTitle',
          tag: 'DanmuManager',
        );
      }
    } catch (e) {
      if (!_isDisposed) {
        logger.e('❌ [Danmu] Auto match failed', error: e, tag: 'DanmuManager');
      }
    }
    return false;
  }

  Future<bool> loadByUrl(String videoUrl) async {
    if (videoUrl.isEmpty || _isDisposed) return false;
    logger.d('🔍 [Danmu] Loading by URL: $videoUrl', tag: 'DanmuManager');
    try {
      final danmus = await _service.getCommentsByUrl(videoUrl);
      if (_isDisposed) return false;
      if (danmus.isNotEmpty) {
        _addDanmusToController(danmus, clear: true);
        return true;
      }
    } catch (e) {
      if (!_isDisposed) {
        logger.e('❌ [Danmu] Load by URL failed', error: e, tag: 'DanmuManager');
      }
    }
    return false;
  }

  void _addDanmusToController(List<DanmuItem> danmus, {bool clear = false}) {
    if (danmus.isEmpty) return;

    final items = danmus
        .map(
          (e) => DanmakuItem(
            e.content,
            time: (e.time * 1000).toInt(),
            color: e.color,
            type: e.type == 1 ? DanmakuItemType.scroll : DanmakuItemType.top,
          ),
        )
        .toList();

    controller.addItems(items);

    if (videoEngine.isInitialized) {
      final snapshot = videoEngine.engine.snapshot;
      if (snapshot.isPlaying && isEnabled) {
        controller.resume();
        logger.d(
          '🎬 [Danmu] Controller resumed after loading',
          tag: 'DanmuManager',
        );
      }
    }

    logger.i('✅ [Danmu] Loaded ${items.length} items', tag: 'DanmuManager');
  }

  List<DanmuSource> get sources => DanmuSettings.instance.sources;
  DanmuSource? get selectedSource => DanmuSettings.instance.selectedSource;

  DanmakuOption get option => DanmakuOption(
    fontSize: DanmuSettings.instance.fontSize,
    opacity: DanmuSettings.instance.opacity,
    speed: DanmuSettings.instance.speed,
    area: DanmuSettings.instance.area,
    hideTop: !DanmuSettings.instance.showTop,
    hideBottom: !DanmuSettings.instance.showBottom,
    hideScroll: !DanmuSettings.instance.showScroll,
    showOutline: DanmuSettings.instance.showOutline,
    showColor: DanmuSettings.instance.showColor,
    delay: DanmuSettings.instance.delay,
    maxCount: DanmuSettings.instance.maxCount,
    lineSpacing: DanmuSettings.instance.lineSpacing,
  );

  void updateSettings(FutureOr<void> Function(DanmuSettings settings) updater) async {
    await updater(DanmuSettings.instance);
    await DanmuSettings.instance.save();
    notifyListeners();
  }

  void resetSettings() {
    DanmuSettings.instance.resetToDefault();
    notifyListeners();
  }

  void toggle(bool enabled) {
    if (_isEnabled == enabled || _isDisposed) return;
    _isEnabled = enabled;

    if (DanmuSettings.isInitialized) {
      DanmuSettings.instance.showDanmu = enabled;
      DanmuSettings.instance.save();
    }

    if (!enabled) {
      controller.pause();
      controller.clearScreen();
    } else if (videoEngine.isInitialized) {
      final snapshot = videoEngine.engine.snapshot;
      if (snapshot.isPlaying) {
        controller.resume();
      }
      controller.seek(snapshot.position.inMilliseconds);
    }
    notifyListeners();
  }

  void clearDanmu() {
    if (_isDisposed) return;
    logger.d('🧹 [Danmu] Clearing all danmu data', tag: 'DanmuManager');
    controller.clear();
    // _bufferedItems.clear(); // No longer needed
    _lastMatchResult = null;
    notifyListeners();
  }

  void setBlocked(bool blocked) {
    if (_isBlocked == blocked || _isDisposed) return;
    logger.i(
      '🛡️ [Danmu] 拦截状态变更: $_isBlocked -> $blocked',
      tag: 'DanmuManager',
    );
    _isBlocked = blocked;
    _service.isBlocked = blocked;

    if (blocked) {
      clearDanmu();
      controller.pause();
    } else if (videoEngine.isInitialized) {
      final snapshot = videoEngine.engine.snapshot;
      if (snapshot.isPlaying && _isEnabled) {
        controller.resume();
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _posSubscription?.cancel();
    _playingSubscription?.cancel();
    _rateSubscription?.cancel(); 
    controller.dispose();
    super.dispose();
  }
}
