import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:xremby/core/network/dio_client.dart';
import 'package:xremby/core/network/interceptors/api_cache_interceptor.dart';
import 'package:xremby/core/network/interceptors/auth_interceptor.dart';
import 'package:xremby/core/network/interceptors/error_interceptor.dart';
import 'package:xremby/core/network/interceptors/logging_interceptor.dart';
import 'package:xremby/core/network/interceptors/navigation_interceptor.dart';
import 'package:xremby/core/network/interceptors/retry_interceptor.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/shared/utils/logger.dart';

import 'dio_client_test.mocks.dart';

@GenerateMocks([AuthService, LogService])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DioClient dioClient;
  late MockAuthService mockAuthService;
  late MockLogService mockLogger;
  late AppDatabase database;

  setUp(() {
    mockAuthService = MockAuthService();
    mockLogger = MockLogService();
    database = AppDatabase.forTesting(NativeDatabase.memory());

    when(mockAuthService.baseUrl).thenReturn('https://test.example.com');
    when(mockAuthService.accessToken).thenReturn('test_token');

    dioClient = DioClient(
      authService: mockAuthService,
      database: database,
      logger: mockLogger,
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('DioClient - 初始化测试', () {
    test('应该成功创建 DioClient 实例', () {
      expect(dioClient, isNotNull);
      expect(dioClient.dio, isNotNull);
      expect(dioClient.dio.options.baseUrl, equals('https://test.example.com'));
    });

    test('应该配置正确的超时时间', () {
      expect(dioClient.dio.options.connectTimeout, equals(const Duration(seconds: 60)));
      expect(dioClient.dio.options.receiveTimeout, equals(const Duration(seconds: 60)));
      expect(dioClient.dio.options.sendTimeout, equals(const Duration(seconds: 60)));
    });

    test('应该包含默认 Header 特征', () {
      final headers = dioClient.dio.options.headers;
      expect(headers['User-Agent'], contains('Xremby'));
      expect(headers['Accept'], equals('application/json'));
      expect(headers['Connection'], equals('close'));
    });

    test('应该注册所有核心拦截器', () {
      final interceptors = dioClient.dio.interceptors;
      expect(interceptors.any((i) => i is NavigationInterceptor), isTrue);
      expect(interceptors.any((i) => i is RetryInterceptor), isTrue);
      expect(interceptors.any((i) => i is ApiCacheInterceptor), isTrue);
      expect(interceptors.any((i) => i is AuthInterceptor), isTrue);
      expect(interceptors.any((i) => i is ErrorInterceptor), isTrue);
      expect(interceptors.any((i) => i is LoggingInterceptor), isTrue);
    });
  });

  group('DioClient - BaseUrl 与重置测试', () {
    test('updateBaseUrl() 应该正确更新 BaseUrl', () {
      dioClient.updateBaseUrl('https://new.server.com:8096');
      expect(dioClient.dio.options.baseUrl, equals('https://new.server.com:8096'));
    });

    test('reset() 应该重新初始化拦截器链', () {
      dioClient.reset();
      final interceptors = dioClient.dio.interceptors;
      expect(interceptors.any((i) => i is NavigationInterceptor), isTrue);
      expect(interceptors.any((i) => i is RetryInterceptor), isTrue);
      expect(interceptors.any((i) => i is ApiCacheInterceptor), isTrue);
      expect(interceptors.any((i) => i is AuthInterceptor), isTrue);
      expect(interceptors.any((i) => i is ErrorInterceptor), isTrue);
      expect(interceptors.any((i) => i is LoggingInterceptor), isTrue);
    });
  });
}
