import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:rxdart/rxdart.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/error/exceptions.dart'
    show NetworkException, AuthException;
import 'package:xremby/data/mappers/emby_item_transformer.dart';
import 'package:xremby/data/mappers/local_item_mapper.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/data/repositories/media_repository.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/data/sources/remote/emby_api_client.dart'
    show EmbyApiClient;
import 'package:xremby/shared/utils/logger.dart';


class EmbyRepository {
  EmbyRepository(this._api, this._auth);

  final EmbyApiClient _api;
  final AuthService _auth;

  // --- 核心网络请求封装 ---

  // --- 全局刷新触发器 (用于跨组件刷新数据流) ---
  final _refreshTrigger = PublishSubject<String>();
  Stream<String> get refreshStream => _refreshTrigger.stream;

  // --- 全局网络加载成功发布者 ---
  static final _networkLoadTrigger = PublishSubject<String>();
  static Stream<String> get networkLoadStream => _networkLoadTrigger.stream;

  void _notifyListRefresh(String pathPrefix) {
    _refreshTrigger.add(pathPrefix);
  }


  void clearCache() {
    // [重构] 清除 API 客户端的底层缓存
    _api.clearApiCaches();
    // [重构] 清除结构化数据表
    GetIt.I<AppDatabase>().clearLocalItems();
  }

  /// [核心新增] 将拉取到的结构化数据同步到本地数据库
  /// 采用增量合并策略，保证本地数据的实时性和一致性
  Future<void> _syncItemsToLocal(List<EmbyItem> items) async {
    if (items.isEmpty) return;
    try {
      final companions = LocalItemMapper.toCompanionList(items);
      // 使用批量插入/更新，提高效率
      await GetIt.I<AppDatabase>().saveLocalItems(companions);
    } catch (e) {
      locator<LogService>().w('⚠️ [EmbyRepo] 同步数据到本地失败: $e');
    }
  }

  /// [核心新增] 获取单个项目 (流模式)
  Stream<EmbyItem> getItemStream(String id) async* {
    // 1. 尝试从本地结构化表获取
    final localRow = await GetIt.I<AppDatabase>().getLocalItem(id);
    if (localRow != null) {
      yield LocalItemMapper.toDomain(localRow);
    }

    // 2. 发起网络请求
    try {
      final item = await getItem(id);
      // 3. 同步到本地
      unawaited(_syncItemsToLocal([item]));
      yield item;
    } catch (e) {
      locator<LogService>().w('⚠️ [EmbyRepo] getItemStream 网络请求失败: $id, $e');
    }
  }


  /// [新增] 获取指定服务器的媒体统计数据 (电影、剧集总数)
  /// 用于服务器管理页面的信息回填。采用独立认证，不影响全局 Session。
  Future<Map<String, int>> getRemoteServerCounts(ServerProfile server) async {
    final response = await _api.get(
      '/Items/Counts',
      customBaseUrl: server.baseUrl,
      customHeaders: {
        'X-MediaBrowser-Token': server.accessToken,
        'X-Emby-Token': server.accessToken,
      },
      // 统计数据不建议使用长时间缓存，设为 1 分钟即可
      cacheDuration: const Duration(minutes: 1),
    );

    dynamic data = response.data;
    if (data is String) {
      data = _safeParseJson(data, 'ItemsCounts');
    }

    if (data is Map<String, dynamic>) {
      return {
        'movieCount': (data['MovieCount'] as num?)?.toInt() ?? 0,
        'seriesCount': (data['SeriesCount'] as num?)?.toInt() ?? 0,
      };
    }
    return {'movieCount': 0, 'seriesCount': 0};
  }

  /// [性能加固] 预热网络连接 (DNS Prefetch)
  /// 通过并行触发 DNS 解析，显著减少后续 API 请求和播放起播的延迟。
  Future<void> warmUpConnection() async {
    final Set<String> targets = {
      'api.github.com',
      'image.tmdb.org',
      'tmdb.org',
      'api.tmdb.org',
      'www.themoviedb.org',
    };
    
    // 1. 获取当前所有已保存的服务器配置的 Host
    final servers = locator<ServerManager>().servers;
    for (final server in servers) {
      try {
        final host = Uri.parse(server.baseUrl).host;
        if (host.isNotEmpty) targets.add(host);
      } catch (_) {}
    }

    final log = locator<LogService>();
    log.d('🚄 [DNS Prefetch] 准备预热 ${targets.length} 个域名...');

    // 2. 使用并行流处理，限制最大并发以防瞬间冲击系统资源
    final List<Future<void>> prefetchTasks = targets.map((host) async {
      try {
        // 跳过 IP 地址，防止触发底层解析冲突
        if (RegExp(r'^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$').hasMatch(host) || host.contains(':')) {
          return;
        }

        final startTime = DateTime.now();
        // 增加 3 秒超时，防止慢速 DNS 阻塞
        final addresses = await InternetAddress.lookup(host)
            .timeout(const Duration(seconds: 3));
            
        if (addresses.isNotEmpty) {
          final duration = DateTime.now().difference(startTime).inMilliseconds;
          log.v('🚄 [DNS Prefetch] $host -> ${addresses.first.address} (${duration}ms)');
        }
      } catch (e) {
        log.v('⚠️ [DNS Prefetch] $host 失败: $e');
      }
    }).toList();

    // 并行执行，不阻塞后续逻辑
    unawaited(Future.wait(prefetchTasks));
  }

  /// [核心升级] 预测性媒体源预热
  /// 在用户进入详情页或在首页长时间停留时，提前拉取播放信息。
  Future<void> prefetchMediaSources(String itemId) async {
    final log = locator<LogService>();
    try {
      log.d('🚀 [Prefetch] 正在预热媒体源: $itemId');
      // 仅拉取 PlaybackInfo，该接口会被 DioClient 自动缓存
      // 即使是 useCache: false，底层 HTTP 拦截器通常也会处理短期重复请求
      await getPlaybackInfo(itemId);
      log.v('✅ [Prefetch] 媒体源预热成功: $itemId');
    } catch (e) {
      log.v('⚠️ [Prefetch] 媒体源预热失败: $e');
    }
  }

