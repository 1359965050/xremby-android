import 'dart:async';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/mappers/local_item_mapper.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/library_repository.dart';
import 'package:xremby/data/repositories/media_repository.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/features/details/logic/details_state.dart';
import 'package:xremby/features/player/core/video_engine.dart';

class DetailsCubit extends Cubit<DetailsState> {
  DetailsCubit(EmbyItem initialItem, {this.initialEpisodeId}) 
    : super(DetailsState(
        rootItem: initialItem,
        headerInfo: calculateHeaderInfo(initialItem),
      )) {
    // 立即启动预热与加载
    init();
  }

  final String? initialEpisodeId;
  final _mediaRepository = locator<MediaRepository>();
  final _libraryRepository = locator<LibraryRepository>();
  final _serverManager = locator<ServerManager>();
  final _mediaHelper = locator<MediaHelper>();
  final List<StreamSubscription<dynamic>> _streamSubscriptions = [];
  StreamSubscription<EmbyItem>? _activeItemSubscription;
  bool _isEpisodesLoading = false;

  Future<void> init() async {
    // 1. 立即发射成功状态，利用构造函数中的 initialItem 渲染首屏基础架构 (消除白屏)
    emit(state.copyWith(status: DetailsStatus.success));

    // 2. 立即从本地数据库加载缓存的详细数据，实现 0ms 闪现 SWR 首屏
    unawaited(_loadCachedInfo());

    // 3. [避峰优化] 延迟启动重型任务
    // 避开进场动画最密集的 300ms，防止 CPU 竞争导致转场卡顿
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (isClosed) return;

    // 4. 预热播放引擎 (冷启动 -> 热启动)
    unawaited(locator<VideoEngine>().ensureInitialized());
    
    // 5. 执行全量数据加载 (不再等待，避免阻塞后续逻辑)
    unawaited(loadAllData());

    // 6. 针对电影和单集类可播放项目，立即主动触发活跃项选择，预热/补全媒体源信息 (消除播放首帧卡顿)
    if (state.rootItem.type == 'Movie' || state.rootItem.type == 'Episode') {
      unawaited(selectActiveItem(state.rootItem));
    }
  }

  Future<void> _loadCachedInfo() async {
    try {
      final db = locator<AppDatabase>();
      final localRow = await db.getLocalItem(state.rootItem.id);
      if (localRow != null && !isClosed) {
        final cachedItem = LocalItemMapper.toDomain(localRow);
        
        EmbyItem? active = state.activeItem;
        if (active == null && (cachedItem.type == 'Movie' || cachedItem.type == 'Episode')) {
          active = cachedItem;
        }

        String? sourceId = state.selectedSourceId;
        int? audioIdx = state.selectedAudioIndex;
        int? subIdx = state.selectedSubtitleIndex;

        if ((cachedItem.type == 'Movie' || cachedItem.type == 'Episode') &&
            sourceId == null &&
            cachedItem.mediaSources != null &&
            cachedItem.mediaSources!.isNotEmpty) {
          final source = cachedItem.mediaSources!.firstWhere(
            (s) => s.isDefault,
            orElse: () => cachedItem.mediaSources!.first,
          );
          sourceId = source.id;
          
          final audioStreams = source.mediaStreams.where((s) => s.isAudio).toList();
          if (audioStreams.isNotEmpty) {
            audioIdx = audioStreams.firstWhere((s) => s.isDefault, orElse: () => audioStreams.first).index;
          }

          final subtitleStreams = source.mediaStreams.where((s) => s.isSubtitle).toList();
          if (subtitleStreams.isNotEmpty) {
            subIdx = subtitleStreams.firstWhere((s) => s.isDefault, orElse: () => subtitleStreams.first).index;
          }
        }

        emit(state.copyWith(
          fullItem: cachedItem,
          activeItem: active,
          rootItem: cachedItem,
          headerInfo: calculateHeaderInfo(cachedItem),
          selectedSourceId: sourceId,
          selectedAudioIndex: audioIdx,
          selectedSubtitleIndex: subIdx,
        ));
      }
    } catch (_) {}
  }

