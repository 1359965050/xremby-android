import 'dart:async';
import 'package:xremby/shared/utils/logger.dart';

/// Stream 订阅管理器
///
/// 统一管理 StreamSubscription，确保正确取消订阅，防止内存泄漏
class SubscriptionManager {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;

  /// 添加订阅
  void add(StreamSubscription<dynamic> subscription) {
    if (_disposed) {
      LogService().w(
        'SubscriptionManager 已释放，无法添加新订阅',
        tag: 'SubscriptionManager',
      );
      subscription.cancel();
      return;
    }

    _subscriptions.add(subscription);
  }

  /// 取消所有订阅
  Future<void> cancelAll() async {
    final futures = <Future<void>>[];

    for (final sub in _subscriptions) {
      futures.add(sub.cancel());
    }

    await Future.wait(futures);
    _subscriptions.clear();
  }

  /// 释放资源
  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;
    await cancelAll();
  }

  /// 订阅数量
  int get count => _subscriptions.length;

  /// 是否已释放
  bool get isDisposed => _disposed;
}

/// SubscriptionManager Mixin
///
/// 为类提供订阅管理能力
///
/// 使用示例:
/// ```dart
/// class MyController with SubscriptionManagerMixin {
///   void init() {
///     addSubscription(stream.listen(...));
///   }
///
///   @override
///   void dispose() {
///     disposeSubscriptions();
///     super.dispose();
///   }
/// }
/// ```
mixin SubscriptionManagerMixin {
  final SubscriptionManager _subManager = SubscriptionManager();

  /// 添加订阅
  void addSubscription(StreamSubscription<dynamic> subscription) {
    _subManager.add(subscription);
  }

  /// 取消所有订阅
  Future<void> cancelAllSubscriptions() async {
    await _subManager.cancelAll();
  }

  /// 释放订阅管理器
  Future<void> disposeSubscriptions() async {
    await _subManager.dispose();
  }

  /// 获取订阅数量
  int get subscriptionCount => _subManager.count;

  /// 订阅管理器是否已释放
  bool get subscriptionsDisposed => _subManager.isDisposed;
}

/// 批量订阅辅助类
///
/// 简化多个订阅的管理
class SubscriptionBatch {
  static Future<void> cancelAll(
    List<StreamSubscription<dynamic>?> subscriptions,
  ) async {
    final futures = <Future<void>>[];

    for (final sub in subscriptions) {
      if (sub != null) {
        futures.add(sub.cancel());
      }
    }

    await Future.wait(futures);
  }
}
