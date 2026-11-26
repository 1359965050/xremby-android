import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 统一的 API 缓存与 ETag 拦截器
/// 
/// 职责：
/// 1. 处理 GET 请求的本地缓存检查 (SQLite)
/// 2. 实现 ETag/If-None-Match 机制，减少数据传输
/// 3. 支持拦截并返回 304 对应的本地数据
class ApiCacheInterceptor extends Interceptor {
  ApiCacheInterceptor({
    required this.database,
    required this.logger,
  });

  final AppDatabase database;
  final LogService logger;

  // 控制参数常量
  static const String kUseCache = 'useCache';
  static const String kCacheDuration = 'cacheDuration';
  static const String kForceRefresh = 'forceRefresh';
  static const String kIsBackground = 'isBackground';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // 仅针对 GET 请求执行缓存拦截
    if (options.method != 'GET') {
      return handler.next(options);
    }

    final bool useCache = (options.extra[kUseCache] as bool?) ?? false;
    final bool forceRefresh = (options.extra[kForceRefresh] as bool?) ?? false;
    final Duration? cacheDuration = options.extra[kCacheDuration] as Duration?;

    if (!useCache) {
      return handler.next(options);
    }

    final cacheKey = _generateCacheKey(options);

    // 1. 检查是否存在 ETag
    final cached = await database.getCache(cacheKey);
    if (cached != null && cached.etag != null) {
      options.headers['If-None-Match'] = cached.etag;
      logger.v('✓ ETag added: ${cached.etag}', tag: 'CacheInterceptor');
    }

    // 2. 如果不是强制刷新，尝试返回缓存内容 (SWR 逻辑的基础)
    if (!forceRefresh && cached != null) {
      final now = DateTime.now();
      final isExpired = cacheDuration != null && now.difference(cached.timestamp) > cacheDuration;

      if (!isExpired) {
        logger.v('✓ Cache hit (valid): $cacheKey', tag: 'CacheInterceptor');
        
        // 解析并返回缓存响应
        final response = await _buildResponseFromCache(cached, options);
        if (response != null) {
          return handler.resolve(response);
        }
      } else {
        logger.v('⚠ Cache hit (expired): $cacheKey', tag: 'CacheInterceptor');
      }
    }

    return handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) async {
    final bool useCache = (response.requestOptions.extra[kUseCache] as bool?) ?? false;
    
    if (!useCache || response.requestOptions.method != 'GET') {
      return handler.next(response);
    }

    final cacheKey = _generateCacheKey(response.requestOptions);
    final statusCode = response.statusCode;

    // 1. 处理 304 Not Modified
    if (statusCode == 304) {
      logger.i('↻ 304 Not Modified: $cacheKey', tag: 'CacheInterceptor');
      final cached = await database.getCache(cacheKey);
      if (cached != null) {
        final cachedResponse = await _buildResponseFromCache(cached, response.requestOptions);
        if (cachedResponse != null) {
          return handler.resolve(cachedResponse);
        }
      }
    }

    // 2. 处理 200 OK，同步到本地缓存
    if (statusCode == 200 && response.data != null) {
      final etag = response.headers.value('etag');
      
      try {
        final dynamic rawData = response.data;
        String? jsonString;
        
        if (rawData is String) {
          jsonString = rawData;
        } else {
          // 如果已经是 Map，则进行编码。大数据量建议使用 compute。
          jsonString = (rawData is Map && rawData.length > 50)
              ? await compute(_jsonEncodeCompute, rawData)
              : jsonEncode(rawData);
        }

        if (jsonString != null) {
          await database.saveCacheWithEtag(cacheKey, jsonString, etag, DateTime.now());
          logger.v('💾 Saved to cache (ETag: $etag): $cacheKey', tag: 'CacheInterceptor');
        }
      } catch (e) {
        logger.w('⚠️ Failed to save cache: $e', tag: 'CacheInterceptor');
      }
    }

    return handler.next(response);
  }

  String _generateCacheKey(RequestOptions options) {
    String baseUrl = options.baseUrl;
    if (baseUrl.endsWith('/')) {
      baseUrl = baseUrl.substring(0, baseUrl.length - 1);
    }
    String path = options.path;
    if (!path.startsWith('/')) {
      path = '/$path';
    }
    final params = options.queryParameters.isNotEmpty ? '?${_encodeQuery(options.queryParameters)}' : '';
    return '$baseUrl$path$params';
  }

  String _encodeQuery(Map<String, dynamic> params) {
    if (params.isEmpty) return '';

    final sortedKeys = params.keys.toList()..sort();
    final List<String> parts = [];

    for (final key in sortedKeys) {
      final value = params[key];
      if (value == null) continue;

      final encodedKey = Uri.encodeQueryComponent(key);
      if (value is Iterable) {
        final encodedValues = value
            .where((v) => v != null)
            .map((v) => Uri.encodeQueryComponent(v.toString()))
            .join(',');
        parts.add('$encodedKey=$encodedValues');
      } else {
        parts.add('$encodedKey=${Uri.encodeQueryComponent(value.toString())}');
      }
    }

    return parts.join('&');
  }

  Future<Response<dynamic>?> _buildResponseFromCache(ApiCacheData cached, RequestOptions options) async {
    try {
      final String rawJson = cached.dataJson;
      final data = rawJson.length > 50 * 1024
          ? await compute(jsonDecode, rawJson)
          : jsonDecode(rawJson);

      return Response<dynamic>(
        data: data,
        statusCode: 200,
        requestOptions: options,
      );
    } catch (e) {
      logger.w('⚠️ Build response from cache failed: $e', tag: 'CacheInterceptor');
      return null;
    }
  }
}

// 独立顶层函数以便 compute 使用
String _jsonEncodeCompute(dynamic data) => jsonEncode(data);

/// 为 AppDatabase 扩展支持 ETag 的方法
extension AppDatabaseCacheExtension on AppDatabase {
  Future<void> saveCacheWithEtag(String key, String data, String? etag, DateTime time) =>
      into(apiCaches).insertOnConflictUpdate(
        ApiCachesCompanion.insert(
          cacheKey: key,
          dataJson: data,
          etag: Value(etag),
          timestamp: time,
        ),
      );
}