  Future<void> loadAllData() async {
    // 1. 核心详情信息 (SWR 模式，带缓存优先)
    _loadFullInfo();

    // 2. 微小错峰加载剧集与周边数据，进一步平滑 UI 展现
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (isClosed) return;

    if (_shouldLoadEpisodes(state.rootItem)) {
      _loadEpisodes();
    }

    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (isClosed) return;

    _loadSimilarItems();
    _loadOtherServerResources();
    _triggerOptimisticPreload();
  }

  static DetailHeaderInfo calculateHeaderInfo(EmbyItem item) {
    String targetId = item.id;
    String? tag = item.backdropImageTag;
    String type = 'Backdrop';

    if (tag == null && item.type == 'Episode') {
      if (item.parentBackdropImageTags != null && item.parentBackdropImageTags!.isNotEmpty) {
        tag = item.parentBackdropImageTags!.first as String?;
        targetId = item.seriesId ?? item.parentId ?? item.id;
      } else if (item.imageTags != null && item.imageTags!.containsKey('Thumb')) {
        tag = item.imageTags!['Thumb'] as String?;
        type = 'Thumb';
      }
    }

    if (tag == null) {
      tag = item.primaryImageTag;
      type = 'Primary';
    }

    return DetailHeaderInfo(
      imageUrl: targetId,
      imageTag: tag,
      imageType: type,
      title: item.name,
      subtitle: item.type == 'Episode' && item.seriesName != null ? item.seriesName : null,
    );
  }

  void _loadFullInfo() {
    final sub = _mediaRepository.getItemStream(state.rootItem.id).listen(
      (item) async {
        EmbyItem? newActive = state.activeItem;
        if (newActive == null && (item.type == 'Movie' || item.type == 'Episode')) {
          newActive = item;
        }

        if (!isClosed) {
          // 如果当前活跃项就是根项（如电影），同步更新活跃项以获取最新媒体源
          final isActiveRoot = state.activeItem?.id == item.id;
          
          // [新增] 针对电影类项目，如果尚未选择媒体源，则尝试从拉取到的详情中初始化
          String? sourceId = state.selectedSourceId;
          int? audioIdx = state.selectedAudioIndex;
          int? subIdx = state.selectedSubtitleIndex;

          if (item.type == 'Movie' && sourceId == null && item.mediaSources != null && item.mediaSources!.isNotEmpty) {
            final source = item.mediaSources!.firstWhere((s) => s.isDefault, orElse: () => item.mediaSources!.first);
            sourceId = source.id;
            
            final audioStreams = source.mediaStreams.where((s) => s.isAudio).toList();
            if (audioStreams.isNotEmpty) {
              audioIdx = audioStreams.firstWhere((s) => s.isDefault, orElse: () => audioStreams.first).index;
            }

            final subtitleStreams = source.mediaStreams.where((s) => s.isSubtitle).toList();
            if (subtitleStreams.isNotEmpty) {
              subIdx = subtitleStreams.firstWhere((s) => s.isDefault, orElse: () => subtitleStreams.first).index;
            }
          }

          emit(state.copyWith(
            fullItem: item, 
            activeItem: isActiveRoot ? item : (newActive ?? state.activeItem), 
            rootItem: item,
            headerInfo: calculateHeaderInfo(item),
            selectedSourceId: sourceId,
            selectedAudioIndex: audioIdx,
            selectedSubtitleIndex: subIdx,
          ));

          // 如果是活跃项发生了实质性内容更新（如媒体源加载完成），触发预加载
          if (isActiveRoot) {
            _triggerOptimisticPreload();
          }

          // [修复] 如果剧集列表尚未加载，且此时通过详情接口获取到了关键的 seriesId，立即补发加载请求
          if (state.episodes.isEmpty && !_isEpisodesLoading) {
            if (_shouldLoadEpisodes(item)) {
              _loadEpisodes();
            }
          }
        }

        // [优化] 并行异步补全：如果是分集，额外拉取剧集信息以同步收藏状态，但不阻塞主信息显示
        if (item.isEpisode && item.seriesId != null && item.seriesId!.isNotEmpty) {
          _mediaRepository.getItem(item.seriesId!).then((series) {
            if (!isClosed) {
              final updatedRoot = item.copyWith(
                userData: (item.userData ?? const UserData()).copyWith(isFavorite: series.userData?.isFavorite),
              );
              emit(state.copyWith(
                rootItem: updatedRoot,
                headerInfo: calculateHeaderInfo(updatedRoot),
              ));
            }
          }).catchError((_) {});
        }
      },
      onError: (Object e) => debugPrint('DetailsCubit: 加载完整信息失败: $e'),
    );
    _streamSubscriptions.add(sub);
  }

