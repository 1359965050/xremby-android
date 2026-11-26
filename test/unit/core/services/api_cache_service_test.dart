import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/core/services/api_cache_service.dart';

void main() {
  late ApiCacheService cacheService;

  setUp(() {
    cacheService = ApiCacheService();
    cacheService.clear(); // 确保每个测试开始前缓存是空的
  });

  group('ApiCacheService', () {
    test('应该能设置和获取缓存数据', () {
      // 安排
      const key = 'test_key';
      const data = {'name': 'test', 'value': 123};

      // 执行
      cacheService.set(key, data);
      final result = cacheService.get<Map<String, dynamic>>(key);

      // 验证
      expect(result, isNotNull);
      expect(result!['name'], equals('test'));
      expect(result['value'], equals(123));
    });

    test('获取不存在的缓存应返回 null', () {
      final result = cacheService.get<String>('non_existent_key');
      expect(result, isNull);
    });

    test('应该能使指定键的缓存失效', () {
      // 安排
      const key = 'to_invalidate';
      cacheService.set(key, 'some_data');
      expect(cacheService.get<String>(key), isNotNull);

      // 执行
      cacheService.invalidate(key);

      // 验证
      expect(cacheService.get<String>(key), isNull);
    });

    test('应该能按前缀使缓存批量失效', () {
      // 安排
      cacheService.set('/api/users/1', 'user1');
      cacheService.set('/api/users/2', 'user2');
      cacheService.set('/api/items/1', 'item1');

      // 执行
      cacheService.invalidateByPrefix('/api/users');

      // 验证
      expect(cacheService.get<String>('/api/users/1'), isNull);
      expect(cacheService.get<String>('/api/users/2'), isNull);
      expect(cacheService.get<String>('/api/items/1'), isNotNull);
    });

    test('应该能清除所有缓存', () {
      // 安排
      cacheService.set('key1', 'value1');
      cacheService.set('key2', 'value2');
      expect(cacheService.stats.totalCount, equals(2));

      // 执行
      cacheService.clear();

      // 验证
      expect(cacheService.stats.totalCount, equals(0));
    });

    test('generateKey 应该正确生成缓存键', () {
      // 无参数
      expect(cacheService.generateKey('/api/users'), equals('/api/users'));

      // 有参数
      final keyWithParams = cacheService.generateKey('/api/users', {
        'page': 1,
        'limit': 10,
      });
      expect(keyWithParams, contains('/api/users'));
      expect(keyWithParams, contains('page'));
      expect(keyWithParams, contains('limit'));
    });

    test('getOrFetch 应该在缓存命中时返回缓存数据', () async {
      // 安排
      const key = 'cached_data';
      const cachedValue = 'from_cache';
      cacheService.set(key, cachedValue);

      var fetchCalled = false;

      // 执行
      final result = await cacheService.getOrFetch<String>(key, () async {
        fetchCalled = true;
        return 'from_fetch';
      });

      // 验证
      expect(result, equals(cachedValue));
      expect(fetchCalled, isFalse);
    });

    test('getOrFetch 应该在缓存未命中时调用 fetch', () async {
      // 安排
      const key = 'not_cached';
      var fetchCalled = false;

      // 执行
      final result = await cacheService.getOrFetch<String>(key, () async {
        fetchCalled = true;
        return 'fetched_data';
      });

      // 验证
      expect(result, equals('fetched_data'));
      expect(fetchCalled, isTrue);

      // 验证数据已被缓存
      expect(cacheService.get<String>(key), equals('fetched_data'));
    });

    test('stats 应该返回正确的缓存统计', () {
      // 安排
      cacheService.set('key1', 'value1');
      cacheService.set('key2', 'value2');

      // 执行
      final stats = cacheService.stats;

      // 验证
      expect(stats.totalCount, equals(2));
      expect(stats.validCount, equals(2));
      expect(stats.expiredCount, equals(0));
    });
  });
}
