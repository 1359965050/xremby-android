import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 重试拦截器
/// 
/// 负责在特定网络错误时进行基于指数退避（Exponential Backoff）与随机抖动（Jitter）的自动重试
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    required this.logger,
    this.maxRetries = 3,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 4),
  });

  final Dio dio;
  final LogService logger;
  final int maxRetries;
  final Duration baseDelay;
  final Duration maxDelay;
  final Random _random = Random();

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // 若请求已被取消，则无需重试
    if (err.requestOptions.cancelToken?.isCancelled == true) {
      return handler.next(err);
    }

    // 检查是否应该重试
    if (_shouldRetry(err) && err.requestOptions.extra['noRetry'] != true) {
      final int retryCount = (err.requestOptions.extra['retryCount'] as int?) ?? 0;

      if (retryCount < maxRetries) {
        final int nextAttempt = retryCount + 1;
        // 增加重试计数
        err.requestOptions.extra['retryCount'] = nextAttempt;

        // [优化] 识别并静默常见的环境级网络异常日志
        final errStr = err.toString();
        final isEnvError = errStr.contains('由于网络上有重名') ||
            errStr.contains('Connection reset by peer') ||
            errStr.contains('connection abort') ||
            errStr.contains('Connection closed before full header');

        // 计算指数退避延迟（带随机抖动）
        final Duration delay = _calculateBackoffDelay(nextAttempt);

        if (isEnvError) {
          // 对于环境导致的重试，使用 v() 级别静默记录，不干扰控制台
          logger.v(
            '🔄 Env-related retry [${err.type}]: ${err.message}, backoff ${delay.inMilliseconds}ms ($nextAttempt/$maxRetries)...',
            tag: 'RetryInterceptor',
          );
        } else {
          logger.w(
            '🔄 Network request failed [${err.type}]: ${err.message}, backoff ${delay.inMilliseconds}ms ($nextAttempt/$maxRetries)...',
            tag: 'RetryInterceptor',
          );
        }

        await Future<void>.delayed(delay);

        // 延迟后再次确认是否已被取消
        if (err.requestOptions.cancelToken?.isCancelled == true) {
          return handler.next(err);
        }

        try {
          // 使用传入的 Dio 实例进行重试，复用连接池
          final response = await dio.fetch<dynamic>(err.requestOptions);
          return handler.resolve(response);
        } catch (e) {
          if (!isEnvError) {
            logger.w('❌ Combined retry failed: ${err.requestOptions.uri}', tag: 'RetryInterceptor', error: e);
          }
        }
      }
    }

    handler.next(err);
  }

  /// 计算基于指数增长与随机抖动的重试延迟
  /// 
  /// 例如 baseDelay = 500ms 时：
  /// - 第 1 次重试: ~500ms (400ms ~ 600ms)
  /// - 第 2 次重试: ~1000ms (800ms ~ 1200ms)
  /// - 第 3 次重试: ~2000ms (1600ms ~ 2400ms)
  Duration _calculateBackoffDelay(int attempt) {
    final int baseMs = baseDelay.inMilliseconds;
    final int expMs = baseMs * (1 << (attempt - 1));
    
    // +/- 20% 抖动 (Jitter) 防止并发请求同时重试引发雪崩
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
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.transformTimeout:
        return false;
    }
  }
}
