import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:xremby/core/network/interceptors/auth_interceptor.dart';
import 'package:xremby/core/network/interceptors/error_interceptor.dart';
import 'package:xremby/core/network/interceptors/logging_interceptor.dart';
import 'package:xremby/core/network/interceptors/retry_interceptor.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/shared/utils/logger.dart';

import 'interceptors_test.mocks.dart';

@GenerateMocks([
  AuthService,
  LogService,
  RequestInterceptorHandler,
  ResponseInterceptorHandler,
  ErrorInterceptorHandler,
])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuthService;
  late MockLogService mockLogger;
  late Dio dio;

  setUp(() {
    mockAuthService = MockAuthService();
    mockLogger = MockLogService();
    dio = Dio(BaseOptions(baseUrl: 'https://emby.example.com'));

    when(mockAuthService.baseUrl).thenReturn('https://emby.example.com');
    when(mockAuthService.accessToken).thenReturn('test_access_token');
  });

  group('AuthInterceptor - Token 注入与鉴权测试', () {
    late AuthInterceptor interceptor;

    setUp(() {
      interceptor = AuthInterceptor(
        dio: dio,
        authService: mockAuthService,
        logger: mockLogger,
      );
    });

    test('应该在 Emby API 请求中注入 X-Emby-Token 与 api_key', () {
      final options = RequestOptions(
        baseUrl: 'https://emby.example.com',
        path: '/Users/1/Items',
      );
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);

      expect(options.headers['X-Emby-Token'], equals('test_access_token'));
      expect(options.queryParameters['api_key'], equals('test_access_token'));
      expect(options.headers['Host'], equals('emby.example.com'));
      verify(handler.next(options)).called(1);
    });

    test('第三方直链/外部请求不应注入 Emby 敏感 Token', () {
      final options = RequestOptions(
        baseUrl: 'https://emby.example.com',
        path: 'http://alist.external.com/video.mp4',
      );
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);

      expect(options.headers['X-Emby-Token'], isNull);
      expect(options.queryParameters.containsKey('api_key'), isFalse);
      verify(handler.next(options)).called(1);
    });
  });

  group('LoggingInterceptor - 日志记录与脱敏测试', () {
    late LoggingInterceptor interceptor;

    setUp(() {
      interceptor = LoggingInterceptor(
        logger: mockLogger,
        logRequestHeaders: true,
      );
    });

    test('onRequest 与 onResponse 应正常流转', () {
      final options = RequestOptions(
        path: '/Items',
        queryParameters: {'api_key': 'secret_key', 'Fields': 'Name'},
      );
      final reqHandler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, reqHandler);
      verify(reqHandler.next(options)).called(1);

      final response = Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
      );
      final resHandler = MockResponseInterceptorHandler();

      interceptor.onResponse(response, resHandler);
      verify(resHandler.next(response)).called(1);
    });
  });

  group('ErrorInterceptor - 错误处理测试', () {
    late ErrorInterceptor interceptor;

    setUp(() {
      interceptor = ErrorInterceptor(logger: mockLogger);
    });

    test('304 Not Modified 响应不应被当做严重错误中断', () {
      final options = RequestOptions(path: '/Items');
      final error = DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 304),
        type: DioExceptionType.badResponse,
      );
      final handler = MockErrorInterceptorHandler();

      interceptor.onError(error, handler);
      verify(handler.next(error)).called(1);
    });
  });

  group('RetryInterceptor - 退避算法与策略测试', () {
    late RetryInterceptor interceptor;

    setUp(() {
      interceptor = RetryInterceptor(
        dio: dio,
        logger: mockLogger,
        baseDelay: const Duration(milliseconds: 100),
        maxDelay: const Duration(seconds: 1),
      );
    });

    test('已取消的请求不应该重试', () {
      final cancelToken = CancelToken();
      cancelToken.cancel('User navigated away');

      final options = RequestOptions(
        path: '/Items',
        cancelToken: cancelToken,
      );
      final error = DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
      );
      final handler = MockErrorInterceptorHandler();

      interceptor.onError(error, handler);
      verify(handler.next(error)).called(1);
    });
  });
}