  void _loadEpisodes() {
    final parentId = state.rootItem.seriesId ?? 
                    (state.rootItem.type == 'Episode' ? state.rootItem.parentId : state.rootItem.id);
    
    if (parentId == null) return;
    
    _isEpisodesLoading = true;

    final sub = _libraryRepository.getItemsStream(
      parentId: parentId,
      recursive: true,
      includeItemTypes: 'Season,Episode',
      sortBy: 'ParentIndexNumber,IndexNumber',
      fields: 'Overview,Path,MediaSources,RunTimeTicks,IndexNumber,ParentIndexNumber,UserData,SeriesName,SeriesId,SeriesPrimaryImageTag,PrimaryImageAspectRatio,ProductionYear,CommunityRating,ImageTags,RecursiveItemCount',
    ).listen(
      (items) async {
        final Map<Object, EmbyItem> episodesMap = {};
        final Map<int, EmbyItem> seasonsMap = {};

        for (final item in items) {
          if (item.type == 'Season') {
            seasonsMap[item.indexNumber ?? 1] = item;
          } else if (item.type == 'Episode') {
            final sNum = item.parentIndexNumber ?? 1;
            final eNum = item.indexNumber;
            final Object key =
                (eNum != null && eNum > 0) ? ((sNum << 16) | eNum) : item.id;

            if (!episodesMap.containsKey(key)) {
              episodesMap[key] = item;
            }
          }
        }

        final sortedEpisodes = episodesMap.values.toList()
          ..sort((a, b) {
            final sComp = (a.parentIndexNumber ?? 1).compareTo(b.parentIndexNumber ?? 1);
            if (sComp != 0) return sComp;
            return (a.indexNumber ?? 0).compareTo(b.indexNumber ?? 0);
          });

        // 自动寻找活跃集数
        EmbyItem? active = state.activeItem;
        if (active == null || active.isEpisode) {
          if (initialEpisodeId != null) {
            active = sortedEpisodes.firstWhereOrNull((e) => e.id == initialEpisodeId);
          }
          
          if (active != null) {
            final key = ((active.parentIndexNumber ?? 1) << 16) | (active.indexNumber ?? 0);
            active = episodesMap[key] ?? active;
          } else {
            active = _findDefaultEpisode(sortedEpisodes);
          }
        }

        if (!isClosed) {
          emit(state.copyWith(
            episodes: sortedEpisodes,
            seasonsMap: seasonsMap,
          ));

          // 如果当前没有活跃项目，或者活跃项目发生了变化，初始化之
          if (active != null && state.activeItem?.id != active.id) {
            await selectActiveItem(active);
          }
        }
      },
      onError: (Object e) => debugPrint('DetailsCubit: 加载剧集失败: $e'),
    );
    _streamSubscriptions.add(sub);
    _isEpisodesLoading = false; // 同步部分结束
  }

  EmbyItem? _findDefaultEpisode(List<EmbyItem> episodes) {
    if (episodes.isEmpty) return null;
    try {
      return episodes.firstWhere((e) => (e.userData?.playbackPositionTicks ?? 0) > 0);
    } catch (_) {
      return episodes.first;
    }
  }

