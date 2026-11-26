import 'dart:io' as io;
import 'dart:math';
import 'package:dio/dio.dart' show BaseOptions, Dio, DioException, DioExceptionType, ErrorInterceptorHandler, Interceptor, InterceptorsWrapper, RequestInterceptorHandler, RequestOptions, Response, ResponseInterceptorHandler;
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 核心网络客户端
/// 
/// 负责处理应用内的大部分网络请求，特别是与 Emby 服务器的交互。
/// 采用单例模式，内部封装了 Dio 实例，并配置了：
/// - 底层 IOHttpClientAdapter (禁用代理，限制并发)
/// - 自动解压缩拦截器
/// - 统一重试机制 (针对连接错误和 5xx)
/// - 认证信息注入 (Emby Web 伪装)
/// - 详细的日志输出
class HttpClient {
  factory HttpClient() => _instance;

  HttpClient._internal() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        followRedirects: true,
        maxRedirects: 5,
        validateStatus: (status) => status != null && status < 600,
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
          'Accept': 'application/json',
          // [终极修复] 禁用长连接，防止 Windows 在复用 TCP 会话时触发重名冲突
          'Connection': 'close',
        },
      ),
    );

    _dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = io.HttpClient();
        client.findProxy = null;
        // 1. 禁用自动身份验证响应，防止 Windows 自动尝试 NTLM/Kerberos 导致重名冲突
        client.authenticate = (uri, scheme, realm) => Future.value(false);
        // 2. 限制并发并设置更短的闲置超时，加快 Socket 回收
        client.maxConnectionsPerHost = 4;
        client.idleTimeout = Duration.zero;
        return client;
      },
    );

    debugPrint('🚀 [HTTP] 客户端已初始化 (Camouflage: Emby Web, MaxConn: 4)');

    // 添加解压缩拦截器逻辑
    try {
      _dio.interceptors.add(
        InterceptorsWrapper(
          onResponse: (response, handler) {
            final contentEncoding = response.headers.value('content-encoding');
            if (contentEncoding != null &&
                (contentEncoding.contains('gzip') ||
                    contentEncoding.contains('deflate') ||
                    contentEncoding.contains('br'))) {
              locator<LogService>().v('✓ 自动解压缩: $contentEncoding', tag: 'HTTP');
            }
            handler.next(response);
          },
        ),
      );
    } catch (e) {
      debugPrint('⚠️ [HTTP] 配置解压缩拦截器失败: $e');
    }

    // 添加核心业务拦截器 (顺序很重要)
    _dio.interceptors.add(_RetryInterceptor());
    _dio.interceptors.add(_AuthInterceptor());
    _dio.interceptors.add(_LoggingInterceptor());
  }

  static final HttpClient _instance = HttpClient._internal();

  late Dio _dio;
  Dio get dio => _dio;
}

/// 重试拦截器：自动重试网络请求
class _RetryInterceptor extends Interceptor {
  static const int maxRetries = 3;
  static const Duration baseDelay = Duration(milliseconds: 500);
  static const Duration maxDelay = Duration(seconds: 4);
  final Random _random = Random();

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.requestOptions.cancelToken?.isCancelled == true) {
      return super.onError(err, handler);
    }

    if (_shouldRetry(err) && err.requestOptions.extra['noRetry'] != true) {
      final int retryCount = (err.requestOptions.extra['retryCount'] as int?) ?? 0;

      if (retryCount < maxRetries) {
        final int nextAttempt = retryCount + 1;
        err.requestOptions.extra['retryCount'] = nextAttempt;

        // [优化] 屏蔽掉 Windows 恼人的 "重名冲突" 冗余警告日志
        final isNameConflict = err.message?.contains('由于网络上有重名') ?? false;
        final delay = _calculateBackoffDelay(nextAttempt);

        if (!isNameConflict) {
          locator<LogService>().w(
            '🔄 网络请求失败 [${err.type}]: ${err.message}，退避 ${delay.inMilliseconds}ms 后重试 ($nextAttempt/$maxRetries)...',
            tag: 'HTTP',
          );
        }

        await Future<void>.delayed(delay);

        if (err.requestOptions.cancelToken?.isCancelled == true) {
          return super.onError(err, handler);
        }

        try {
          // [修复] 使用单例实例重试，确保连接复用
          final response = await HttpClient().dio.fetch<dynamic>(err.requestOptions);
          handler.resolve(response);
          return;
        } catch (e) {
          locator<LogService>().w('❌ 重试失败: ${err.requestOptions.uri}', error: e, tag: 'HTTP');
        }
      }
    }
    super.onError(err, handler);
  }

  Duration _calculateBackoffDelay(int attempt) {
    final int baseMs = baseDelay.inMilliseconds;
    final int expMs = baseMs * (1 << (attempt - 1));
    final double jitterFactor = 0.8 + (_random.nextDouble() * 0.4);
    final int jitteredMs = (expMs * jitterFactor).round();
    final int cappedMs = min(jitteredMs, maxDelay.inMilliseconds);
    return Duration(milliseconds: cappedMs);
  }

  bool _shouldRetry(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return true;
      case DioExceptionType.badResponse:
        final statusCode = err.response?.statusCode;
        return statusCode != null && statusCode >= 500 && statusCode < 600;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
        return false;
    }
  }
}

/// 认证拦截器：自动注入 Emby 认证信息
class _AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final auth = locator.authService;

    // [核心修复] 路径敏感性检查：只为 Emby API 注入认证头
    // 避免将 Emby 凭据发送给 AList、弹幕服务器等第三方 IP，防止触发 Windows 身份冲突
    final bool isEmbyRequest = !options.path.startsWith('http') || 
                               (auth.baseUrl != null && options.path.startsWith(auth.baseUrl!));

    if (!isEmbyRequest) {
      super.onRequest(options, handler);
      return;
    }

    if (!options.path.startsWith('http')) {
      final baseUrl = auth.baseUrl;
      if (baseUrl != null && baseUrl.isNotEmpty) {
        options.baseUrl = baseUrl;
      }
    }

    // 自动注入 Emby 官方标准的认证 Header
    if (auth.accessToken != null) {
      options.headers['X-MediaBrowser-Token'] = auth.accessToken;
    }

    if (auth.authHeader != null) {
      options.headers['X-Emby-Authorization'] = auth.authHeader;
      // [新增] 补全独立 Header，提高服务器端兼容性
      options.headers['X-Emby-Client'] = 'Emby Web';
      options.headers['X-Emby-Device-Name'] = 'Xremby';
      options.headers['X-Emby-Device-Id'] = auth.deviceId;
      options.headers['X-Emby-Client-Version'] = '4.8.1.0';
    }

    options.headers['Content-Type'] = 'application/json';
    super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (locator.authService.isLoggedIn.value) {
          locator.authService.notifySessionExpired();
        }
      });
    }
    super.onError(err, handler);
  }
}

/// 日志拦截器
class _LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      locator<LogService>().v('REQ: ${options.method} ${options.uri}', tag: 'HTTP');
    }
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      locator<LogService>().v('RES: ${response.statusCode} ${response.requestOptions.uri}', tag: 'HTTP');
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final logger = locator<LogService>();
    final path = err.requestOptions.uri.toString();
    final msg = 'HTTP Error: ${err.type} - $path';
    
    if (err.response?.statusCode == 401) {
      logger.w(msg, tag: 'HTTP');
    } else {
      logger.e(msg, error: err.message, tag: 'HTTP');
    }
    super.onError(err, handler);
  }
}
