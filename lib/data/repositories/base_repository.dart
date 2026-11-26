import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:rxdart/rxdart.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/error/exceptions.dart';
import 'package:xremby/data/mappers/emby_item_transformer.dart';
import 'package:xremby/data/mappers/local_item_mapper.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/data/sources/remote/emby_api_client.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 基础存储类
/// 
/// 提供通用的 SWR 流构建器和底层请求封装
abstract class BaseRepository {
  BaseRepository(this.api, this.auth);

  @protected
  final EmbyApiClient api;
  @protected
  final AuthService auth;

  // --- 全局刷新发布者 ---
  static final _refreshTrigger = PublishSubject<String>();
  Stream<String> get refreshStream => _refreshTrigger.stream;

  // --- 全局网络加载成功发布者 ---
  static final _networkLoadTrigger = PublishSubject<String>();
  static Stream<String> get networkLoadStream => _networkLoadTrigger.stream;

  void notifyListRefresh(String pathPrefix) {
    _refreshTrigger.add(pathPrefix);
  }

  // --- 通用流构建与执行逻辑 ---

  Stream<List<EmbyItem>> createListStream({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    List<EmbyItem> Function(List<EmbyItem>)? processor,
    Duration revalidateTimeout = const Duration(seconds: 60),
    Duration? cacheDuration,
    bool isBackground = false,
  }) =>
      refreshStream
          .where((prefix) => path.startsWith(prefix))
          .startWith('')
          .switchMap((_) => executeListStream(
                path: path,
                params: params,
                cacheKey: cacheKey,
                processor: processor,
                revalidateTimeout: revalidateTimeout,
                cacheDuration: cacheDuration,
                isBackground: isBackground,
              ))
          .distinct(const ListEquality<EmbyItem>().equals);

  @protected
  Stream<List<EmbyItem>> executeListStream({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    List<EmbyItem> Function(List<EmbyItem>)? processor,
    required Duration revalidateTimeout,
    Duration? cacheDuration,
    required bool isBackground,
  }) async* {
    // 1. 尝试从结构化本地表获取缓存
    bool cacheFound = false;
    try {
      final String? parentIdForQuery = params?['ParentId'] as String?;
      if (parentIdForQuery != null) {
        final localRows = await GetIt.I<AppDatabase>().getLocalItemsByParent(parentIdForQuery);
        if (localRows.isNotEmpty) {
          var items = LocalItemMapper.toDomainList(localRows);
          // 简单的排序适配，匹配 API 默认行为
          _sortItemsLocally(items, params);
          
          if (processor != null) {
            items = await compute(processor, items);
          }
          yield items;
          cacheFound = true;
          locator<LogService>().v('✓ [Repo] Structured DB Hit: $parentIdForQuery');
        }
      }
      
      // 1.1 如果结构化表未命中，尝试从通用 API 缓存表获取 (针对首页媒体库列表、继续观看等)
      if (!cacheFound) {
        final cachedData = await GetIt.I<AppDatabase>().getCache(cacheKey);
        if (cachedData != null) {
          final jsonData = safeParseJson(cachedData.dataJson, 'CacheHit');
          if (jsonData != null) {
            var items = await runWithConditionalCompute(
              EmbyItemTransformer.parseItemList,
              jsonData,
            );
            if (processor != null) {
              items = await compute(processor, items);
            }
            yield items;
            cacheFound = true;
            locator<LogService>().v('✓ [Repo] ApiCache Hit: $cacheKey');
          }
        }
      }
    } catch (e) {
      locator<LogService>().w('⚠️ [Repo] Cache Hit Error: $e');
    }

    // 2. 发起网络更新 (Revalidate)
    try {
      var items = await fetchList(
        path: path,
        params: params,
        cacheKey: cacheKey,
        forceRefresh: true,
        cacheDuration: cacheDuration,
        isBackground: isBackground,
      );

      // 同步到结构化表
      unawaited(syncItemsToLocal(items));

      if (processor != null) {
        items = await compute(processor, items);
      }
      yield items;
      _networkLoadTrigger.add(cacheKey);
    } catch (e) {
      final isNameConflict = e.toString().contains('由于网络上有重名');
      if (!isNameConflict) {
        locator<LogService>().e('❌ [SWR] Revalidation Failed: $cacheKey', error: e);
      } else {
        locator<LogService>().v('⏭️ [SWR] Silent Skip: Name conflict on $cacheKey');
      }
      yield* Stream.error(e);
    }
  }

