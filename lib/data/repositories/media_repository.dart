import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:rxdart/rxdart.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/mappers/emby_item_transformer.dart';
import 'package:xremby/data/mappers/local_item_mapper.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/base_repository.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 媒体项目存储类
///
/// 负责处理电影、剧集详情、播放历史、收藏及搜索
class MediaRepository extends BaseRepository {
  MediaRepository(super.api, super.auth);

  /// 详情页通用的字段集
  static const String _itemDetailFields = 
      'Path,MediaSources,UserData,SeriesId,ParentId,IndexNumber,ParentIndexNumber,'
      'ImageTags,SeriesPrimaryImageTag,RunTimeTicks,SeasonName,Overview,BackdropImageTags,'
      'CollectionType,Chapters,CommunityRating,ProductionYear,People,MediaStreams,GenreItems';

  Stream<EmbyItem> getItemStream(String id) async* {
    final localRow = await GetIt.I<AppDatabase>().getLocalItem(id);
    if (localRow != null) {
      yield LocalItemMapper.toDomain(localRow);
    }

    try {
      // 强制刷新以触发 ETag 验证，确保获取最新媒体信息
      final item = await getItem(id, forceRefresh: true);
      unawaited(syncItemsToLocal([item]));
      yield item;
    } catch (e) {
      locator<LogService>().w('⚠️ [MediaRepo] getItemStream Error: $id, $e');
    }
  }

  Future<EmbyItem> getItem(String itemId, {bool forceRefresh = false}) async =>
      fetchSingle(
        path: '/Users/${auth.userId}/Items/$itemId',
        cacheKey: 'item_detail_v2_$itemId',
        forceRefresh: forceRefresh,
        params: {
          'Fields': _itemDetailFields,
        },
      );

  Stream<List<EmbyItem>> getHomeResumeContentStream() =>
      Rx.combineLatest2<List<EmbyItem>, List<EmbyItem>, List<EmbyItem>>(
        getResumeItemsStream()
            .onErrorResumeNext(Stream.value(<EmbyItem>[])),
        getNextUpStream()
            .onErrorResumeNext(Stream.value(<EmbyItem>[])),
        (resume, nextUp) => EmbyItemTransformer.mergeResumeAndNextUp(
          MergeParams(resume, nextUp),
        ),
      ).distinct();

  Stream<List<EmbyItem>> getResumeItemsStream() => createListStream(
    path: '/Users/${auth.userId}/Items/Resume',
    cacheKey: 'resumeItems_v4_${auth.userId}',
    params: {
      'Limit': 24,
      'Fields':
          'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated,Type',
      'EnableImageTypes': 'Primary,Backdrop,Thumb',
      'MediaTypes': 'Video',
    },
    processor: EmbyItemTransformer.processResumeItems,
  );

  Stream<List<EmbyItem>> getNextUpStream() {
    final userId = auth.userId;
    return createListStream(
      path: '/Shows/NextUp',
      cacheKey: 'all_next_up_v2_$userId',
      params: {
        'UserId': ?userId,
        'Limit': 24,
        'Fields':
            'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated',
        'EnableImageTypes': 'Primary,Backdrop',
      },
      processor: EmbyItemTransformer.processResumeItems,
    );
  }

  Future<void> togglePlayed(String itemId, bool played) async {
    final path = '/Users/${auth.userId}/PlayedItems/$itemId';
    if (played) {
      await api.post<dynamic>(path);
    } else {
      await api.delete<dynamic>(path);
    }
    // 同步本地数据库
    final row = await GetIt.I<AppDatabase>().getLocalItem(itemId);
    if (row != null) {
      final domain = LocalItemMapper.toDomain(row);
      final updated = domain.copyWith(
        userData: (domain.userData ?? const UserData()).copyWith(played: played),
      );
      await GetIt.I<AppDatabase>().saveLocalItem(
        LocalItemMapper.toCompanion(updated),
      );
    }
    final db = GetIt.I<AppDatabase>();
    unawaited(db.clearCacheForPath('/Users/${auth.userId}/Items'));
    unawaited(db.clearCacheForPath('/Shows/NextUp'));
    unawaited(db.deleteCache('resumeItems_v4_${auth.userId}'));
    unawaited(db.deleteCache('all_next_up_v2_${auth.userId}'));
    notifyListRefresh('/Users');
    notifyListRefresh('/Shows');
  }

