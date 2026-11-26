import 'package:dio/dio.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:xremby/core/error/error_tracker.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 错误拦截器
///
/// 负责统一处理 HTTP 错误：
/// - 记录错误详情
/// - 上报严重错误到 Sentry
/// - 添加面包屑用于调试
/// - 错误分类和转换
class ErrorInterceptor extends Interceptor {
  ErrorInterceptor({required this.logger});
  final LogService logger;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    final url = err.requestOptions.uri.toString();
    final sanitizedUrl = _sanitizeUrl(url);
    final method = err.requestOptions.method;

    // 1. 添加面包屑（脱敏后再记录，防止泄露 Token / api_key）
    ErrorTracker.addBreadcrumb(
      message: 'HTTP Error: $statusCode $method $sanitizedUrl',
      category: 'http',
      level: _getSentryLevel(statusCode),
      data: {
        'method': method,
        'url': sanitizedUrl,
        'status_code': statusCode,
        'error_type': err.type.toString(),
      },
    );

    // [优化] 屏蔽掉 Windows 恼人的 "重名冲突" 冗余报错日志
    final isNameConflict = err.message?.contains('由于网络上有重名') ?? false;

    if (!isNameConflict) {
      // 2. 记录到日志
      logger.e(_getErrorMessage(err), tag: 'NetworkError', error: err);

      // 3. 上报严重错误到 Sentry
      if (_shouldReportError(err)) {
        ErrorTracker.captureException(
          err,
          err.stackTrace,
          tag: 'NetworkError',
          extra: {
            'url': sanitizedUrl,
            'method': method,
            'status_code': statusCode,
            'error_type': err.type.toString(),
            'response_data': _sanitizeResponseData(err.response?.data),
          },
        );
      }
    }

    handler.next(err);
  }

  /// 判断是否应该上报错误到 Sentry
  bool _shouldReportError(DioException err) {
    final statusCode = err.response?.statusCode;

    // 不上报的情况：
    // 1. 客户端错误（4xx）- 通常是用户输入或配置问题
    if (statusCode != null && statusCode >= 400 && statusCode < 500) {
      // 但 401/403 可能表示配置问题，应该上报
      if (statusCode == 401 || statusCode == 403) {
        return true;
      }
      return false;
    }

    // 2. 取消的请求
    if (err.type == DioExceptionType.cancel) {
      return false;
    }

    // 上报的情况：
    // 1. 服务器错误（5xx）
    // 2. 网络错误（连接超时、DNS 解析失败等）
    // 3. 其他未知错误
    return true;
  }

  /// 获取错误消息
  String _getErrorMessage(DioException err) {
    final statusCode = err.response?.statusCode;
    final url = err.requestOptions.uri.path;

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timeout: $url';
      case DioExceptionType.sendTimeout:
        return 'Send timeout: $url';
      case DioExceptionType.receiveTimeout:
        return 'Receive timeout: $url';
      case DioExceptionType.badCertificate:
        return 'SSL certificate error: $url';
      case DioExceptionType.badResponse:
        return 'Bad response ($statusCode): $url';
      case DioExceptionType.cancel:
        return 'Request cancelled: $url';
      case DioExceptionType.connectionError:
        return 'Connection error: $url';
      case DioExceptionType.unknown:
        return 'Unknown error: $url - ${err.message}';
      case DioExceptionType.transformTimeout:
        return 'Transform timeout: $url';
    }
  }

  /// 获取 Sentry 日志级别
  SentryLevel _getSentryLevel(int? statusCode) {
    if (statusCode == null) return SentryLevel.error;

    if (statusCode >= 500) {
      return SentryLevel.error;
    } else if (statusCode >= 400) {
      return SentryLevel.warning;
    } else {
      return SentryLevel.info;
    }
  }

  /// 移除 URL 中的敏感信息
  String _sanitizeUrl(String url) => LogService.sanitize(url);

  /// 移除响应数据中的敏感信息
  String? _sanitizeResponseData(dynamic data) {
    if (data == null) return null;

    final str = LogService.sanitize(data.toString());

    // 限制长度
    if (str.length > 1000) {
      return '${str.substring(0, 1000)}... (truncated)';
    }

    return str;
  }
}