  Future<List<EmbyItem>> getUserViews({bool forceRefresh = false}) async {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) {
      final sessionRestored = await _auth.init();
      if (!sessionRestored || _auth.userId == null) {
        locator<LogService>().e('❌ getUserViews - 用户信息失效且重连失败');
        throw AuthException('用户会话已过期，请重新登录');
      }
    }

    final activeUserId = _auth.userId!;
    return _fetchList(
      path: '/Users/$activeUserId/Views',
      cacheKey: 'userViews_$activeUserId',
      forceRefresh: forceRefresh,
      params: {
        'Fields': 'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,CollectionType,ChildCount',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }

  // [修复] 完善继续观看数据的请求参数，并增加聚合逻辑
  Future<List<EmbyItem>> getResumeItems({bool forceRefresh = false}) async {
    final rawItems = await _fetchList(
      path: '/Users/${_auth.userId}/Items/Resume',
      cacheKey: 'resumeItems_v3_${_auth.userId}',
      forceRefresh: forceRefresh,
      params: {
        'Limit': 24,
        'Recursive': true,
        'EnableImageTypes': 'Primary,Backdrop,Thumb', 
        'Fields':
            'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,ProviderIds',
      },
      cacheDuration: const Duration(days: 7),
    );

    locator<LogService>().v('📊 [ResumeItems] RAW: ${rawItems.length}');

    // 2. 客户端处理：去重并应用剧集封面 (移至有条件的 Isolate 处理)
    final groupedItems = await _runWithConditionalCompute(
      EmbyItemTransformer.processResumeItems,
      rawItems,
    );

    locator<LogService>().v('📊 [ResumeItems] 处理后数据数量: ${groupedItems.length}');

    return groupedItems;
  }

  /// [核心新增] 获取播放记录 (流模式)
  Stream<List<EmbyItem>> getPlaybackRecordsStream({
    int limit = 120,
    bool grouped = true,
  }) {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) return Stream.value([]);

    final stream = _createListStream(
      path: '/Users/$userId/Items',
      cacheKey: 'playback_record_v5_$userId',
      isBackground: true,
      params: {
        'SortBy': 'DatePlayed',
        'SortOrder': 'Descending',
        'Limit': limit,
        'Recursive': true,
        'IncludeItemTypes': 'Movie,Episode,Video',
        'MediaTypes': 'Video',
        'Fields': 'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
        'EnableUserData': true,
      },
    );

    // 在流的下游进行聚合处理，避开 compute 对闭包捕获变量的限制
    if (grouped) {
      return stream.asyncMap((items) => 
        _runWithConditionalCompute(
          EmbyItemTransformer.aggregateEpisodesToSeries, 
          AggregationParams(items, limit),
        ),
      );
    }
    return stream;
  }

  /// 获取播放记录
  Future<List<EmbyItem>> getPlaybackRecords({
    int limit = 120,
    bool forceRefresh = false,
    bool grouped = true,
  }) => getPlaybackRecordsStream(limit: limit, grouped: grouped).first;

  /// [新增] 获取所有标记为“喜爱”的项目 (流模式)
  Stream<List<EmbyItem>> getFavoriteItemsStream() {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) return Stream.value([]);

