import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/base_repository.dart';
import 'package:xremby/data/repositories/library_repository.dart';
import 'package:xremby/data/repositories/media_repository.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/features/home/models/home_view_snapshot.dart';
import 'package:xremby/features/home/presentation/manager/home_event.dart';
import 'package:xremby/features/home/presentation/manager/home_state.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/shared/utils/logger.dart' as logger;

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required LibraryRepository libraryRepository,
    required MediaRepository mediaRepository,
  }) : _libraryRepository = libraryRepository,
       _mediaRepository = mediaRepository,
       super(const HomeState()) {
    on<HomeStarted>(_onStarted);
    on<HomeRefreshRequested>(_onRefreshRequested);
    on<HomeSnapshotUpdated>(_onSnapshotUpdated);
    on<HomeLoadingStatusChanged>(_onLoadingStatusChanged);
    on<HomeErrorOccurred>(_onErrorOccurred);
    on<HomeInitialDataLoaded>(_onInitialDataLoaded);

    _init();
  }

  final LibraryRepository _libraryRepository;
  final MediaRepository _mediaRepository;

  // --- 内部状态流 ---
  final _librariesSubject = BehaviorSubject<List<EmbyItem>?>.seeded(null);
  final _resumeSubject = BehaviorSubject<List<EmbyItem>?>.seeded(null);
  final _latestItemsSubject =
      BehaviorSubject<Map<String, List<EmbyItem>?>>.seeded({});
  final _carouselSubject = BehaviorSubject<List<EmbyItem>>.seeded([]);
  final _totalCountsSubject = BehaviorSubject<Map<String, int?>>.seeded({});
  final _isLoadingSubject = BehaviorSubject<bool>.seeded(false);

  StreamSubscription<HomeViewSnapshot>? _aggregationSubscription;
  final List<StreamSubscription<dynamic>> _dataSubscriptions = [];
  final Set<String> _subscribedLibraryIds = {};
  final Set<String> _networkLoadedLatestLibraryIds = {};
  StreamSubscription<dynamic>? _settingsSubscription;
  String? _lastKnownActiveServerId;

  // --- 并发控制 ---
  final Set<String> _loadingLibraryIds = {};
  int _currentLoadingCount = 0;
  final int _maxConcurrentRequests = 6;
  final List<EmbyItem> _pendingLibraries = [];

  // --- 缓存持久化 Key ---
  static const String _libCacheKey = 'home_cached_libraries';
  static const String _latestCacheKey = 'home_cached_latest_items';

  void _init() {
    _loadInitialCache();
    // 1. 初始化聚合流 (逻辑移植自 HomeCubit)

    _aggregationSubscription =
        Rx.combineLatest6<
              List<EmbyItem>?,
              List<EmbyItem>?,
              Map<String, List<EmbyItem>?>,
              List<EmbyItem>,
              Map<String, int?>,
              bool,
              HomeViewSnapshot
            >(
              _librariesSubject,
              _resumeSubject,
              _latestItemsSubject,
              _carouselSubject,
              _totalCountsSubject,
              _isLoadingSubject,
              (libraries, resume, latest, carousel, counts, loading) =>
                  HomeViewSnapshot(
                    libraries: libraries,
                    librariesMap: {
                      if (libraries != null)
                        for (final item in libraries) item.id: item,
                    },
                    resumeItems: resume,
                    latestItems: latest,
                    totalCounts: counts,
                    carouselItems: carousel,
                    isLoading: loading,
                    version: state.snapshot.version + 1,
                  ),
            )
            .debounceTime(const Duration(milliseconds: 32))
            .listen((snapshot) {
              add(HomeSnapshotUpdated(snapshot));
              _saveCache(snapshot);
            });

    // 监听设置变化
    _settingsSubscription = locator<SettingsCubit>().stream
        .map(
          (s) =>
              '${s.carouselItemCount}_${s.disabledCarouselLibraries.join(",")}',
        )
        .distinct()
        .listen((_) {
          if (_latestItemsSubject.value.isNotEmpty) {
            _refreshCarousel(_latestItemsSubject.value);
          }
        });

    // 监听网络数据加载成功广播，以允许相关媒体库数据进入轮播图
    final netSub = BaseRepository.networkLoadStream.listen((cacheKey) {
      const prefix = 'latest_items_standard_';
      if (!cacheKey.startsWith(prefix)) return;
      final remainder = cacheKey.substring(prefix.length);
      final lastUnderscore = remainder.lastIndexOf('_');
      if (lastUnderscore == -1) return;
      final libraryId = remainder.substring(0, lastUnderscore);
      _networkLoadedLatestLibraryIds.add(libraryId);
      if (_latestItemsSubject.value.containsKey(libraryId)) {
        _refreshCarousel(_latestItemsSubject.value);
      }
    });
    _dataSubscriptions.add(netSub);

    _lastKnownActiveServerId = locator.serverManager.activeServer?.id;
    locator.serverManager.addListener(_onServerChanged);
  }

  Future<void> _onStarted(HomeStarted event, Emitter<HomeState> emit) async {
    await _loadData();
  }

  Future<void> _onRefreshRequested(
    HomeRefreshRequested event,
    Emitter<HomeState> emit,
  ) async {
    await _loadData(forceRefresh: true, isSilent: event.isSilent);
  }

  void _onSnapshotUpdated(HomeSnapshotUpdated event, Emitter<HomeState> emit) {
    emit(state.copyWith(status: HomeStatus.success, snapshot: event.snapshot));
  }

  void _onLoadingStatusChanged(
    HomeLoadingStatusChanged event,
    Emitter<HomeState> emit,
  ) {
    emit(
      state.copyWith(
        status: event.isLoading ? HomeStatus.loading : HomeStatus.success,
      ),
    );
  }

  void _onErrorOccurred(HomeErrorOccurred event, Emitter<HomeState> emit) {
    emit(state.copyWith(status: HomeStatus.failure, error: event.error));
  }

  void _onInitialDataLoaded(
    HomeInitialDataLoaded event,
    Emitter<HomeState> emit,
  ) {
    // 仅在当前没数据时接受初始缓存
    if (_librariesSubject.value == null) {
      _librariesSubject.add(event.libraries);
    }
    if (_latestItemsSubject.value.isEmpty) {
      _latestItemsSubject.add(event.latestItems);
    }
    if (_resumeSubject.value == null) {
      _resumeSubject.add(event.resumeItems);
    }
  }

  void _onServerChanged() {
    final currentId = locator.serverManager.activeServer?.id;
    if (currentId == _lastKnownActiveServerId) return;

    _lastKnownActiveServerId = currentId;
    _networkLoadedLatestLibraryIds.clear();
    _librariesSubject.add(null);
    _resumeSubject.add(null);
    _latestItemsSubject.add({});
    _carouselSubject.add([]);
    _totalCountsSubject.add({});

    add(const HomeRefreshRequested());
  }

  Future<void> _loadData({
    bool forceRefresh = false,
    bool isSilent = false,
  }) async {
    // [SWR 优化] 遵循“有缓存必秒开”原则：
    // 1. 只有在完全没有缓存数据时才显示全屏加载状态。
    // 2. 如果是静默刷新 (isSilent)，即使是 forceRefresh 也不应触发 isLoading 状态。
    final hasCache =
        _librariesSubject.value != null || _resumeSubject.value != null;
    final shouldShowLoading = !hasCache || (forceRefresh && !isSilent);

    if (shouldShowLoading) {
      _isLoadingSubject.add(true);
    }

    // [性能优化] 如果是静默刷新且流已存在，不重建流，仅触发布局刷新
    // 这样可以保持 SWR 的“缓存优先”特性，避免 UI 因为流重启而闪烁或回到初始状态
    if (isSilent && _dataSubscriptions.isNotEmpty) {
      debugPrint('♻️ [HomeBloc] 执行静默刷新，触发表前缀重验证...');
      _libraryRepository.notifyListRefresh('/Users');
      _mediaRepository.notifyListRefresh('/Users');
      return;
    }

    for (final s in _dataSubscriptions) {
      unawaited(s.cancel());
    }
    _dataSubscriptions.clear();
    _subscribedLibraryIds.clear();

    // 1. 监听媒体库 (使用 LibraryRepository)
    final libSub = _libraryRepository
        .getUserViewsStream()
        .map(
          (items) => items.where((i) => i.collectionType != 'music').toList(),
        )
        .listen((filtered) {
          _librariesSubject.add(filtered);
          _isLoadingSubject.add(false); // 只要有数据产出（不论是缓存还是网络），就停止加载状态
          locator.homeLayoutService.init(filtered);

          for (final view in filtered) {
            _queueLatestLibraryRequest(view, forceRefresh: forceRefresh);
          }
        });
    _dataSubscriptions.add(libSub);

    // 2. 监听继续观看 (使用 MediaRepository)
    final resumeSub = _mediaRepository.getHomeResumeContentStream().listen((
      resumeItems,
    ) {
      _resumeSubject.add(resumeItems);
      _isLoadingSubject.add(false); // 同上，产出即停止加载

      // [性能升级] 预测性预加载：为继续观看列表的前 2 个项目预解析媒体源
      if (resumeItems.isNotEmpty) {
        final topItems = resumeItems.take(2);
        for (final item in topItems) {
          unawaited(locator.embyRepository.prefetchMediaSources(item.id));
        }
      }
    });
    _dataSubscriptions.add(resumeSub);

    // 3. 轮播图自动更新监听
    final carouselSub = _latestItemsSubject
        .debounceTime(const Duration(milliseconds: 200))
        .listen((latestMap) {
          if (latestMap.isNotEmpty) {
            _refreshCarousel(latestMap);
          }
        });
    _dataSubscriptions.add(carouselSub);
  }

  void _queueLatestLibraryRequest(
    EmbyItem library, {
    bool forceRefresh = false,
  }) {
    final libraryId = library.id;
    if (_loadingLibraryIds.contains(libraryId)) return;
    if (!forceRefresh && _subscribedLibraryIds.contains(libraryId)) return;
    if (_pendingLibraries.any((p) => p.id == libraryId)) return;

    _pendingLibraries.add(library);
    final components = locator.homeLayoutService.components;
    _pendingLibraries.sort((a, b) {
      final idxA = components.indexWhere((c) => c.libraryId == a.id);
      final idxB = components.indexWhere((c) => c.libraryId == b.id);
      return (idxA == -1 ? 999 : idxA).compareTo(idxB == -1 ? 999 : idxB);
    });

    _processNextQueue(forceRefresh: forceRefresh);
  }

  void _processNextQueue({bool forceRefresh = false}) {
    if (_pendingLibraries.isEmpty ||
        _currentLoadingCount >= _maxConcurrentRequests) {
      return;
    }
    final library = _pendingLibraries.removeAt(0);
    _loadLatestForLibrary(library, forceRefresh: forceRefresh);
  }

  Future<void> _loadLatestForLibrary(
    EmbyItem library, {
    bool forceRefresh = false,
  }) async {
    final libraryId = library.id;
    _loadingLibraryIds.add(libraryId);
    _currentLoadingCount++;

    try {
      String? collectionType = library.collectionType;
      // [移植逻辑] 类型猜测
      if (collectionType == null || collectionType.isEmpty) {
        final lowerName = library.name.toLowerCase();
        if (lowerName.contains('电影') || lowerName.contains('movie')) {
          collectionType = 'movies';
        } else if (lowerName.contains('剧') || lowerName.contains('tv')) {
          collectionType = 'tvshows';
        }
      }

      // 获取统计 (使用 LibraryRepository)
      unawaited(
        _libraryRepository
            .getLibraryTotalRecordCount(libraryId)
            .then((totalCount) {
              final currentSnapshot = _totalCountsSubject.value;
              if (currentSnapshot[libraryId] != totalCount) {
                final newCounts = Map<String, int?>.from(currentSnapshot);
                newCounts[libraryId] = totalCount;
                _totalCountsSubject.add(newCounts);
              }
            })
            .catchError((_) {}),
      );

      // 获取最新内容 (使用 LibraryRepository)
      final sub = _libraryRepository
          .getLatestItemsFromParentStream(
            parentId: libraryId,
            collectionType: collectionType,
          )
          .listen((items) {
            final itemsToDisplay = items.take(10).toList();
            final latestSnapshot = _latestItemsSubject.value;
            final newLatest = Map<String, List<EmbyItem>?>.from(latestSnapshot);
            newLatest[libraryId] = itemsToDisplay;
            _latestItemsSubject.add(newLatest);
          });
      _dataSubscriptions.add(sub);
      _subscribedLibraryIds.add(libraryId);
    } catch (e) {
      locator<logger.LogService>().e('❌ [HomeBloc] $libraryId 加载失败: $e');
    } finally {
      _currentLoadingCount--;
      _loadingLibraryIds.remove(libraryId);
      _processNextQueue(forceRefresh: forceRefresh);
    }
  }

  void _refreshCarousel(Map<String, List<EmbyItem>?> latestMap) {
    final allCandidates = <EmbyItem>[];
    final disabledLibs =
        locator<SettingsCubit>().state.disabledCarouselLibraries;

    for (final entry in latestMap.entries) {
      if (disabledLibs.contains(entry.key)) continue;
      // 仅使用已加载过网络数据的媒体库的候选项目
      if (!_networkLoadedLatestLibraryIds.contains(entry.key)) continue;
      if (entry.value != null) allCandidates.addAll(entry.value!);
    }

    if (allCandidates.isEmpty) {
      if (_carouselSubject.value.isNotEmpty) _carouselSubject.add([]);
      return;
    }

    final targetCount = locator<SettingsCubit>().state.carouselItemCount;
    final priorityA = allCandidates
        .where((i) => i.backdropImageTag != null && i.communityRating != null)
        .toList();
    final priorityB = allCandidates
        .where((i) => i.backdropImageTag != null)
        .toList();
    final priorityC = allCandidates
        .where((i) => i.primaryImageTag != null)
        .toList();

    final List<EmbyItem> pool;
    if (priorityA.length >= targetCount) {
      pool = priorityA;
    } else if (priorityB.length >= targetCount) {
      pool = priorityB;
    } else {
      pool = priorityC;
    }

    if (pool.isEmpty) return;

    final currentFullList = _carouselSubject.value;
    final currentIds = currentFullList.map((e) => e.id).toSet();
    final poolIds = pool.map((e) => e.id).toSet();

    List<EmbyItem> selected;
    if (currentIds.isNotEmpty &&
        currentIds.length == targetCount &&
        currentIds.every(poolIds.contains)) {
      selected = currentFullList
          .map((old) => pool.firstWhere((p) => p.id == old.id))
          .toList();
    } else {
      selected = (List<EmbyItem>.from(
        pool,
      )..shuffle()).take(targetCount).toList();
    }

    final currentHash = currentFullList
        .map((e) => '${e.id}_${e.userData?.isFavorite}')
        .join(',');
    final newHash = selected
        .map((e) => '${e.id}_${e.userData?.isFavorite}')
        .join(',');

    if (currentHash != newHash) {
      _carouselSubject.add(selected);
    }
  }

  // --- 缓存持久化实现 ---

  Future<void> _loadInitialCache() async {
    try {
      final prefs = locator<SharedPreferences>();
      final userId = locator<AuthService>().userId;

      // 1. 加载媒体库缓存
      final libJson = prefs.getString(_libCacheKey);
      List<EmbyItem>? cachedLibs;
      if (libJson != null) {
        final decoded = jsonDecode(libJson) as List;
        cachedLibs = decoded
            .map((e) => EmbyItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      // 2. 加载最新内容缓存
      final latestJson = prefs.getString(_latestCacheKey);
      final cachedLatest = <String, List<EmbyItem>>{};
      if (latestJson != null) {
        final decoded = jsonDecode(latestJson) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          final list = (value as List)
              .map((e) => EmbyItem.fromJson(e as Map<String, dynamic>))
              .toList();
          cachedLatest[key] = list;
        });
      }

      // 3. 加载继续观看缓存 (复用 ApiCache 逻辑)
      final resumeCache = await locator.database.getCache(
        'home_resume_content_$userId',
      );
      List<EmbyItem>? cachedResume;
      if (resumeCache != null) {
        final decoded = jsonDecode(resumeCache.dataJson);
        cachedResume = (decoded as List)
            .map((e) => EmbyItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      if (cachedLibs != null ||
          cachedLatest.isNotEmpty ||
          cachedResume != null) {
        add(
          HomeInitialDataLoaded(
            libraries: cachedLibs,
            latestItems: cachedLatest,
            resumeItems: cachedResume,
          ),
        );
      }
    } catch (e) {
      locator.logger.w('⚠️ [HomeBloc] 加载初始缓存失败: $e');
    }
  }

  Timer? _saveTimer;
  void _saveCache(HomeViewSnapshot snapshot) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 5), () async {
      try {
        final prefs = locator<SharedPreferences>();

        if (snapshot.libraries != null) {
          await prefs.setString(_libCacheKey, jsonEncode(snapshot.libraries));
        }

        if (snapshot.latestItems.isNotEmpty) {
          // 仅保存非空的列表
          final toSave = <String, List<EmbyItem>>{};
          snapshot.latestItems.forEach((key, value) {
            if (value != null && value.isNotEmpty) {
              toSave[key] = value;
            }
          });
          await prefs.setString(_latestCacheKey, jsonEncode(toSave));
        }
      } catch (e) {
        locator.logger.w('⚠️ [HomeBloc] 保存缓存失败: $e');
      }
    });
  }

  @override
  Future<void> close() {
    locator.serverManager.removeListener(_onServerChanged);
    _aggregationSubscription?.cancel();
    _settingsSubscription?.cancel();
    for (final s in _dataSubscriptions) {
      unawaited(s.cancel());
    }
    _librariesSubject.close();
    _resumeSubject.close();
    _latestItemsSubject.close();
    _carouselSubject.close();
    _totalCountsSubject.close();
    _isLoadingSubject.close();
    return super.close();
  }
}
