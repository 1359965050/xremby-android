import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/shared/utils/logger.dart';

void main() {
  group('LogService 基础验证', () {
    test('单例性能与基本记录', () {
      final logger = LogService();
      logger.initialize();
      
      // 验证基本方法不报错即可
      logger.d('Test Debug');
      logger.i('Test Info');
      logger.w('Test Warning');
      logger.e('Test Error');
      
      expect(logger, isNotNull);
    });

    test('历史记录功能', () {
      final logger = LogService();
      logger.clear();
      logger.i('History Test');
      expect(logger.historyCount, greaterThan(0));
    });

    test('日志与导出文本应自动脱敏 Token、API Key 与密码', () {
      const rawUrl =
          'https://user:pass123@private.emby.home:8920/Items?api_key=secret_abc&token=tok_xyz';
      final sanitized = LogService.sanitize(
        'GET $rawUrl Authorization: Bearer my_jwt {"Pw":"123456","AccessToken":"t1"}',
      );
      expect(sanitized, isNot(contains('secret_abc')));
      expect(sanitized, isNot(contains('tok_xyz')));
      expect(sanitized, isNot(contains('my_jwt')));
      expect(sanitized, isNot(contains('123456')));
      expect(sanitized, isNot(contains('pass123')));
      expect(sanitized, contains('api_key=***'));
      expect(sanitized, contains('token=***'));

      final maskedHost = LogService.redactUrl(rawUrl, maskHost: true);
      expect(maskedHost, isNot(contains('private.emby.home')));
      expect(maskedHost, contains('https://***:8920/Items'));
      expect(maskedHost, isNot(contains('secret_abc')));

      final logger = LogService();
      logger.clear();
      logger.i('请求失败: $rawUrl');
      final exported = logger.exportToString();
      expect(exported, isNot(contains('secret_abc')));
      expect(exported, isNot(contains('tok_xyz')));
      expect(exported, isNot(contains('pass123')));
    });
  });
}