  @protected
  Future<List<EmbyItem>> fetchList({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    required bool forceRefresh,
    Duration? cacheDuration,
    String? customBaseUrl,
    Map<String, dynamic>? customHeaders,
    bool isBackground = false,
  }) async {
    try {
      // 通过 API Client 获取数据 (拦截器会自动处理 HTTP 缓存和 ETag)
      final response = await api.get(
        path,
        queryParameters: params,
        forceRefresh: forceRefresh,
        cacheDuration: cacheDuration,
        customBaseUrl: customBaseUrl,
        customHeaders: customHeaders,
        isBackground: isBackground,
      );

      dynamic jsonData = response.data;
      if (jsonData is String) {
        jsonData = safeParseJson(jsonData, path);
      }

      if (jsonData == null) return [];

      return await runWithConditionalCompute(
        EmbyItemTransformer.parseItemList,
        jsonData,
      );
    } catch (e) {
      final isNameConflict = e.toString().contains('由于网络上有重名');
      if (!isNameConflict) {
        locator<LogService>().d('❌ Error fetching $path: $e');
      }
      rethrow;
    }
  }

  @protected
  Future<EmbyItem> fetchSingle({
    required String path,
    Map<String, dynamic>? params,
    required String cacheKey,
    required bool forceRefresh,
    Duration? cacheDuration,
    String? customBaseUrl,
    Map<String, dynamic>? customHeaders,
    bool isBackground = false,
  }) async {
    try {
      final response = await api.get(
        path,
        queryParameters: params,
        forceRefresh: forceRefresh,
        cacheDuration: cacheDuration,
        customBaseUrl: customBaseUrl,
        customHeaders: customHeaders,
        isBackground: isBackground,
      );

      dynamic jsonData = response.data;
      if (jsonData is String) {
        jsonData = safeParseJson(jsonData, path);
      }

      if (jsonData == null) throw NetworkException('获取单项数据为空');

      return await runWithConditionalCompute<dynamic, EmbyItem>(
        EmbyItemTransformer.parseSingleItem,
        jsonData,
        threshold: 0, // 单项通常不需要 compute，但为了统一逻辑保持结构
      );
    } catch (e) {
      final isNameConflict = e.toString().contains('由于网络上有重名');
      if (!isNameConflict) {
        locator<LogService>().d('❌ Error fetching single $path: $e');
      }
      rethrow;
    }
  }

  // --- 辅助方法 ---

  void _sortItemsLocally(List<EmbyItem> items, Map<String, dynamic>? params) {
    if (params == null) return;
    final String sortBy = (params['SortBy'] as String?) ?? 'SortName';
    final String sortOrder = (params['SortOrder'] as String?) ?? 'Ascending';
    final bool isAscending = sortOrder == 'Ascending';

    if (sortBy == 'DateCreated' || sortBy == 'DatePlayed') {
      items.sort((a, b) {
        final comp = (a.dateCreated ?? DateTime(0)).compareTo(b.dateCreated ?? DateTime(0));
        return isAscending ? comp : -comp;
      });
    }
  }

  @protected
  Future<void> syncItemsToLocal(List<EmbyItem> items) async {
    if (items.isEmpty) return;
    try {
      final companions = LocalItemMapper.toCompanionList(items);
      await GetIt.I<AppDatabase>().saveLocalItems(companions);
    } catch (e) {
      locator<LogService>().w('⚠️ [Repo] Sync to local failed: $e');
    }
  }

  @protected
  dynamic safeParseJson(String dataStr, String contextTag) {
    final trimmed = dataStr.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('<')) {
      throw NetworkException('服务器返回异常页面');
    }
    try {
      return jsonDecode(trimmed);
    } catch (e) {
      throw NetworkException('JSON解析失败');
    }
  }

  @protected
  Future<T> runWithConditionalCompute<P, T>(
    T Function(P) callback,
    P params, {
    int threshold = 50,
  }) async {
    if (params is List && params.length > threshold) {
      return compute(callback, params);
    }
    return callback(params);
  }
}
