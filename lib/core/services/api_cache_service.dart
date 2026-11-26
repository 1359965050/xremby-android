import 'dart:async';
import 'dart:convert';

import 'package:xremby/shared/utils/logger.dart';

/// API 响应缓存服务
///
/// 提供内存级别的 API 响应缓存，减少重复请求，提升应用性能。
/// 支持 TTL 过期机制和手动清除。
class ApiCacheService {
  factory ApiCacheService() => _instance;
  ApiCacheService._internal();
  static final ApiCacheService _instance = ApiCacheService._internal();

  final LogService _logger = LogService();

  // 缓存存储: key -> CacheEntry
  final Map<String, _CacheEntry> _cache = {};

  // 默认缓存时间 (5分钟)
  static const Duration _defaultTtl = Duration(minutes: 5);

  // 长期缓存时间 (1小时) - 用于不常变化的数据如媒体库列表
  static const Duration longTtl = Duration(hours: 1);

  // 短期缓存时间 (1分钟) - 用于频繁变化的数据
  static const Duration shortTtl = Duration(minutes: 1);

  /// 获取缓存数据
  ///
  /// 返回缓存的数据，如果不存在或已过期则返回 null
  T? get<T>(String key) {
    final entry = _cache[key];
    if (entry == null) return null;

    if (entry.isExpired) {
      _cache.remove(key);
      _logger.d('缓存过期: $key', tag: 'ApiCache');
      return null;
    }

    _logger.d('缓存命中: $key', tag: 'ApiCache');
    return entry.data as T?;
  }

  /// 设置缓存数据
  ///
  /// [key] 缓存键
  /// [data] 缓存数据
  /// [ttl] 过期时间，默认 5 分钟
  void set<T>(String key, T data, {Duration ttl = _defaultTtl}) {
    _cache[key] = _CacheEntry(data: data, expiresAt: DateTime.now().add(ttl));
    _logger.d('缓存设置: $key (TTL: ${ttl.inSeconds}s)', tag: 'ApiCache');
  }

  /// 获取或设置缓存
  ///
  /// 如果缓存存在且未过期，返回缓存值；
  /// 否则调用 [fetch] 获取新数据并缓存。
  Future<T> getOrFetch<T>(
    String key,
    Future<T> Function() fetch, {
    Duration ttl = _defaultTtl,
  }) async {
    // 尝试从缓存获取
    final cached = get<T>(key);
    if (cached != null) {
      return cached;
    }

    // 缓存未命中，获取新数据
    _logger.d('缓存未命中，获取新数据: $key', tag: 'ApiCache');
    final data = await fetch();
    set(key, data, ttl: ttl);
    return data;
  }

  /// 生成缓存键
  ///
  /// 根据 API 路径和参数生成唯一的缓存键
  String generateKey(String path, [Map<String, dynamic>? params]) {
    if (params == null || params.isEmpty) {
      return path;
    }

    final sortedParams = Map.fromEntries(
      params.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
    final paramsString = jsonEncode(sortedParams);
    return '$path:$paramsString';
  }

  /// 使指定键的缓存失效
  void invalidate(String key) {
    if (_cache.remove(key) != null) {
      _logger.d('缓存失效: $key', tag: 'ApiCache');
    }
  }

  /// 使匹配前缀的所有缓存失效
  ///
  /// 适用于某个 API 相关的数据更新后，清除所有相关缓存
  void invalidateByPrefix(String prefix) {
    final keysToRemove = _cache.keys
        .where((key) => key.startsWith(prefix))
        .toList();
    keysToRemove.forEach(_cache.remove);
    if (keysToRemove.isNotEmpty) {
      _logger.d(
        '批量缓存失效: ${keysToRemove.length} 条 (前缀: $prefix)',
        tag: 'ApiCache',
      );
    }
  }

  /// 清除所有缓存
  void clear() {
    final count = _cache.length;
    _cache.clear();
    _logger.i('清除所有缓存: $count 条', tag: 'ApiCache');
  }

  /// 清除所有过期缓存
  void clearExpired() {
    final now = DateTime.now();
    final expiredKeys = _cache.entries
        .where((e) => e.value.expiresAt.isBefore(now))
        .map((e) => e.key)
        .toList();

    expiredKeys.forEach(_cache.remove);

    if (expiredKeys.isNotEmpty) {
      _logger.d('清除过期缓存: ${expiredKeys.length} 条', tag: 'ApiCache');
    }
  }

  /// 获取缓存统计信息
  CacheStats get stats {
    final now = DateTime.now();
    final validCount = _cache.values
        .where((e) => e.expiresAt.isAfter(now))
        .length;
    final expiredCount = _cache.length - validCount;

    return CacheStats(
      totalCount: _cache.length,
      validCount: validCount,
      expiredCount: expiredCount,
    );
  }
}

/// 缓存条目
class _CacheEntry {
  _CacheEntry({required this.data, required this.expiresAt});

  final dynamic data;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

/// 缓存统计信息
class CacheStats {
  const CacheStats({
    required this.totalCount,
    required this.validCount,
    required this.expiredCount,
  });

  final int totalCount;
  final int validCount;
  final int expiredCount;

  @override
  String toString() =>
      'CacheStats(total: $totalCount, valid: $validCount, expired: $expiredCount)';
}
