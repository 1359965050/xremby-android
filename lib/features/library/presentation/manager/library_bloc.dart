import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/library_repository.dart';
import 'package:xremby/features/library/presentation/manager/library_event.dart';
import 'package:xremby/features/library/presentation/manager/library_state.dart';
import 'package:xremby/shared/utils/logger.dart';

class LibraryBloc extends Bloc<LibraryEvent, LibraryState> {
  LibraryBloc({
    required LibraryRepository libraryRepository,
    required LogService logger,
  })  : _libraryRepository = libraryRepository,
        _logger = logger,
        super(const LibraryState()) {
    on<LibraryFetchStarted>(_onFetchStarted);
    on<LibraryTabChanged>(_onTabChanged, transformer: restartable());
    on<LibraryFilterChanged>(_onFilterChanged, transformer: restartable());
    on<LibraryRefreshRequested>(_onRefreshRequested);
    on<LibraryLoadMoreRequested>(_onLoadMoreRequested);
  }

  final LibraryRepository _libraryRepository;
  final LogService _logger;

  Future<void> _onFetchStarted(
    LibraryFetchStarted event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(
      status: LibraryStatus.loading,
      parentId: event.parentId,
      collectionType: event.collectionType,
      personId: event.personId,
      items: const [],
      startIndex: 0,
      hasMore: true,
    ));
    await _fetchItems(emit);
  }

  Future<void> _onTabChanged(
    LibraryTabChanged event,
    Emitter<LibraryState> emit,
  ) async {
    if (state.currentTab == event.tabIndex) return;
    emit(state.copyWith(
      status: LibraryStatus.loading, 
      currentTab: event.tabIndex,
      items: const [],
      startIndex: 0,
      hasMore: true,
    ));
    await _fetchItems(emit);
  }

  Future<void> _onFilterChanged(
    LibraryFilterChanged event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(
      status: LibraryStatus.loading, 
      filter: event.filter,
      items: const [],
      startIndex: 0,
      hasMore: true,
    ));
    await _fetchItems(emit, forceRefresh: true);
  }

  Future<void> _onRefreshRequested(
    LibraryRefreshRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(
      status: LibraryStatus.loading,
      items: const [],
      startIndex: 0,
      hasMore: true,
    ));
    await _fetchItems(emit, forceRefresh: true);
  }

  Future<void> _fetchItems(Emitter<LibraryState> emit, {bool forceRefresh = false}) async {
    bool recursive = false;
    String? includeTypes;

    if (state.personId != null) {
      recursive = true;
      includeTypes = 'Movie,Series';
    } else if (state.currentTab == 0) {
      if (state.collectionType == 'movies') {
        recursive = true;
        includeTypes = 'Movie';
      } else if (state.collectionType == 'tvshows') {
        recursive = true;
        includeTypes = 'Series';
      } else if (state.collectionType == 'music') {
        recursive = true;
        includeTypes = 'MusicAlbum';
      } else {
        recursive = false;
        includeTypes = null;
      }
    } else if (state.currentTab == 2) {
      recursive = false;
      includeTypes = null;
    }

    final fieldList = [
      'PrimaryImageAspectRatio',
      'ImageTags',
      'SeriesName',
      'UserData',
      'IndexNumber',
      'ParentIndexNumber',
      'ProductionYear',
      'CommunityRating',
      'SeriesPrimaryImageTag',
      'ParentId',
      'SeriesId',
      'ChildCount',
      'Overview',
      'RunTimeTicks',
      'RecursiveItemCount',
    ];

    // [分页核心] 初始拉取，限制为 pageSize (28)
    await emit.forEach<List<EmbyItem>>(
      _libraryRepository.getItemsStream(
        parentId: state.parentId,
        personId: state.personId,
        recursive: recursive,
        includeItemTypes: includeTypes,
        sortBy: state.filter.sortBy.apiValue,
        sortOrder: state.filter.sortOrder.apiValue,
        limit: LibraryState.pageSize, // 分页限制
        startIndex: 0,
        fields: fieldList.join(','),
        years: state.filter.years.isNotEmpty ? state.filter.years.join(',') : null,
        genres: state.filter.genres.isNotEmpty ? state.filter.genres.join('|') : null,
        minCommunityRating: state.filter.minRating,
      ),
      onData: (items) => state.copyWith(
        status: LibraryStatus.success,
        items: items,
        startIndex: items.length,
        hasMore: items.length >= LibraryState.pageSize,
      ),
      onError: (e, stack) {
        _logger.e('Failed to fetch library items', error: e, stackTrace: stack);
        return state.copyWith(status: LibraryStatus.failure, error: e.toString());
      },
    );
  }

  Future<void> _onLoadMoreRequested(
    LibraryLoadMoreRequested event,
    Emitter<LibraryState> emit,
  ) async {
    if (state.status == LibraryStatus.loadingMore || !state.hasMore) return;

    emit(state.copyWith(status: LibraryStatus.loadingMore));

    // 获取递归逻辑
    bool recursive = false;
    String? includeTypes;
    if (state.personId != null) {
      recursive = true;
      includeTypes = 'Movie,Series';
    } else if (state.currentTab == 0) {
      if (state.collectionType == 'movies') {
        recursive = true;
        includeTypes = 'Movie';
      } else if (state.collectionType == 'tvshows') {
        recursive = true;
        includeTypes = 'Series';
      } else if (state.collectionType == 'music') {
        recursive = true;
        includeTypes = 'MusicAlbum';
      }
    }

    final fieldList = [
      'PrimaryImageAspectRatio',
      'ImageTags',
      'SeriesName',
      'UserData',
      'IndexNumber',
      'ParentIndexNumber',
      'ProductionYear',
      'CommunityRating',
      'SeriesPrimaryImageTag',
      'ParentId',
      'SeriesId',
      'ChildCount',
      'Overview',
      'RunTimeTicks',
      'RecursiveItemCount',
    ];

    try {
      // 这里的 fetchStreamList 内部会返回最新的数据
      final items = await _libraryRepository.getItemsStream(
        parentId: state.parentId,
        personId: state.personId,
        recursive: recursive,
        includeItemTypes: includeTypes,
        sortBy: state.filter.sortBy.apiValue,
        sortOrder: state.filter.sortOrder.apiValue,
        limit: LibraryState.pageSize,
        startIndex: state.items.length, // 使用当前数量作为起点
        fields: fieldList.join(','),
        years: state.filter.years.isNotEmpty ? state.filter.years.join(',') : null,
        genres: state.filter.genres.isNotEmpty ? state.filter.genres.join('|') : null,
        minCommunityRating: state.filter.minRating,
      ).firstWhere((element) => true, orElse: () => []); // 只取第一波数据（SWR 模式下通常会有缓存+网络，但分页不需要长效更新）

      if (items.isEmpty) {
        emit(state.copyWith(status: LibraryStatus.success, hasMore: false));
        return;
      }

      final updatedItems = List<EmbyItem>.from(state.items)..addAll(items);
      emit(state.copyWith(
        status: LibraryStatus.success,
        items: updatedItems,
        startIndex: updatedItems.length,
        hasMore: items.length >= LibraryState.pageSize,
      ));
    } catch (e, stack) {
      _logger.e('Failed to load more library items', error: e, stackTrace: stack);
      emit(state.copyWith(status: LibraryStatus.success)); // 保持当前状态
    }
  }
}
