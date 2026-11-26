import 'package:dio/dio.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 日志拦截器
///
/// 负责记录所有 HTTP 请求和响应：
/// - 记录请求方法、URL、参数
/// - 记录响应状态码、耗时
/// - 自动过滤敏感信息（Token、密码等）
class LoggingInterceptor extends Interceptor {
  LoggingInterceptor({
    required this.logger,
    this.logRequestHeaders = false,
    this.logResponseData = false,
  });
  final LogService logger;
  final bool logRequestHeaders;
  final bool logResponseData;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final startTime = DateTime.now();
    options.extra['request_start_time'] = startTime;

    // 仅在需要详细调试时记录请求头和请求体
    // 正常情况下，请求信息将在响应时一并输出以减少噪音
    if (logRequestHeaders && options.headers.isNotEmpty) {
      final sanitizedHeaders = _sanitizeHeaders(options.headers);
      logger.v('📤 Headers: $sanitizedHeaders', tag: 'HTTP');
    }

    if (logResponseData && options.data != null) {
      final dataStr = options.data.toString();
      if (dataStr.length < 200) {
        logger.v('📤 Body: $dataStr', tag: 'HTTP');
      } else {
        logger.v('📤 Body: ${dataStr.substring(0, 200)}...', tag: 'HTTP');
      }
    }

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    // 计算请求耗时
    final startTime =
        response.requestOptions.extra['request_start_time'] as DateTime?;
    final duration = startTime != null
        ? DateTime.now().difference(startTime).inMilliseconds
        : 0;

    final method = response.requestOptions.method;
    final sanitizedUri = _sanitizeUrl(response.requestOptions.uri);
    final statusCode = response.statusCode ?? 0;
    final dataSize = _getResponseSize(response.data);

    // 从完整 URL 中提取路径部分以精简输出
    final path = _extractPath(sanitizedUri);

    // 单行紧凑格式: 🌐 METHOD | STATUS | DURATIONms | SIZE | PATH
    logger.v(
      '🌐 $method | $statusCode | ${duration}ms | $dataSize | $path',
      tag: 'HTTP',
    );

    // 仅在调试模式且启用详细日志时显示响应数据
    if (logResponseData && response.data != null) {
      final dataStr = response.data.toString();
      if (dataStr.length < 200) {
        logger.v('📥 $dataStr', tag: 'HTTP');
      } else {
        logger.v('📥 ${dataStr.substring(0, 200)}...', tag: 'HTTP');
      }
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // 计算请求耗时
    final startTime =
        err.requestOptions.extra['request_start_time'] as DateTime?;
    final duration = startTime != null
        ? DateTime.now().difference(startTime).inMilliseconds
        : 0;

    final method = err.requestOptions.method;
    final sanitizedUri = _sanitizeUrl(err.requestOptions.uri);
    final statusCode = err.response?.statusCode ?? 'FAIL';
    final path = _extractPath(sanitizedUri);

    // [优化] 屏蔽掉 Windows 恼人的 "重名冲突" 冗余报错日志
    final isNameConflict = err.message?.contains('由于网络上有重名') ?? false;

    if (!isNameConflict) {
      // 单行紧凑错误格式
      logger.e(
        '❌ $method | $statusCode | ${duration}ms | $path',
        tag: 'HTTP',
        error: err.message ?? err.type.toString(),
      );

      // 仅在有响应数据时记录简短错误详情
      if (err.response?.data != null) {
        final errorData = err.response!.data.toString();
        final preview = errorData.length < 150
            ? errorData
            : '${errorData.substring(0, 150)}...';
        logger.e('📥 $preview', tag: 'HTTP');
      }
    }

    handler.next(err);
  }

  /// 移除 URL 中的敏感信息
  String _sanitizeUrl(Uri uri) {
    final sanitizedParams = <String, String>{};

    uri.queryParameters.forEach((key, value) {
      // 过滤敏感参数
      if (_isSensitiveParam(key)) {
        sanitizedParams[key] = '***';
      } else {
        // 截断过长的参数值
        sanitizedParams[key] = value.length > 50
            ? '${value.substring(0, 50)}...'
            : value;
      }
    });

    return uri.replace(queryParameters: sanitizedParams).toString();
  }

  /// 移除 Headers 中的敏感信息
  Map<String, dynamic> _sanitizeHeaders(Map<String, dynamic> headers) {
    final sanitized = <String, dynamic>{};

    headers.forEach((key, value) {
      if (_isSensitiveParam(key)) {
        sanitized[key] = '***';
      } else {
        sanitized[key] = value;
      }
    });

    return sanitized;
  }

  /// 判断是否为敏感参数
  bool _isSensitiveParam(String key) {
    final lowerKey = key.toLowerCase();
    return lowerKey.contains('key') ||
        lowerKey.contains('token') ||
        lowerKey.contains('password') ||
        lowerKey.contains('secret') ||
        lowerKey.contains('auth');
  }

  /// 获取响应数据大小
  String _getResponseSize(dynamic data) {
    if (data == null) return '0B';

    final str = data.toString();
    final bytes = str.length;

    if (bytes < 1024) {
      return '${bytes}B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    }
  }

  /// 从完整 URL 中提取路径部分（用于精简日志输出）
  String _extractPath(String fullUrl) {
    try {
      final uri = Uri.parse(fullUrl);
      var path = uri.path;

      // 如果有查询参数，显示数量而不是详细内容
      if (uri.queryParameters.isNotEmpty) {
        path += '?{${uri.queryParameters.length} params}';
      }

      return path.isEmpty ? '/' : path;
    } catch (_) {
      // 解析失败则返回原始 URL（截断）
      return fullUrl.length > 60 ? '${fullUrl.substring(0, 60)}...' : fullUrl;
    }
  }
}
