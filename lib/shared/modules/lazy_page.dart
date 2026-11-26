import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 懒加载页面组件 - 只在首次访问时构建页面，然后缓存实例
class LazyPage extends StatefulWidget {

  const LazyPage({
    super.key,
    required this.pageBuilder,
    this.cacheKey,
    this.shouldRebuild,
    this.onRebuild,
  });
  final WidgetBuilder pageBuilder;
  final String? cacheKey;
  final bool Function()? shouldRebuild;
  final VoidCallback? onRebuild;

  @override
  State<LazyPage> createState() => _LazyPageState();
}

class _LazyPageState extends State<LazyPage> {
  Widget? _cachedWidget;
  bool _isBuilt = false;
  ThemeManager? _themeManager;

  @override
  void initState() {
    super.initState();
    _themeManager = locator<ThemeManager>();
    // 监听主题变化，清除缓存
    _themeManager!.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    // 取消监听
    _themeManager?.removeListener(_onThemeChanged);
    super.dispose();
  }

  // 主题变化时清除缓存
  void _onThemeChanged() {
    _clearCache();
  }

  // 清除缓存
  void _clearCache() {
    if (mounted) {
      setState(() {
        _cachedWidget = null;
        _isBuilt = false;
      });
    }
    // 调用外部回调
    widget.onRebuild?.call();
  }

  @override
  Widget build(BuildContext context) {
    // 检查是否需要重建
    if (_isBuilt && _cachedWidget != null) {
      // 如果提供了shouldRebuild回调，检查是否需要重建
      if (widget.shouldRebuild?.call() ?? false) {
        _clearCache();
      } else {
        return _cachedWidget!;
      }
    }

    // 如果是首次构建或需要重建，构建并缓存页面
    _cachedWidget = widget.pageBuilder(context);
    _isBuilt = true;
    return _cachedWidget!;
  }
}

/// 懒加载页面构建器 - 用于构建页面集合
class LazyPageBuilder {
  static final Map<String, Widget> _cache = {};
  static final Set<String> _preloadedPages = {};
  static ThemeManager? _themeManager;

  // 静态初始化
  static void _init() {
    if (_themeManager == null) {
      _themeManager = locator<ThemeManager>();
      // 监听主题变化，清除所有缓存
      _themeManager!.addListener(clearCache);
    }
  }

  /// 清空缓存（释放内存）
  static void clearCache() {
    _init();
    _cache.clear();
    _preloadedPages.clear();
  }

  /// 获取缓存统计信息
  static Map<String, dynamic> getCacheStats() => {
      'cachedPages': _cache.length,
      'preloadedPages': _preloadedPages.length,
      'cacheKeys': _cache.keys.toList(),
    };
}
