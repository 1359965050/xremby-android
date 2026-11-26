import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:xremby/core/error/exceptions.dart';
import 'package:xremby/core/network/dio_client.dart';
import 'package:xremby/core/network/interceptors/api_cache_interceptor.dart';

/// Emby 远程 API 客户端
/// 
/// [重构说明]：
/// 1. 移除了方法内部的手动 SQLite 缓存逻辑。
/// 2. 统一通过 Dio 拦截器 (ApiCacheInterceptor) 自动处理缓存与 ETag。
/// 3. 剥离了业务逻辑，仅保留底层的 REST 请求封装。
class EmbyApiClient {
  // 使用重构后的 DioClient
  Dio get _dio => GetIt.instance<DioClient>().dio;
  
  // 初始化方法 (保留用于兼容性)
  Future<void> init() async {
    debugPrint('📦 [EmbyApiClient] 初始化完成 (缓存逻辑已上浮至拦截器层)');
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool useCache = true,
    bool forceRefresh = false,
    Duration? cacheDuration,
    String? customBaseUrl,
    Map<String, dynamic>? customHeaders,
    bool isBackground = false,
  }) async {
    if (path.isEmpty) {
      throw ArgumentException('请求路径不能为空');
    }

    try {
      final Map<String, dynamic> headers = options?.headers ?? {};
      if (customHeaders != null) {
        headers.addAll(customHeaders);
      }

      final mergedOptions = Options(
        headers: headers,
        contentType: options?.contentType,
        sendTimeout: options?.sendTimeout,
        receiveTimeout: options?.receiveTimeout,
        responseType: ResponseType.plain,
        extra: {
          ...?options?.extra,
          ApiCacheInterceptor.kUseCache: useCache,
          ApiCacheInterceptor.kForceRefresh: forceRefresh,
          ApiCacheInterceptor.kCacheDuration: ?cacheDuration,
          ApiCacheInterceptor.kIsBackground: isBackground,
          if (customBaseUrl != null || customHeaders != null) 'skipAuth': true,
        },
      );

      final response = await _dio.get<dynamic>(
        customBaseUrl != null ? '$customBaseUrl$path' : path,
        queryParameters: queryParameters,
        options: mergedOptions,
      );

      return response;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw NetworkException('Unexpected error: $e');
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    String? customBaseUrl,
    Map<String, dynamic>? customHeaders,
    bool isBackground = false,
  }) async {
    if (path.isEmpty) {
      throw ArgumentException('请求路径不能为空');
    }

    try {
      String? jsonData;
      if (data != null) {
        jsonData = (data is Map && data.length > 50)
            ? await compute(_encodeWithCompute, data)
            : jsonEncode(data);
      }

      final Map<String, dynamic> headers = options?.headers ?? {};
      if (customHeaders != null) {
        headers.addAll(customHeaders);
      }

      final mergedOptions = Options(
        headers: headers,
        contentType: 'application/json',
        sendTimeout: options?.sendTimeout,
        receiveTimeout: options?.receiveTimeout,
        responseType: ResponseType.plain,
        extra: {
          ...?options?.extra,
          ApiCacheInterceptor.kIsBackground: isBackground,
          if (customBaseUrl != null || customHeaders != null) 'skipAuth': true,
        },
      );

      return await _dio.post<T>(
        customBaseUrl != null ? '$customBaseUrl$path' : path,
        data: jsonData,
        queryParameters: queryParameters,
        options: mergedOptions,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw NetworkException('Unexpected error: $e');
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    String? customBaseUrl,
    Map<String, dynamic>? customHeaders,
    bool isBackground = false,
  }) async {
    if (path.isEmpty) {
      throw ArgumentException('请求路径不能为空');
    }

    try {
      final Map<String, dynamic> headers = options?.headers ?? {};
      if (customHeaders != null) {
        headers.addAll(customHeaders);
      }

      final mergedOptions = Options(
        headers: headers,
        contentType: options?.contentType,
        sendTimeout: options?.sendTimeout,
        receiveTimeout: options?.receiveTimeout,
        responseType: ResponseType.plain,
        extra: {
          ...?options?.extra,
          ApiCacheInterceptor.kIsBackground: isBackground,
          if (customBaseUrl != null || customHeaders != null) 'skipAuth': true,
        },
      );

      return await _dio.delete<T>(
        customBaseUrl != null ? '$customBaseUrl$path' : path,
        queryParameters: queryParameters,
        options: mergedOptions,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw NetworkException('Unexpected error: $e');
    }
  }

  // --- 辅助方法 ---

  Exception _handleDioError(DioException e) {
    try {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return NetworkException('连接超时', statusCode: 408);
      }

      if (e.error is FormatException &&
          e.error.toString().contains('Unexpected character')) {
        return NetworkException('服务器数据格式错误', statusCode: 400);
      }

      if (e.response != null) {
        return NetworkException.fromStatusCode(
          e.response?.statusCode ?? 500,
          message: e.response?.statusMessage ?? '未知错误',
        );
      }
      return NetworkException(e.message ?? '网络请求失败');
    } catch (error) {
      return NetworkException('网络请求处理失败: ${error.toString()}');
    }
  }

  Future<void> clearApiCaches() async {
    // 转发各级清除逻辑 (拦截器会处理，但这里保留接口以便旧代码调用)
    await GetIt.I<DioClient>().database.clearApiCaches();
  }
}

// Top-level function for compute
String _encodeWithCompute(dynamic data) => jsonEncode(data);
