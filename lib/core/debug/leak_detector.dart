import 'package:flutter/foundation.dart';

/// 内存泄漏检测器 (仅 Debug 模式)
///
/// 追踪对象的创建和销毁，检测潜在的内存泄漏
class LeakDetector {
  static final Map<String, _ObjectInfo> _objects = {};
  static bool _enabled = false;

  /// 启用泄漏检测
  static void enable() {
    if (kDebugMode) {
      _enabled = true;
      debugPrint('✅ 内存泄漏检测已启用');
    }
  }

  /// 禁用泄漏检测
  static void disable() {
    _enabled = false;
    _objects.clear();
  }

  /// 注册对象
  ///
  /// [obj] 要追踪的对象
  /// [name] 对象标识名称
  static void register(Object obj, String name) {
    if (!kDebugMode || !_enabled) return;

    _objects[name] = _ObjectInfo(
      ref: WeakReference(obj),
      registeredAt: DateTime.now(),
    );

    if (kDebugMode) {
      debugPrint('🔍 LeakDetector: 注册对象 $name');
    }
  }

  /// 取消注册对象
  static void unregister(String name) {
    if (!kDebugMode || !_enabled) return;

    _objects.remove(name);

    if (kDebugMode) {
      debugPrint('✅ LeakDetector: 取消注册 $name');
    }
  }

  /// 检查泄漏
  ///
  /// 返回可能泄漏的对象名称列表
  static List<String> checkLeaks() {
    if (!kDebugMode || !_enabled) return [];

    final leaks = <String>[];
    final now = DateTime.now();

    _objects.forEach((name, info) {
      // 如果对象仍然存活且注册时间超过阈值
      if (info.ref.target != null) {
        final age = now.difference(info.registeredAt);
        if (age.inMinutes > 5) {
          leaks.add('$name (存活 ${age.inMinutes} 分钟)');
        }
      }
    });

    if (leaks.isNotEmpty) {
      debugPrint('⚠️ 检测到可能的内存泄漏:');
      for (final leak in leaks) {
        debugPrint('   - $leak');
      }
    } else {
      debugPrint('✅ 未检测到内存泄漏');
    }

    return leaks;
  }

  /// 打印当前状态
  static void printStatus() {
    if (!kDebugMode || !_enabled) return;

    debugPrint('📊 LeakDetector 状态:');
    debugPrint('   - 追踪对象数: ${_objects.length}');

    int aliveCount = 0;
    _objects.forEach((name, info) {
      if (info.ref.target != null) {
        aliveCount++;
      }
    });

    debugPrint('   - 存活对象数: $aliveCount');
  }

  /// 清除所有记录
  static void clear() {
    _objects.clear();
    debugPrint('🧹 LeakDetector: 已清除所有记录');
  }
}

class _ObjectInfo {

  _ObjectInfo({required this.ref, required this.registeredAt});
  final WeakReference ref;
  final DateTime registeredAt;
}