  void _loadSimilarItems() {
    final sub = _mediaRepository.getSimilarItemsStream(state.rootItem.id).listen(
      (similar) {
        if (!isClosed) {
          emit(state.copyWith(similarItems: similar));
        }
      },
      onError: (_) {},
    );
    _streamSubscriptions.add(sub);
  }

  Future<void> _loadOtherServerResources() async {
    try {
      final target = state.activeItem ?? state.fullItem ?? state.rootItem;
      if (target.providerIds == null || target.providerIds!.isEmpty) return;

      final results = await _serverManager.findItemOnOtherServers(target);
      if (!isClosed && results.isNotEmpty) {
        emit(state.copyWith(otherServerResources: results));
      }
    } catch (_) {}
  }

  Future<void> _triggerOptimisticPreload() async {
    final target = state.activeItem ?? state.fullItem ?? state.rootItem;
    // [核心修复] 仅对媒体项目进行预加载，避免剧集/季触发 PlaybackInfo 500 错误
    if (target.id.isEmpty || !target.isMedia) return;

    try {
      final playUrl = await _mediaHelper.resolveRemoteUrl(target);
      if (playUrl.isNotEmpty) {
        _mediaHelper.setResolvedUrl(target.id, playUrl);
      }
    } catch (_) {}
  }

  bool _shouldLoadEpisodes(EmbyItem item) =>
      item.type == 'Series' || item.type == 'Season' || item.type == 'Episode';

  Future<void> selectActiveItem(EmbyItem item) async {
    // [优化] 1. 立即触发乐观更新，利用已有基本信息让 UI 瞬间响应（消除卡顿感）
    if (state.activeItem?.id != item.id) {
      emit(state.copyWith(activeItem: item));
    }

    // [核心重构] 2. 使用 getItemStream 监听详情更新 (SWR 模式)
    // 这样能确保：1. 立即获取本地缓存显示  2. 背景静默刷新网络数据并自动更新 UI
    _activeItemSubscription?.cancel();
    _activeItemSubscription = _mediaRepository.getItemStream(item.id).listen(
      (fullItem) {
        if (isClosed) return;

        String? sourceId = state.selectedSourceId;
        int? audioIdx = state.selectedAudioIndex;
        int? subIdx = state.selectedSubtitleIndex;

        // 仅在首次加载或媒体源发生变化时重新初始化默认选择
        final hasMediaSources = fullItem.mediaSources != null && fullItem.mediaSources!.isNotEmpty;
        final isSourceMissing = sourceId == null || !fullItem.mediaSources!.any((s) => s.id == sourceId);

        if (hasMediaSources && isSourceMissing) {
          final source = fullItem.mediaSources!.firstWhere(
            (s) => s.isDefault,
            orElse: () => fullItem.mediaSources!.first,
          );
          sourceId = source.id;

          final audioStreams = source.mediaStreams.where((s) => s.isAudio).toList();
          if (audioStreams.isNotEmpty) {
            audioIdx = audioStreams.firstWhere((s) => s.isDefault, orElse: () => audioStreams.first).index;
          }

          final subtitleStreams = source.mediaStreams.where((s) => s.isSubtitle).toList();
          if (subtitleStreams.isNotEmpty) {
            subIdx = subtitleStreams.firstWhere((s) => s.isDefault, orElse: () => subtitleStreams.first).index;
          }
        }

        emit(state.copyWith(
          activeItem: fullItem,
          selectedSourceId: sourceId,
          selectedAudioIndex: audioIdx,
          selectedSubtitleIndex: subIdx,
        ));

        _triggerOptimisticPreload();
      },
      onError: (Object e) => debugPrint('❌ [DetailsCubit] 详情补全失败: $e'),
    );
  }

