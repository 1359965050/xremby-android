import 'package:flutter/material.dart';
import 'package:xremby/shared/components/fallback_error_widget.dart';

/// 错误边界 Widget
///
/// 用于包装可能出错的子 widget，捕获构建异常并显示 fallback UI。
///
/// 使用示例：
/// ```dart
/// ErrorBoundary(
///   onError: (error, stackTrace) => LogService().e('Widget错误', error: error),
///   child: SomeRiskyWidget(),
/// )
/// ```
class ErrorBoundary extends StatefulWidget {
  const ErrorBoundary({
    required this.child,
    this.fallbackBuilder,
    this.onError,
    super.key,
  });

  /// 子 widget
  final Widget child;

  /// 自定义 fallback UI 构建器
  final Widget Function(Object error, VoidCallback retry)? fallbackBuilder;

  /// 错误回调（用于日志记录等）
  final void Function(Object error, StackTrace? stackTrace)? onError;

  @override
  State<ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<ErrorBoundary> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    _error = null;
  }

  void _handleRetry() {
    setState(() {
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      // 显示 fallback UI
      if (widget.fallbackBuilder != null) {
        return widget.fallbackBuilder!(_error!, _handleRetry);
      }
      return FallbackErrorWidget(error: _error!, onRetry: _handleRetry);
    }

    // 使用 Builder 捕获子 widget 的构建错误
    return Builder(
      builder: (context) {
        try {
          return widget.child;
        } catch (error, stackTrace) {
          // 延迟到下一帧更新状态，避免在 build 中调用 setState
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.onError?.call(error, stackTrace);
              setState(() {
                _error = error;
              });
            }
          });
          // 返回临时的 fallback
          return FallbackErrorWidget(error: error, onRetry: _handleRetry);
        }
      },
    );
  }
}

/// 用于子 widget 主动报告错误的 mixin
///
/// 使用示例：
/// ```dart
/// class MyWidget extends StatefulWidget with ErrorBoundaryReporter {
///   void someMethod() {
///     try {
///       // risky operation
///     } catch (e, s) {
///       reportError(context, e, s);
///     }
///   }
/// }
/// ```
mixin ErrorBoundaryReporter {
  /// 向最近的 ErrorBoundary 报告错误
  void reportError(BuildContext context, Object error, StackTrace? stackTrace) {
    // 查找祖先 ErrorBoundary 并通知
    final errorBoundary = context
        .findAncestorStateOfType<_ErrorBoundaryState>();
    if (errorBoundary != null && errorBoundary.mounted) {
      errorBoundary.widget.onError?.call(error, stackTrace);
    }
  }
}
