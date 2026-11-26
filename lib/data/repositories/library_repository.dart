import 'dart:async';

import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/base_repository.dart';

/// 媒体库存储类
/// 
/// 负责处理媒体库列表、文件夹结构及最新项目拉取
class LibraryRepository extends BaseRepository {
  LibraryRepository(super.api, super.auth);

  Stream<List<EmbyItem>> getUserViewsStream() {
    final userId = auth.userId;
    if (userId == null || userId.isEmpty) return Stream.value([]);

    return createListStream(
      path: '/Users/$userId/Views',
      cacheKey: 'userViews_$userId',
      isBackground: true,
      params: {
        'Fields': 'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,CollectionType,ChildCount',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }

  Stream<List<EmbyItem>> getLatestItemsFromParentStream({
    required String parentId,
    String? collectionType,
    int limit = 10,
  }) {
    final bool isMovie = (collectionType == 'movies');
    return createListStream(
      path: '/Users/${auth.userId}/Items/Latest',
      cacheKey: 'latest_items_standard_${parentId}_${auth.userId}',
      isBackground: true,
      params: {
        'ParentId': parentId,
        'Limit': limit,
        'GroupItems': !isMovie, 
        if (isMovie) 'IncludeItemTypes': 'Movie',
        'Fields': 'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,SeriesName,SeriesId,ParentId,SeriesPrimaryImageTag,RecursiveItemCount,ChildCount',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }

  Stream<List<EmbyItem>> getItemsStream({
    String? parentId,
    bool recursive = false,
    String? includeItemTypes,
    String sortBy = 'SortName',
    String sortOrder = 'Ascending',
    int? limit,
    int? startIndex,
    String? fields,
    String enableImageTypes = 'Primary,Backdrop,Thumb',
    String? personId,
    String? years,
    String? genres,
    double? minCommunityRating,
  }) {
    const String defaultFields = 'PrimaryImageAspectRatio,ParentId,ParentIndexNumber,IndexNumber,ImageTags,BackdropImageTags,SeriesId,SeriesName,UserData,RunTimeTicks,CollectionType,SeriesPrimaryImageTag,CommunityRating,ProductionYear,RecursiveItemCount';

    return createListStream(
      path: '/Users/${auth.userId}/Items',
      cacheKey: 'items_${parentId ?? 'root'}_${includeItemTypes ?? 'all'}_$sortBy',
      params: {
        'ParentId': ?parentId,
        'PersonIds': ?personId,
        'Years': ?years,
        'Genres': ?genres,
        'MinCommunityRating': ?minCommunityRating,
        'Recursive': recursive,
        'SortBy': sortBy,
        'SortOrder': sortOrder,
        'Limit': ?limit,
        'StartIndex': ?startIndex,
        'Fields': fields ?? defaultFields,
        'EnableImageTypes': enableImageTypes,
        'IncludeItemTypes': ?includeItemTypes,
      },
    );
  }

  Future<int> getLibraryTotalRecordCount(String parentId) async {
    try {
      final response = await api.get(
        '/Users/${auth.userId}/Items',
        queryParameters: {
          'ParentId': parentId,
          'Limit': 0,
          'Recursive': true, 
          'IncludeItemTypes': 'Movie,Series',
        },
        cacheDuration: const Duration(minutes: 30),
      );
      
      dynamic data = response.data;
      if (data is String) data = safeParseJson(data, 'TotalCount');
      if (data is Map<String, dynamic> && data['TotalRecordCount'] != null) {
        return (data['TotalRecordCount'] as num).toInt();
      }
    } catch (_) {}
    return 0;
  }
}
