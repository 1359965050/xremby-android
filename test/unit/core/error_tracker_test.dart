import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';

import 'package:xremby/core/error/error_tracker.dart';
import 'package:xremby/data/sources/remote/tmdb_api_client.dart';
import 'package:xremby/shared/utils/logger.dart';

// 生成 ErrorTracker 和 LogService 的 Mock 类
@GenerateMocks([LogService])
void main() {
  group('ErrorTracker - 初始化测试', () {
    test('未配置 DSN 时跳过 Sentry 初始化且不生成 .sentry-native 锁文件', () async {
      await ErrorTracker.initialize();
      expect(Directory('.sentry-native').existsSync(), isFalse);
    });

    test('TMDB 客户端默认不应硬编码内置 Key', () {
      final client = TmdbApiClient();
      expect(client.isConfigured, isFalse);
    });
  });

  group('ErrorTracker - 异常捕获测试', () {
    test('captureException 应该接受异常参数', () async {
      final exception = Exception('测试异常');
      final stackTrace = StackTrace.current;

      // 不应该抛出错误
      await ErrorTracker.captureException(exception, stackTrace, tag: 'Test');
    });

    test('captureMessage 应该接受消息参数', () async {
      await ErrorTracker.captureMessage('测试消息', tag: 'Test');
    });
  });

  group('ErrorTracker - 面包屑测试', () {
    test('addBreadcrumb 应该接受面包屑参数', () {
      ErrorTracker.addBreadcrumb(message: '测试面包屑', category: 'test');
    });
  });

  group('ErrorTracker - 用户管理测试', () {
    test('setUser 应该设置用户信息', () async {
      await ErrorTracker.setUser(id: 'test_id', username: 'test_user');
    });

    test('clearUser 应该清除用户信息', () async {
      await ErrorTracker.setUser(id: 'test_id');
      await ErrorTracker.clearUser();
    });
  });
}