  Future<void> toggleFavorite(String itemId, bool isFavorite) async {
    final path = '/Users/${auth.userId}/FavoriteItems/$itemId';
    if (isFavorite) {
      await api.post<dynamic>(path);
    } else {
      await api.delete<dynamic>(path);
    }
    // 同步本地数据库
    final row = await GetIt.I<AppDatabase>().getLocalItem(itemId);
    if (row != null) {
      final domain = LocalItemMapper.toDomain(row);
      final updated = domain.copyWith(
        userData: (domain.userData ?? const UserData()).copyWith(
          isFavorite: isFavorite,
        ),
      );
      await GetIt.I<AppDatabase>().saveLocalItem(
        LocalItemMapper.toCompanion(updated),
      );
    }
    GetIt.I<AppDatabase>().clearCacheForPath('/Users/${auth.userId}/Items');
    notifyListRefresh('/Users/${auth.userId}/Items');
  }

  Future<EmbyItem?> getNextUpEpisode(String seriesId) async {
    final userId = auth.userId;
    try {
      // 1. 优先获取该剧集下未看的下一集 (NextUp 语义)
      final List<EmbyItem> items = await fetchList(
        path: '/Users/$userId/Items',
        cacheKey: 'series_next_up_$seriesId',
        forceRefresh: true, // 播放前必须获取最新状态
        params: {
          'ParentId': seriesId,
          'IncludeItemTypes': 'Episode',
          'Recursive': true,
          'IsPlayed': false,
          'SortBy': 'ParentIndexNumber,IndexNumber',
          'SortOrder': 'Ascending',
          'Limit': 1,
          'Fields':
              'Path,MediaSources,UserData,RunTimeTicks,ParentIndexNumber,IndexNumber,SeriesId,SeriesName,ImageTags,SeriesPrimaryImageTag,BackdropImageTags',
        },
      );
      if (items.isNotEmpty) return items.first;

      // 2. 如果全看过，则降级为获取该剧集的所有分集中的第一集
      final List<EmbyItem> allEpisodes = await fetchList(
        path: '/Users/$userId/Items',
        cacheKey: 'series_first_ep_$seriesId',
        forceRefresh: false, // 降级方案可以使用缓存
        params: {
          'ParentId': seriesId,
          'IncludeItemTypes': 'Episode',
          'Recursive': true,
          'SortBy': 'ParentIndexNumber,IndexNumber',
          'SortOrder': 'Ascending',
          'Limit': 1,
          'Fields':
              'Path,MediaSources,UserData,RunTimeTicks,ParentIndexNumber,IndexNumber,SeriesId,SeriesName,ImageTags,SeriesPrimaryImageTag,BackdropImageTags',
        },
      );
      return allEpisodes.firstOrNull;
    } catch (e) {
      locator<LogService>().e(
        '❌ [MediaRepo] getNextUpEpisode Error: $seriesId, $e',
      );
      return null;
    }
  }

  Future<List<EmbyItem>> searchItems(String query) async {
    if (query.trim().isEmpty) return [];
    return fetchList(
      path: '/Users/${auth.userId}/Items',
      cacheKey: 'search_$query',
      forceRefresh: true,
      params: {
        'SearchTerm': query,
        'Recursive': true,
        'Fields':
            'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear',
      },
    );
  }

  Stream<List<EmbyItem>> getSimilarItemsStream(
    String itemId, {
    int limit = 12,
  }) {
    final userId = auth.userId;
    if (userId == null || userId.isEmpty) return Stream.value([]);

    return createListStream(
      path: '/Items/$itemId/Similar',
      cacheKey: 'similar_${itemId}_$userId',
      params: {
        'Limit': limit,
        'UserId': userId,
        'Fields':
            'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,SeriesId,SeriesName',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
      // 相似推荐可以缓存久一点
      cacheDuration: const Duration(days: 1),
    );
  }

  Future<List<EmbyItem>> getSimilarItems(
    String itemId, {
    int limit = 12,
    bool forceRefresh = false,
  }) async =>
      getSimilarItemsStream(itemId, limit: limit).first;
}
