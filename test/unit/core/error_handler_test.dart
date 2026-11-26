import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/core/error/error_handler.dart';
import 'package:xremby/core/error/exceptions.dart';

void main() {
  group('UserFriendlyError', () {
    test('网络异常返回友好消息', () {
      const error = SocketException('Connection failed');
      final message = UserFriendlyError.getMessage(error);

      expect(message, '网络连接失败，请检查网络设置');
    });

    test('超时异常返回友好消息', () {
      final error = TimeoutException('Timeout');
      final message = UserFriendlyError.getMessage(error);

      expect(message, '请求超时，请稍后重试');
    });

    test('格式异常返回友好消息', () {
      const error = FormatException('Invalid format');
      final message = UserFriendlyError.getMessage(error);

      expect(message, '数据格式错误，请稍后重试');
    });

    test('认证异常返回友好消息', () {
      final error = AuthException('Invalid credentials');
      final message = UserFriendlyError.getMessage(error);

      expect(message, contains('认证失败'));
    });

    test('服务器异常返回友好消息', () {
      final error = ServerException('Server error', statusCode: 500);
      final message = UserFriendlyError.getMessage(error);

      expect(message, contains('服务器错误'));
      expect(message, contains('500'));
    });

    test('getDetailedMessage 包含堆栈跟踪', () {
      final error = Exception('Test error');
      final stackTrace = StackTrace.current;
      final detailedMessage = UserFriendlyError.getDetailedMessage(
        error,
        stackTrace: stackTrace,
      );

      expect(detailedMessage, contains('错误类型'));
      expect(detailedMessage, contains('错误消息'));
      expect(detailedMessage, contains('堆栈跟踪'));
    });
  });
}