  void selectMediaSource(String sourceId) {
    final item = state.activeItem ?? state.fullItem ?? state.rootItem;
    final source = item.mediaSources?.firstWhereOrNull((s) => s.id == sourceId);
    
    int? audioIdx;
    int? subIdx;
    
    if (source != null) {
      final audioStreams = source.mediaStreams.where((s) => s.isAudio).toList();
      if (audioStreams.isNotEmpty) {
        audioIdx = audioStreams.firstWhere((s) => s.isDefault, orElse: () => audioStreams.first).index;
      }
      
      final subtitleStreams = source.mediaStreams.where((s) => s.isSubtitle).toList();
      if (subtitleStreams.isNotEmpty) {
        subIdx = subtitleStreams.firstWhere((s) => s.isDefault, orElse: () => subtitleStreams.first).index;
      }
    }

    emit(state.copyWith(
      selectedSourceId: sourceId,
      selectedAudioIndex: audioIdx,
      selectedSubtitleIndex: subIdx,
    ));
    _triggerOptimisticPreload();
  }

  void selectAudioStream(int index) {
    emit(state.copyWith(selectedAudioIndex: index));
  }

  void selectSubtitleStream(int? index) {
    emit(state.copyWith(selectedSubtitleIndex: index));
  }

  void selectSeason(int season) {
    emit(state.copyWith(selectedSeason: season));
  }

  void toggleEpisodeViewMode() {
    final newMode = state.episodeViewMode == EpisodeViewMode.thumbnail 
        ? EpisodeViewMode.number 
        : EpisodeViewMode.thumbnail;
    emit(state.copyWith(episodeViewMode: newMode));
  }

  void toggleEpisodeSortOrder() {
    emit(state.copyWith(episodeSortAscending: !state.episodeSortAscending));
  }

  Future<void> toggleWatchedStatus() async {
    final item = state.activeItem;
    if (item == null) return;

    final currentPlayed = item.userData?.played ?? false;
    final newPlayed = !currentPlayed;

    final updatedItem = item.copyWith(
      userData: (item.userData ?? const UserData()).copyWith(played: newPlayed),
    );
    
    final updatedEpisodes = List<EmbyItem>.from(state.episodes);
    final idx = updatedEpisodes.indexWhere((e) => e.id == item.id);
    if (idx != -1) updatedEpisodes[idx] = updatedItem;

    if (!isClosed) {
      emit(state.copyWith(activeItem: updatedItem, episodes: updatedEpisodes));
    }

    try {
      await _mediaRepository.togglePlayed(item.id, newPlayed);
    } catch (_) {}
  }

  Future<void> toggleFavoriteStatus() async {
    final currentItem = state.activeItem ?? state.fullItem ?? state.rootItem;
    if (currentItem.id.isEmpty) return;

    String targetId = currentItem.id;
    if (currentItem.isEpisode || currentItem.type == 'Season') {
      if (currentItem.seriesId != null && currentItem.seriesId!.isNotEmpty) {
        targetId = currentItem.seriesId!;
      }
    }

    final isSeriesTarget = targetId != currentItem.id;
    bool currentFavorite;
    if (isSeriesTarget && state.rootItem.id == targetId) {
      currentFavorite = state.rootItem.userData?.isFavorite ?? false;
    } else {
      currentFavorite = currentItem.userData?.isFavorite ?? false;
    }

    final newFavorite = !currentFavorite;

    final updatedRoot = state.rootItem.copyWith(
      userData: (state.rootItem.userData ?? const UserData()).copyWith(isFavorite: newFavorite),
    );
        
    final updatedFull = state.fullItem?.copyWith(
      userData: (state.fullItem!.userData ?? const UserData()).copyWith(isFavorite: newFavorite),
    );

    final updatedActive = state.activeItem?.copyWith(
      userData: (state.activeItem!.userData ?? const UserData()).copyWith(isFavorite: newFavorite),
    );

    if (!isClosed) {
      emit(state.copyWith(
        rootItem: updatedRoot,
        fullItem: updatedFull,
        activeItem: updatedActive,
      ));
    }

    try {
      await _mediaRepository.toggleFavorite(targetId, newFavorite);
    } catch (_) {}
  }

  @override
  Future<void> close() {
    for (final sub in _streamSubscriptions) {
      sub.cancel();
    }
    _activeItemSubscription?.cancel();
    return super.close();
  }
}
