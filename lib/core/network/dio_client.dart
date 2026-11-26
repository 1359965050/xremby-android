import 'dart:io' as io;
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:xremby/core/network/interceptors/api_cache_interceptor.dart';
import 'package:xremby/core/network/interceptors/auth_interceptor.dart';
import 'package:xremby/core/network/interceptors/error_interceptor.dart';
import 'package:xremby/core/network/interceptors/logging_interceptor.dart';
import 'package:xremby/core/network/interceptors/navigation_interceptor.dart';
import 'package:xremby/core/network/interceptors/retry_interceptor.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/shared/utils/logger.dart';

/// [性能优化] 请求去重 - 存储正在进行的请求
typedef _PendingRequest = Future<Response<dynamic>>;

/// 统一的 Dio 客户端
///
/// 提供配置好的 Dio 实例，包含：
/// - 认证拦截器（自动注入 Token）
/// - 日志拦截器（记录请求/响应）
/// - 错误拦截器（统一错误处理）
/// - 超时配置
/// - 重试机制（可选）
///
/// 使用示例：
/// ```dart
/// final dioClient = locator<DioClient>();
/// final response = await dioClient.get('/Users');
/// ```
class DioClient {
  DioClient({
    required this.authService,
    required this.database,
    required this.logger,
    String? baseUrl,
  }) {
    // 基础配置
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? authService.baseUrl ?? '',
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),

        // 状态码验证
        validateStatus: (status) => status != null && status < 600,

        // [核心加固] 统一设置 Header 特征
        headers: {
          'User-Agent': 'Xremby/1.0.0 (Android; Mobile)',
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=utf-8',
          // [稳定性] 禁用长连接，规避特定网络环境下的 Socket 冲突
          'Connection': 'close',
        },
      ),
    );
 
    // [深度加固] 配置底层适配器，执行连接隔离
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = io.HttpClient();
        client.findProxy = null;
        // 1. 禁用自动身份验证响应，防止系统自动尝试 NTLM/Kerberos 导致冲突
        client.authenticate = (uri, scheme, realm) => Future.value(false);
        // 2. 彻底禁用持久连接，防止 Socket 状态复用
        client.idleTimeout = Duration.zero;
        client.maxConnectionsPerHost = 8; // 移动端可以稍微调高一点
        return client;
      },
    );

    // 添加拦截器（顺序很重要！）
    _setupInterceptors();
  }

  late final Dio dio;
  final AuthService authService;
  final AppDatabase database;
  final LogService logger;

  /// [性能优化] 请求去重 - 缓存正在进行的请求
  final Map<String, _PendingRequest> _pendingRequests = {};

  /// 配置拦截器
  void _setupInterceptors() {
    dio.interceptors.clear();

    // 1. 导航避让拦截器 (置于最前，确保在 IO 发生前拦截)
    dio.interceptors.add(NavigationInterceptor(logger: logger));

    // 2. 重试拦截器
    dio.interceptors.add(RetryInterceptor(dio: dio, logger: logger));

    // 3. API 缓存与 ETag 拦截器 [核心重构]
    dio.interceptors.add(
      ApiCacheInterceptor(database: database, logger: logger),
    );

    // 4. 认证拦截器（处理 Token 注入和刷新）
    dio.interceptors.add(
      AuthInterceptor(dio: dio, authService: authService, logger: logger),
    );

    // 5. 错误拦截器（处理除 304 以外的错误）
    dio.interceptors.add(ErrorInterceptor(logger: logger));

    // 6. 日志拦截器
    dio.interceptors.add(
      LoggingInterceptor(logger: logger, logRequestHeaders: kDebugMode),
    );
  }

  // ==================== 便捷方法 ====================

  /// GET 请求（带去重）
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    bool enableDeduplication = true,
  }) async {
    if (enableDeduplication) {
      final requestKey = _generateRequestKey('GET', path, queryParameters);

      // 如果相同请求正在进行中，直接返回该请求的 Future
      if (_pendingRequests.containsKey(requestKey)) {
        logger.d('请求去重: $requestKey', tag: 'DioClient');
        return _pendingRequests[requestKey]! as Future<Response<T>>;
      }

      // 创建新请求并缓存
      final request = dio
          .get<T>(
            path,
            queryParameters: queryParameters,
            options: options,
            cancelToken: cancelToken,
            onReceiveProgress: onReceiveProgress,
          )
          .whenComplete(() {
            // 请求完成后移除缓存
            _pendingRequests.remove(requestKey);
          });

      _pendingRequests[requestKey] = request as Future<Response<dynamic>>;
      return request;
    }

    // 不启用去重时直接发送请求
    return dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// POST 请求
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) => dio.post<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  /// PUT 请求
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) => dio.put<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  /// DELETE 请求
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) => dio.delete<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  /// PATCH 请求
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) => dio.patch<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  /// 下载文件
  Future<Response<dynamic>> download(
    String urlPath,
    dynamic savePath, {
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool deleteOnError = true,
    String lengthHeader = Headers.contentLengthHeader,
    Options? options,
  }) => dio.download(
    urlPath,
    savePath,
    onReceiveProgress: onReceiveProgress,
    queryParameters: queryParameters,
    cancelToken: cancelToken,
    deleteOnError: deleteOnError,
    lengthHeader: lengthHeader,
    options: options,
  );

  /// 更新 BaseUrl（例如用户切换服务器）
  void updateBaseUrl(String newBaseUrl) {
    dio.options.baseUrl = newBaseUrl;
    logger.i('BaseUrl updated to: $newBaseUrl', tag: 'DioClient');
  }

  /// 清空拦截器并重新设置（用于重置状态）
  void reset() {
    _setupInterceptors();
    _pendingRequests.clear();
    logger.i('DioClient reset', tag: 'DioClient');
  }

  /// [性能优化] 生成请求唯一键用于去重
  String _generateRequestKey(
    String method,
    String path,
    Map<String, dynamic>? queryParameters,
  ) {
    final params =
        queryParameters?.entries.map((e) => '${e.key}=${e.value}').join('&') ??
        '';
    return '$method:$path?$params';
  }
}