    return _createListStream(
      path: '/Users/$userId/Items',
      cacheKey: 'favorites_v1_$userId',
      isBackground: true,
      params: {
        'IsFavorite': 'true',
        'IncludeItemTypes': 'Movie,Series,Episode,Video,CollectionFolder',
        'Recursive': true,
        'Fields': 'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated,RecursiveItemCount,ChildCount,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
        'SortBy': 'DateModified,SortName',
        'SortOrder': 'Descending',
      },
    );
  }

  /// [新增] 获取所有标记为“喜爱”的项目
  Future<List<EmbyItem>> getFavoriteItems({bool forceRefresh = false}) => 
      getFavoriteItemsStream().first;

  /// [新增] 获取所有标记为“喜爱”的剧集 (流模式)
  Stream<List<EmbyItem>> getFollowSeriesStream() {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) return Stream.value([]);

    return _createListStream(
      path: '/Users/$userId/Items',
      cacheKey: 'follows_v1_$userId',
      isBackground: true,
      params: {
        'IncludeItemTypes': 'Series',
        'IsFavorite': 'true',
        'Recursive': true,
        'Fields': 'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated,RecursiveItemCount,ChildCount,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
        'SortBy': 'DateModified', 
        'SortOrder': 'Descending',
      },
    );
  }

  /// [新增] 获取所有标记为“喜爱”的剧集（追剧）
  Future<List<EmbyItem>> getFollowSeries({bool forceRefresh = false}) => 
      getFollowSeriesStream().first;


  Future<Map<String, dynamic>?> getNextUp(
    String seriesId, {
    bool forceRefresh = false,
  }) async {
    final response = await _api.get(
      '/Shows/NextUp',
      queryParameters: {
        'SeriesId': seriesId,
        'Limit': 1,
        'UserId': _auth.userId,
        // [新增] 增加 Fields 确保获取必要信息
        'Fields':
            'EpisodeRuntime,SeriesName,SeasonName,Overview,ImageTags,BackdropImageTags,SeriesPrimaryImageTag,PrimaryImageAspectRatio,DateCreated,CommunityRating,ProductionYear,ProviderIds',
      },
      useCache: !forceRefresh,
    );

    dynamic data = response.data;
    if (data is String) {
      data = _safeParseJson(data, 'NextUp');
    }

    final dynamic items = data?['Items'];
    if (items is List && items.isNotEmpty) {
      return items[0] as Map<String, dynamic>?;
    }
    return null;
  }

  // [新增] 获取所有 "Next Up" (下集待看) 项目
  Future<List<EmbyItem>> getAllNextUp({
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    final rawItems = await _fetchList(
      path: '/Shows/NextUp',
      cacheKey: 'all_next_up_${_auth.userId}',
      forceRefresh: forceRefresh,
      params: {
        // [性能优化] Next Up 通常只看前几个，12个足够
        'Limit': 12,
        'UserId': _auth.userId,
        'Fields':
            'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
        // NextUp 默认排序通常就是按最后播放时间
      },
      // [新增] 下集待看缓存 7 天
      cacheDuration: const Duration(days: 7),
    );

    // [核心修复] 同样应用剧集封面逻辑，确保"下集待看"也能显示剧集封面
    // [性能优化修复] 数据量极小 (Limit: 12) 直接同步执行，省去 compute 开启 Isolate 的巨大上百毫秒级性能开销
    final processedItems = EmbyItemTransformer.processResumeItems(rawItems);

    return processedItems;
  }

  // [新增] 聚合首页内容 (继续观看 + 待播剧集)
  // 将并行请求和合并逻辑封装在 Repository 层，简化 UI
  Future<List<EmbyItem>> getHomeResumeContent({
    bool forceRefresh = false,
  }) async {
    final results = await Future.wait([
      getResumeItems(forceRefresh: forceRefresh),
      getAllNextUp(forceRefresh: forceRefresh),
    ]);

    final resumeItems = results[0];
    final nextUpItems = results[1];

    // [性能优化修复] 摘除毫无必要的 isolate (compute)，因为合并区区最多三十多条数据只需要极短时间，
    // 而开启 Isolate 却会导致创建线程的严重耗时开销。
    return EmbyItemTransformer.mergeResumeAndNextUp(
      MergeParams(resumeItems, nextUpItems),
    );
  }


  Future<List<EmbyItem>> getItems({
    String? parentId,
    bool recursive = false,
    String? includeItemTypes,
    String sortBy = 'SortName',
    String sortOrder = 'Ascending',
    int? limit,
    int? startIndex,
    String? fields,
    String? personId,
    String enableImageTypes = 'Primary,Backdrop,Thumb', // [新增] 可选图片类型
    bool forceRefresh = false,
    String? years,
    String? genres,
    double? minCommunityRating,
  }) async {
    const String defaultLightFields =
        'PrimaryImageAspectRatio,ParentId,ParentIndexNumber,IndexNumber,ImageTags,BackdropImageTags,SeriesId,SeriesName,UserData,RunTimeTicks,CollectionType,SeriesPrimaryImageTag,CommunityRating,ProductionYear,RecursiveItemCount,ProviderIds';

    final params = <String, dynamic>{
      'ParentId': ?parentId,
      'Recursive': recursive,
      'SortBy': sortBy,
      'SortOrder': sortOrder,
      'Limit': ?limit,
      'StartIndex': ?startIndex,
      'PersonIds': ?personId,
      'Fields': fields ?? defaultLightFields,
      'EnableImageTypes': enableImageTypes, // [核心修复] 由调用方决定图片类型，默认为 Primary
      'Years': ?years,
      'Genres': ?genres,
      'MinCommunityRating': ?minCommunityRating,
    };
    if (includeItemTypes != null) params['IncludeItemTypes'] = includeItemTypes;

    final cacheKey =
        "items_${parentId ?? 'root'}_${personId ?? 'noperson'}_${sortBy}_${sortOrder}_${fields}_${includeItemTypes}_${enableImageTypes}_${years ?? ''}_${genres ?? ''}_${minCommunityRating ?? ''}";
    return _fetchList(
      path: '/Users/${_auth.userId}/Items',
      params: params,
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
    );
  }

  // [重构] 移除了内存缓存，依靠 ApiCacheInterceptor 处理计数请求
  Future<int> getLibraryTotalRecordCount(String parentId) async {
    try {
      final response = await _api.get(
        '/Users/${_auth.userId}/Items',
        queryParameters: {
          'ParentId': parentId,
          'Limit': 0, // 不获取实际数据，只拿总数
          'Recursive': true, 
          'IncludeItemTypes': 'Movie,Series', // 只计算电影和剧集(不含单集)
        },
        cacheDuration: const Duration(minutes: 30),
      );
      
      dynamic data = response.data;
      if (data is String) data = _safeParseJson(data, 'TotalCount');
      if (data is Map<String, dynamic> && data['TotalRecordCount'] != null) {
        return (data['TotalRecordCount'] as num).toInt();
      }
    } catch (_) {}
    return 0;
  }




  Future<EmbyItem> getItem(String itemId, {bool forceRefresh = false}) async {
    final response = await _api.get(
      '/Users/${_auth.userId}/Items/$itemId',
      queryParameters: {
        'Fields':
            'Path,MediaSources,UserData,SeriesId,ParentId,IndexNumber,ParentIndexNumber,ImageTags,SeriesPrimaryImageTag,RunTimeTicks,SeasonName,Overview,BackdropImageTags,CollectionType,Chapters,CommunityRating,ProductionYear,People,ProviderIds',
      },
      useCache: !forceRefresh,
    );

    dynamic itemData = response.data;
    if (itemData is String) {
      itemData = _safeParseJson(itemData, 'Item $itemId');
    }

    return compute(EmbyItemTransformer.parseSingleItem, itemData);
  }

  /// [新增] 获取相似作品推荐
  Future<List<EmbyItem>> getSimilarItems(
    String itemId, {
    int limit = 12,
    bool forceRefresh = false,
  }) async {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) return [];

    return _fetchList(
      path: '/Items/$itemId/Similar',
      cacheKey: 'similar_${itemId}_$userId',
      forceRefresh: forceRefresh,
      params: {
        'Limit': limit,
        'UserId': userId,
        'Fields': 'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,SeriesId,SeriesName,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
      cacheDuration: const Duration(days: 1),
    );
  }

  /// [重构] 移除手动缓存，依靠 ApiCacheInterceptor 的 ETag 机制
  Future<String?> getRootLibraryId(String itemId) async {
    try {
      String currentId = itemId;
      for (int i = 0; i < 6; i++) {
        final item = await getItem(currentId);
        if (item.type == 'CollectionFolder' || item.type == 'UserView' || item.collectionType != null) {
          return item.id;
        }
        if (item.parentId == null || item.parentId!.isEmpty) break;
        currentId = item.parentId!;
      }
    } catch (e) {
      locator<LogService>().w('⚠️ [EmbyRepo] 追溯根库 ID 失败 ($itemId): $e');
    }
    return null;
  }

  Future<List<EmbyItem>> searchItems(
    String query, {
    bool forceRefresh = false,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return [];

    final serverManager = locator<ServerManager>();
    final servers = serverManager.servers;

    if (servers.isEmpty) return [];

    // 并行对所有服务器发起搜索
    final searchTasks = servers.map((server) => _searchOnServer(server, trimmedQuery, forceRefresh)).toList();

    try {
      final resultsList = await Future.wait(searchTasks);
      final allItems = resultsList.expand((items) => items).toList();
      return _mergeAndDeduplicateResults(allItems);
    } catch (e) {
      locator<LogService>().e('❌ [Search] 全局并行搜索失败', error: e, tag: 'EmbyRepo');
      return _searchOnServer(serverManager.activeServer!, query, forceRefresh);
    }
  }

  Future<List<EmbyItem>> _searchOnServer(
    ServerProfile server,
    String query,
    bool forceRefresh,
  ) async {
    try {
      final auth = locator<AuthService>();
      final deviceName = auth.deviceName ?? 'xremby';
      final deviceId = auth.deviceId ?? 'shared-search-device';

      // 标准化单次请求：直接请求 /Items 接口，无需 Hints 中转
      final response = await _api.get(
        '/Users/${server.userId}/Items',
        customBaseUrl: server.baseUrl,
        customHeaders: {
          'X-MediaBrowser-Token': server.accessToken,
          'X-Emby-Token': server.accessToken,
          'X-Emby-Authorization':
              'MediaBrowser Client="xremby", Device="$deviceName", DeviceId="$deviceId", Version="1.0.0", Token="${server.accessToken}"',
        },
        queryParameters: {
          'SearchTerm': query, // 核心参数：直接发送原始查询字符串，对齐 Web 端（不带 *）
          'Recursive': true,
          'GroupProgramsBySeries': true, // 对齐 Web 端：以剧集为组显示
          'IncludeItemTypes': 'Movie,Series', // 只检索电影和剧集，排除单集、人物和文件夹等内容
          'Fields': 'PrimaryImageAspectRatio,ParentId,ImageTags,SeriesPrimaryImageTag,CommunityRating,ProductionYear,ProviderIds,BackdropImageTags,SeriesId,PremiereDate,OfficialRating',
          'EnableImageTypes': 'Primary,Backdrop,Thumb',
          'EnableUserData': false, // 对齐 Web 端：提高响应速度，搜索时不拉取用户状态
          'EnableTotalRecordCount': false, // 减少服务器计算开销
          'Limit': 30, // 对齐 Web 端默认单次检索上限
          'UserId': server.userId, // 冗余兼容
        },
        useCache: !forceRefresh,
      );

      dynamic data = response.data;
      if (data is String) data = _safeParseJson(data, 'SearchStandardized');

      // 提取 Items 列表并附带服务器 ID
      final items = await compute(EmbyItemTransformer.parseItemList, data);
      return items.map((i) => i.copyWith(serverId: server.id)).toList();
    } catch (e) {
      locator<LogService>().w('⚠️ [Search] 服务器 ${server.name} 标准化搜索异常: $e', tag: 'EmbyRepo');
      return [];
    }
  }

  List<EmbyItem> _mergeAndDeduplicateResults(List<EmbyItem> allItems) {
    if (allItems.isEmpty) return [];
    final Map<String, EmbyItem> uniqueItems = {};
    final activeServerId = locator<ServerManager>().activeServer?.id;

    for (final item in allItems) {
      String? dedupeKey;
      final pIds = item.providerIds;
      if (pIds != null) {
        if (pIds.containsKey('Tmdb')) {
          dedupeKey = 'tmdb_${pIds['Tmdb']}';
        } else if (pIds.containsKey('Imdb')) {
          dedupeKey = 'imdb_${pIds['Imdb']}';
        }
      }
      dedupeKey ??= '${item.type}_${item.name.trim().toLowerCase()}_${item.productionYear ?? "0"}';
      if (uniqueItems.containsKey(dedupeKey)) {
        if (item.serverId == activeServerId) uniqueItems[dedupeKey] = item;
      } else {
        uniqueItems[dedupeKey] = item;
      }
    }
    final sorted = uniqueItems.values.toList();
    sorted.sort((a, b) {
      if (a.serverId == activeServerId && b.serverId != activeServerId) {
        return -1;
      }
      if (a.serverId != activeServerId && b.serverId == activeServerId) {
        return 1;
      }
      return a.name.compareTo(b.name);
    });
    return sorted;
  }

  Future<List<EmbyItem>> getLatestItemsFromParent({
    required String parentId,
    String? collectionType,
    int limit = 10,
    bool forceRefresh = false,
  }) async {
    if (parentId.isEmpty) return [];

    // [精准优化方案]
    // 电影类：显式指定 Movie 类型，关闭 GroupItems (电影无需分组，开启可能导致查询挂起)
    // 电视类(及其他)：不指定类型，开启 GroupItems (剧集必须分组以展示 Series)
    final bool isMovie = (collectionType == 'movies');

    return _fetchList(
      path: '/Users/${_auth.userId}/Items/Latest',
      cacheKey: 'latest_items_standard_${parentId}_${_auth.userId}',
      forceRefresh: forceRefresh,
      params: {
        'ParentId': parentId,
        'Limit': limit,
        'GroupItems': !isMovie, 
        if (isMovie) 'IncludeItemTypes': 'Movie',
        'Fields':
            'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,SeriesName,SeriesId,ParentId,SeriesPrimaryImageTag,RecursiveItemCount,ChildCount,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }


  Future<Map<String, dynamic>> getPlaybackInfo(String itemId) async {
    final response = await _api.get(
      '/Items/$itemId/PlaybackInfo',
      queryParameters: {'UserId': _auth.userId},
      // 播放信息通常需要最新
      useCache: false,
    );

    // [修复] 与其他方法保持一致，先检查并解析字符串
    dynamic data = response.data;
    if (data is String) {
      data = _safeParseJson(data, 'PlaybackInfo');
    }

    if (data is Map<String, dynamic>) {
      return data;
    }
    return {};
  }

  // --- 播放上报 API (保持不变，已在之前修复) ---
  // ... (保留 reportPlaybackStart, reportPlaybackProgress, reportPlaybackStopped 等方法)

  Future<void> _reportWithRetry({
    required String actionName,
    required String pathSuffix,
    required Map<String, dynamic> Function(String sessionId) dataBuilder,
  }) async {
    final token = _auth.accessToken;
    if (token == null || token.isEmpty) {
      throw NetworkException('缺少访问令牌');
    }

    String? sessionId = await _auth.getValidSessionId();
    if (sessionId == null || sessionId.isEmpty) {
      throw NetworkException('无法获取会话ID');
    }

    // [关键修复] 播放上报端点不应该包含sessionId
    // /Sessions/Playing 而不是 /Sessions/{id}/Playing
    final path = '/Sessions/$pathSuffix';

    try {
      final requestData = dataBuilder(sessionId);
      locator<LogService>().d('📡 [EmbyRepo] $actionName: $path');
      locator<LogService>().d('📦 [EmbyRepo] 请求数据: $requestData');
      await _api.post<dynamic>(path, data: requestData);
    } catch (e) {
      final errorStr = e.toString();
      locator<LogService>().e('❌ [EmbyRepo] 上报错误: $errorStr');

      bool needSessionRefresh = false;

      if (errorStr.contains('404') && errorStr.contains('Session')) {
        needSessionRefresh = true;
      } else if (errorStr.contains('401')) {
        needSessionRefresh = true;
      }

      if (needSessionRefresh) {
        locator<LogService>().w('🔄 [EmbyRepo] Session失效，重试...');
        sessionId = await _auth.getValidSessionId(forceRefresh: true);
        if (sessionId != null) {
          final retryPath = '/Sessions/$pathSuffix';
          final retryData = dataBuilder(sessionId);
          await _api.post<dynamic>(retryPath, data: retryData);
          locator<LogService>().i('✅ 重试成功');
        }
        return;
      }

      // 忽略非致命错误
      if (errorStr.contains('500') || errorStr.contains('Timeout')) {
        locator<LogService>().w('⚠️ [EmbyRepo] 上报失败 (已忽略): $e');
        return;
      }

      rethrow;
    }
  }

  Future<void> reportPlaybackStart({
    required String itemId,
    required String mediaSourceId,
    required int positionTicks,
    required String playSessionId, // [新增]
    String playMethod = 'DirectPlay',
  }) async {
    await _reportWithRetry(
      actionName: '上报播放开始',
      pathSuffix: 'Playing',
      dataBuilder: (sessionId) => {
        'ItemId': itemId,
        'PositionTicks': positionTicks,
        'MediaSourceId': mediaSourceId,
        'IsPaused': false,
        'EventName': 'Play',
        'ClientName': 'Xremby',
        'ClientVersion': _auth.appVersion,
        'DeviceName': _auth.deviceName ?? 'Unknown Device',
        'DeviceId': _auth.deviceId ?? 'unknown_device',
        'CanSeek': true,
        'PlayMethod': playMethod,
        'RepeatMode': 'RepeatNone',
        'PlaySessionId': playSessionId, // [使用特定会话]
      },
    );
  }

  Future<void> reportPlaybackProgress({
    required String itemId,
    required String mediaSourceId,
    required int positionTicks,
    required String playSessionId, // [新增]
    bool isPaused = false,
    String eventName = 'TimeUpdate',
    String playMethod = 'DirectPlay',
  }) async {
    try {
      await _reportWithRetry(
        actionName: '上报播放进度',
        pathSuffix: 'Playing/Progress', // [修复] 使用标准的进度端点
        dataBuilder: (sessionId) => {
          'ItemId': itemId,
          'MediaSourceId': mediaSourceId,
          'PositionTicks': positionTicks,
          'IsPaused': isPaused,
          'EventName': eventName, // 通过EventName区分事件类型
          'ClientName': 'Xremby',
          'ClientVersion': _auth.appVersion,
          'DeviceName': _auth.deviceName ?? 'Unknown',
          'DeviceId': _auth.deviceId ?? 'unknown',
          'PlayMethod': playMethod,
          'RepeatMode': 'RepeatNone',
          'PlaySessionId': playSessionId, // [使用特定会话]
        },
      );
    } catch (_) {}
  }

  Future<void> reportPlaybackStopped({
    required String itemId,
    required String mediaSourceId,
    required int positionTicks,
    required String playSessionId,
  }) async {
    try {
      await _reportWithRetry(
        actionName: '上报播放停止',
        pathSuffix: 'Playing/Stopped',
        dataBuilder: (sessionId) => {
          'ItemId': itemId,
          'MediaSourceId': mediaSourceId,
          'PositionTicks': positionTicks,
          'IsPaused': false,
          'EventName': 'Stop',
          'ClientName': 'Xremby',
          'ClientVersion': _auth.appVersion,
          'DeviceName': _auth.deviceName ?? 'Unknown',
          'DeviceId': _auth.deviceId ?? 'unknown',
          'PlaySessionId': playSessionId,
        },
      );

      final userId = _auth.userId;
      if (userId != null && userId.isNotEmpty) {
        _clearHomeAndHistoryCache(userId);
      }
    } catch (e) {
      locator<LogService>().e('❌ [EmbyRepo] 上报播放停止失败: $e');
      rethrow;
    }
  }

  /// [内部辅助] 统一清理首页及历史记录相关缓存
  void _clearHomeAndHistoryCache(String userId) {
    locator<LogService>().i('🧹 [EmbyRepo] 清除继续观看和历史记录相关缓存 for $userId');

    // 1. 数据库级路径与具体键清理
    final db = GetIt.I<AppDatabase>();
    unawaited(db.clearCacheForPath('/Users/$userId/Items'));
    unawaited(db.clearCacheForPath('/Shows/NextUp'));
    unawaited(db.deleteCache('resumeItems_v3_$userId'));
    unawaited(db.deleteCache('resumeItems_v4_$userId'));
    unawaited(db.deleteCache('playback_record_v5_$userId'));
    unawaited(db.deleteCache('all_next_up_v2_$userId'));
    unawaited(db.deleteCache('all_next_up_$userId'));

    // 2. 通知所有监听流进行刷新
    _notifyListRefresh('/Users');
    _notifyListRefresh('/Shows');

    if (locator.isRegistered<MediaRepository>()) {
      locator<MediaRepository>().notifyListRefresh('/Users');
      locator<MediaRepository>().notifyListRefresh('/Shows');
    }
  }

  /// [新增] 切换已观看状态
  Future<void> togglePlayed(String itemId, bool played) async {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) return;

    final path = '/Users/$userId/PlayedItems/$itemId';
    
    try {
      if (played) {
        locator<LogService>().d('✅ [EmbyRepo] 标记为已观看: $itemId');
        await _api.post<dynamic>(path);
      } else {
        locator<LogService>().d('⭕ [EmbyRepo] 标记为未观看: $itemId');
        await _api.delete<dynamic>(path);
      }

      // 1. 同步更新本地结构化数据库 [核心重构]
      final row = await GetIt.I<AppDatabase>().getLocalItem(itemId);
      if (row != null) {
        final domain = LocalItemMapper.toDomain(row);
        final updated = domain.copyWith(
          userData: (domain.userData ?? const UserData()).copyWith(played: played),
        );
        await GetIt.I<AppDatabase>().saveLocalItem(LocalItemMapper.toCompanion(updated));
      }

      _clearHomeAndHistoryCache(userId);
      
    } catch (e) {
      locator<LogService>().e('❌ [EmbyRepo] 切换已观看状态失败: $e');
      rethrow;
    }
  }

  /// [新增] 切换收藏状态 (我的收藏)
  Future<void> toggleFavorite(String itemId, bool isFavorite) async {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) return;

    final path = '/Users/$userId/FavoriteItems/$itemId';
    
    try {
      if (isFavorite) {
        locator<LogService>().d('❤️ [EmbyRepo] 添加到收藏: $itemId');
        await _api.post<dynamic>(path);
      } else {
        locator<LogService>().d('💔 [EmbyRepo] 从收藏移除: $itemId');
        await _api.delete<dynamic>(path);
      }

      // 2. 同步更新本地结构化数据库 [核心重构]
      final row = await GetIt.I<AppDatabase>().getLocalItem(itemId);
      if (row != null) {
        final domain = LocalItemMapper.toDomain(row);
        final updated = domain.copyWith(
          userData: (domain.userData ?? const UserData()).copyWith(isFavorite: isFavorite),
        );
        await GetIt.I<AppDatabase>().saveLocalItem(LocalItemMapper.toCompanion(updated));
      }

      // 3. 同时清理 API 层的针对该路径的缓存
      final prefix = '/Users/$userId/Items';
      await GetIt.I<AppDatabase>().clearCacheForPath(prefix);
      
      // 4. 发送通知，让所有订阅了列表流的地方感知到变化并重新加载
      _notifyListRefresh('/Users/$userId/Items');
      
    } catch (e) {
      locator<LogService>().e('❌ [EmbyRepo] 切换收藏状态失败: $e');
      rethrow;
    }
  }

  dynamic _safeParseJson(String dataStr, String contextTag) {
    final trimmed = dataStr.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('<')) {
      throw NetworkException('服务器返回了网页而非数据 (可能是认证或地址错误)');
    }
    try {
      return jsonDecode(trimmed);
    } catch (e) {
      throw NetworkException('JSON解析失败');
    }
  }

  // --- SWR (Stale-While-Revalidate) Implementation ---

  // SWR 通用 Stream 构建器
  // SWR 通用 Stream 构建器 (响应式包装器)
  Stream<List<EmbyItem>> _createListStream({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    List<EmbyItem> Function(List<EmbyItem>)? processor,
    Duration revalidateTimeout = const Duration(seconds: 60),
    bool isBackground = false,
  }) =>
      // 监听全局刷新流，当路径开始于通知前缀时重新触发
      refreshStream.where((prefix) => path.startsWith(prefix)).startWith('').switchMap((_) => _executeListStream(
            path: path,
            params: params,
            cacheKey: cacheKey,
            processor: processor,
            revalidateTimeout: revalidateTimeout,
            isBackground: isBackground,
          ));

  // SWR 核心抓取逻辑 (执行器)
  Stream<List<EmbyItem>> _executeListStream({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    List<EmbyItem> Function(List<EmbyItem>)? processor,
    required Duration revalidateTimeout,
    required bool isBackground,
  }) async* {
    // 1. 磁盘缓存 (Stale - 优先从结构化表检索)
    try {
      final String? parentIdForQuery = params?['ParentId'] as String?;
      if (parentIdForQuery != null) {
        final localRows = await GetIt.I<AppDatabase>().getLocalItemsByParent(parentIdForQuery);
        if (localRows.isNotEmpty) {
          var items = LocalItemMapper.toDomainList(localRows);
          
          // 简单的客户端排序适配
          final String sortBy = (params?['SortBy'] as String?) ?? 'SortName';
          final String sortOrder = (params?['SortOrder'] as String?) ?? 'Ascending';
          final bool isAscending = sortOrder == 'Ascending';
          
          if (sortBy == 'DateCreated' || sortBy == 'DatePlayed') {
             items.sort((a, b) {
               final comp = (a.dateCreated ?? DateTime(0)).compareTo(b.dateCreated ?? DateTime(0));
               return isAscending ? comp : -comp;
             });
          }
          
          locator<LogService>().v('🏠 [SWR] Structured DB Hit: $cacheKey (Count: ${items.length})');
          
          if (processor != null) {
            items = await compute(processor, items);
          }
          yield items;
        }
      }
    } catch (e) {
      locator<LogService>().w('⚠️ [SWR] Structured Table Hit Error: $e');
    }

    // 3. 网络请求 (Revalidate)
    try {
      locator<LogService>().v('🔄 [SWR] Revalidating: $cacheKey');
      final swatch = Stopwatch()..start();

      var items = await _fetchList(
        path: path,
        params: params,
        cacheKey: cacheKey,
        forceRefresh: true, 
        isBackground: isBackground,
      );

      final duration = swatch.elapsedMilliseconds;
      locator<LogService>()
          .v('✅ [SWR] Revalidation Success: $cacheKey (耗时: ${duration}ms)');

      // [核心新增] 将新鲜数据同步到结构化本地表
      unawaited(_syncItemsToLocal(items));

      if (processor != null) {
        items = await compute(processor, items);
      }
      
      yield items;
      _networkLoadTrigger.add(cacheKey);
    } catch (e) {
      locator<LogService>().e('❌ [SWR] Revalidation Failed: $cacheKey', error: e);
      yield* Stream.error(e);
    }
  }

  Stream<List<EmbyItem>> getUserViewsStream() async* {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) {
      yield* Stream.error(AuthException('User ID is null'));
      return;
    }

    locator<LogService>().v('🔍 [EmbyRepo] getUserViewsStream: $userId');
    yield* _createListStream(
      path: '/Users/$userId/Views',
      cacheKey: 'userViews_$userId',
      isBackground: true,
      params: {
        'Fields':
            'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,CollectionType',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }

  Stream<List<EmbyItem>> getResumeItemsStream() async* {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) {
      yield [];
      return;
    }
    yield* _createListStream(
      path: '/Users/$userId/Items/Resume',
      cacheKey: 'resumeItems_v3_$userId',
      isBackground: true,
      params: {
        'Limit': 32,
        'Recursive': true,
        'Fields':
            'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated',
        'EnableImageTypes': 'Primary,Backdrop',
        'MediaTypes': 'Video',
        'IncludeItemTypes': 'Movie,Episode,Video',
        'SortBy': 'DatePlayed',
        'SortOrder': 'Descending',
      },
      processor: EmbyItemTransformer.processResumeItems,
    );
  }

  Stream<List<EmbyItem>> getAllNextUpStream({
    int limit = 20,
  }) async* {
    final userId = _auth.userId;
    if (userId == null || userId.isEmpty) {
      yield [];
      return;
    }
    yield* _createListStream(
      path: '/Shows/NextUp',
      cacheKey: 'all_next_up_v2_$userId', // [核心修复] 更新 key
      isBackground: true,
      params: {
        'Limit': 24, // 增加到 24 以对齐 web 端
        'Recursive': true,
        'Fields':
            'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,BackdropImageTags,ParentId,IndexNumber,ParentIndexNumber,UserData,RunTimeTicks,CommunityRating,ProductionYear,DateCreated',
        'EnableImageTypes': 'Primary,Backdrop',
        'SortBy': 'DatePlayed',
        'SortOrder': 'Descending',
      },
      processor: EmbyItemTransformer.processResumeItems,
    );
  }

  Stream<List<EmbyItem>> getHomeResumeContentStream() =>
      Rx.combineLatest2<List<EmbyItem>, List<EmbyItem>, List<EmbyItem>>(
        getResumeItemsStream().onErrorReturn([]),
        getAllNextUpStream().onErrorReturn([]),
        (resume, nextUp) =>
            EmbyItemTransformer.mergeResumeAndNextUp(
          MergeParams(resume, nextUp),
        ),
      ).distinct(listEquals);

  /// [核心新增] 获取最新内容 (流模式)
  Stream<List<EmbyItem>> getLatestItemsFromParentStream({
    required String parentId,
    String? collectionType,
    int limit = 10,
  }) {
    final bool isMovie = (collectionType == 'movies');
    return _createListStream(
      path: '/Users/${_auth.userId}/Items/Latest',
      cacheKey: 'latest_items_standard_${parentId}_${_auth.userId}',
      isBackground: true,
      params: {
        'ParentId': parentId,
        'Limit': limit,
        'GroupItems': !isMovie, 
        if (isMovie) 'IncludeItemTypes': 'Movie',
        'Fields':
            'PrimaryImageAspectRatio,ImageTags,BackdropImageTags,UserData,RunTimeTicks,CommunityRating,ProductionYear,SeriesName,SeriesId,ParentId,SeriesPrimaryImageTag,RecursiveItemCount,ChildCount',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }

  /// [核心新增] 获取项目列表 (流模式)
  Stream<List<EmbyItem>> getItemsStream({
    String? parentId,
    bool recursive = false,
    String? includeItemTypes,
    String sortBy = 'SortName',
    String sortOrder = 'Ascending',
    int? limit,
    int? startIndex,
    String? fields,
    String? personId,
    String enableImageTypes = 'Primary,Backdrop,Thumb',
    String? years,
    String? genres,
    double? minCommunityRating,
  }) {
    const String defaultLightFields =
        'PrimaryImageAspectRatio,ParentId,ParentIndexNumber,IndexNumber,ImageTags,BackdropImageTags,SeriesId,SeriesName,UserData,RunTimeTicks,CollectionType,SeriesPrimaryImageTag,CommunityRating,ProductionYear,RecursiveItemCount';

    final params = <String, dynamic>{
      'ParentId': ?parentId,
      'Recursive': recursive,
      'SortBy': sortBy,
      'SortOrder': sortOrder,
      'Limit': ?limit,
      'StartIndex': ?startIndex,
      'PersonIds': ?personId,
      'Fields': fields ?? defaultLightFields,
      'EnableImageTypes': enableImageTypes,
      'Years': ?years,
      'Genres': ?genres,
      'MinCommunityRating': ?minCommunityRating,
    };
    if (includeItemTypes != null) params['IncludeItemTypes'] = includeItemTypes;

    final cacheKey =
        "items_${parentId ?? 'root'}_${personId ?? 'noperson'}_${sortBy}_${sortOrder}_${fields}_${includeItemTypes}_${enableImageTypes}_${years ?? ''}_${genres ?? ''}_${minCommunityRating ?? ''}";

    return _createListStream(
      path: '/Users/${_auth.userId}/Items',
      cacheKey: cacheKey,
      isBackground: true,
      params: params,
    );
  }

  /// [优化] 有条件的执行 compute，避免小数据的 Isolate 启动开销
  Future<T> _runWithConditionalCompute<P, T>(
    T Function(P) callback,
    P params, {
    int threshold = 50,
  }) async {
    if (params is List && params.length > threshold) {
      return compute(callback, params);
    }
    return callback(params);
  }

  Future<List<EmbyItem>> _fetchList({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    required bool forceRefresh,
    Duration? cacheDuration,
    String? customBaseUrl,
    Map<String, dynamic>? customHeaders,
    bool isBackground = false,
  }) async {
    final swatch = Stopwatch()..start();

    // 1. [已完成] Repository 层内存缓存已移除，交给 ApiCacheInterceptor 处理

    try {
      locator<LogService>().v(
        '→ Fetching $path with params: $params (ForceRefresh: $forceRefresh)',
      );

      // 根据缓存键决定缓存时长
      // 优先级: 显式传入 > 媒体库默认 > 通用默认
      Duration? effectiveDuration = cacheDuration;
      if (effectiveDuration == null) {
        if (cacheKey.contains('userViews')) {
          // 媒体库视图数据缓存1小时
          effectiveDuration = const Duration(hours: 1);
        } else if (cacheKey.contains('resumeItems') ||
            cacheKey.contains('playback_history')) {
          // 继续观看和播放历史缓存30分钟
          effectiveDuration = const Duration(minutes: 30);
        }
      }

      // [核心修复] 将 forceRefresh 传递给 API Client (HTTP 缓存)
      // 如果 forceRefresh 为 true，则 useCache 设为 false，强制 API Client 发起新请求
      final response = await _api.get(
        path,
        queryParameters: params,
        useCache: !forceRefresh,
        cacheDuration: effectiveDuration,
        customBaseUrl: customBaseUrl,
        customHeaders: customHeaders,
        isBackground: isBackground,
      );

      final reqTime = swatch.elapsedMilliseconds;
      locator<LogService>().v('✓ Response received for $path (网络/HTTP缓存耗时: ${reqTime}ms)');

      dynamic jsonData;
      if (response.data is String) {
        jsonData = _safeParseJson(response.data as String, path);
      } else {
        jsonData = response.data;
      }

      if (jsonData == null) return [];

      // [优化] 只有数据量大时才使用 compute
      final items = await _runWithConditionalCompute(
        EmbyItemTransformer.parseItemList,
        jsonData,
      );
      final parseTime = swatch.elapsedMilliseconds - reqTime;

      locator<LogService>().v(
        '✓ Parsed ${items.length} items for $path (解析耗时: ${parseTime}ms, 总计: ${swatch.elapsedMilliseconds}ms)',
      );

      return items;
    } catch (e) {
      locator<LogService>().d(
        '❌ Error fetching $path: $e (经过: ${swatch.elapsedMilliseconds}ms)',
      );
      rethrow;
    }
  }

  /// [新增] 通过外部 ID (ProviderIds) 在当前服务器查找对应项目
  /// 用于详情页的多服务器资源匹配
  Future<List<EmbyItem>> findItemsByProviderId({
    required Map<String, String> providerIds,
    required String itemType,
  }) async {
    final List<String> idQueries = [];
    providerIds.forEach((key, value) {
      // 过滤掉自定义 ID 或空值，只保留标准的 TMDb/IMDb 等比例外部标识符
      final k = key.toLowerCase();
      if (value.isNotEmpty) {
        if (k == 'tmdb') {
          idQueries.add('Tmdb:$value');
        } else if (k == 'imdb') {
          idQueries.add('Imdb:$value');
        } else if (k == 'tvdb') {
          idQueries.add('Tvdb:$value');
        }
      }
    });

    if (idQueries.isEmpty) return [];

    return _fetchList(
      path: '/Users/${_auth.userId}/Items',
      cacheKey: 'provider_search_${idQueries.join('_')}',
      forceRefresh: true, // 跨站搜索对准确性要求极高，强制请求最新数据
      params: {
        'AnyProviderIdEquals': idQueries.join(','),
        'IncludeItemTypes': itemType,
        'Recursive': true,
        'Fields': 'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,UserData,RunTimeTicks,CommunityRating,ProductionYear,ParentBackdropImageTags,MediaSources,Overview,ProviderIds',
        'EnableImageTypes': 'Primary,Backdrop,Thumb',
      },
    );
  }

  Future<List<EmbyItem>> searchItemsByName({
    required String searchTerm,
    required String itemType,
  }) async =>
      _fetchList(
        path: '/Users/${_auth.userId}/Items',
        cacheKey: 'search_name_${searchTerm}_$itemType',
        forceRefresh: true,
        params: {
          'SearchTerm': searchTerm,
          'IncludeItemTypes': itemType,
          'Recursive': true,
          'Fields':
              'PrimaryImageAspectRatio,SeriesName,SeriesId,ImageTags,SeriesPrimaryImageTag,UserData,RunTimeTicks,CommunityRating,ProductionYear,ParentBackdropImageTags,MediaSources,Overview,ProviderIds',
          'EnableImageTypes': 'Primary,Backdrop,Thumb',
        },
      );
}
