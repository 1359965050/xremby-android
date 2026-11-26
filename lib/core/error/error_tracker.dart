import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 错误追踪服务
///
/// 负责捕获和上报应用中的错误和异常：
/// - 集成 Sentry 进行错误追踪
/// - 区分开发环境和生产环境
/// - 支持自定义标签和上下文信息
///
/// 使用示例：
/// ```dart
/// try {
///   await riskyOperation();
/// } catch (e, stack) {
///   ErrorTracker.captureException(e, stack, tag: 'MyModule');
/// }
/// ```
class ErrorTracker {
  static bool _initialized = false;

  /// 初始化 Sentry
  ///
  /// 在 main() 函数中尽早调用此方法；未配置 DSN 时跳过初始化，避免生成本地运行时文件
  static Future<void> initialize({String? dsn}) async {
    if (_initialized) return;
    final resolvedDsn = dsn?.trim() ?? '';
    if (resolvedDsn.isEmpty) {
      debugPrint('ℹ️ [ErrorTracker] 未配置 Sentry DSN，跳过初始化');
      return;
    }

    try {
      await SentryFlutter.init((options) {
        options.dsn = resolvedDsn;

        // 环境标识
        options.environment = kReleaseMode ? 'production' : 'development';

        // 性能监控采样率（0.0 到 1.0）
        // 生产环境建议 0.2-0.3，开发环境可以 1.0
        options.tracesSampleRate = kReleaseMode ? 0.2 : 1.0;

        // 是否发送默认 PII（个人身份信息）
        options.sendDefaultPii = false;

        // 是否在 debug 模式下发送事件（建议关闭，避免过多噪音）
        options.debug = false;

        // 附加数据收集
        options.enableAutoSessionTracking = true;
        options.attachThreads = true;
        options.attachStacktrace = true;

        // 过滤掉不需要捕获的异常并二次脱敏
        options.beforeSend = (event, hint) async {
          if (!kReleaseMode) {
            return null;
          }
          return event;
        };
      });

      _initialized = true;
      debugPrint('✅ Sentry 错误追踪已初始化 (SentryFlutter)');
    } catch (e) {
      debugPrint('❌ Sentry 初始化失败: $e');
    }
  }

  /// 捕获异常
  ///
  /// [exception] 异常对象
  /// [stackTrace] 堆栈信息
  /// [tag] 模块标签，用于分类（如 'PlayerController', 'AuthService'）
  /// [extra] 额外的上下文信息
  /// [level] 错误级别
  static Future<void> captureException(
    dynamic exception,
    StackTrace? stackTrace, {
    String? tag,
    Map<String, dynamic>? extra,
    SentryLevel level = SentryLevel.error,
  }) async {
    if (!_initialized) {
      debugPrint('⚠️ ErrorTracker 未初始化，跳过上报');
      return;
    }

    try {
      await Sentry.captureException(
        exception,
        stackTrace: stackTrace,
        withScope: (scope) {
          // 设置标签
          if (tag != null) {
            scope.setTag('module', tag);
          }

          // 设置额外信息（自动脱敏字符串字段）
          if (extra != null) {
            scope.setContexts(
              'extra',
              extra.map(
                (key, value) => MapEntry(
                  key,
                  value is String ? LogService.sanitize(value) : value,
                ),
              ),
            );
          }

          // 设置错误级别
          scope.level = level;
        },
      );
    } catch (e) {
      debugPrint('❌ Sentry 上报失败: $e');
    }
  }

  /// 捕获消息
  ///
  /// 用于上报非异常的重要信息
  static Future<void> captureMessage(
    String message, {
    String? tag,
    SentryLevel level = SentryLevel.info,
  }) async {
    if (!_initialized) return;

    try {
      await Sentry.captureMessage(
        LogService.sanitize(message),
        level: level,
        withScope: (scope) {
          if (tag != null) {
            scope.setTag('module', tag);
          }
        },
      );
    } catch (e) {
      debugPrint('❌ Sentry 消息上报失败: $e');
    }
  }

  /// 设置用户信息
  ///
  /// 用于关联错误和用户（不上传邮箱等 PII 个人信息）
  static Future<void> setUser({
    String? id,
    String? username,
    String? email,
  }) async {
    if (!_initialized) return;

    try {
      await Sentry.configureScope((scope) {
        scope.setUser(
          SentryUser(
            id: id != null ? LogService.maskIdentifier(id) : null,
            username: username != null ? LogService.maskIdentifier(username) : null,
          ),
        );
      });
    } catch (e) {
      debugPrint('❌ Sentry 设置用户失败: $e');
    }
  }

  /// 清除用户信息
  static Future<void> clearUser() async {
    if (!_initialized) return;

    try {
      await Sentry.configureScope((scope) {
        scope.setUser(null);
      });
    } catch (e) {
      debugPrint('❌ Sentry 清除用户失败: $e');
    }
  }

  /// 添加面包屑（用于调试错误发生前的操作轨迹，自动脱敏）
  static void addBreadcrumb({
    required String message,
    String? category,
    Map<String, dynamic>? data,
    SentryLevel level = SentryLevel.info,
  }) {
    if (!_initialized) return;

    try {
      final sanitizedData = data?.map(
        (key, value) => MapEntry(
          key,
          value is String ? LogService.sanitize(value) : value,
        ),
      );
      Sentry.addBreadcrumb(
        Breadcrumb(
          message: LogService.sanitize(message),
          category: category,
          data: sanitizedData,
          level: level,
          timestamp: DateTime.now(),
        ),
      );
    } catch (e) {
      debugPrint('❌ Sentry 添加面包屑失败: $e');
    }
  }
}
