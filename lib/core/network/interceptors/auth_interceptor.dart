import 'package:dio/dio.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 认证拦截器
///
/// 负责在请求中自动注入认证信息：
/// - 自动添加 Emby Token
/// - 处理 Token 过期自动刷新（如果支持）
/// - 统一添加必要的 Headers
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.authService,
    required this.logger,
  });

  final Dio dio;
  final AuthService authService;
  final LogService logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    try {
      // [加固修复] 显式设置 Host 头部，防止 Windows 底层对 IP 地址进行错误的 NetBIOS 名称联想
      final uri = options.uri;
      options.headers['Host'] = uri.port == 80 || uri.port == 443 
          ? uri.host 
          : '${uri.host}:${uri.port}';

      // [核心修复] 路径敏感性检查...
      // 避免将 Emby 凭据发送给 AList、弹幕服务器等第三方 IP，防止触发 Windows 身份冲突
      final bool isEmbyRequest = !options.path.startsWith('http') || 
                               (authService.baseUrl != null && options.path.startsWith(authService.baseUrl!));

      if (!isEmbyRequest) {
        // 对于非 Emby 请求，仅设置基础 User-Agent 伪装
        options.headers['User-Agent'] =
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
        options.headers['Accept'] = '*/*';
        // 关键：非 Emby 请求不要注入 api_key 或 Token
        return handler.next(options);
      }

      // 1. 自动注入 Token (仅限 Emby 请求)
      final token = authService.accessToken;
      if (token != null && token.isNotEmpty) {
        if (!options.queryParameters.containsKey('api_key')) {
          options.queryParameters = {
            ...options.queryParameters,
            'api_key': token,
          };
        }
        options.headers['X-Emby-Token'] = token;
      }

      // 2. 添加必要的 Headers (伪装为 Emby Web 4.8.1.0)
      options.headers['User-Agent'] =
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
      options.headers['Accept'] = 'application/json';
      options.headers['X-Emby-Authorization'] = authService.authHeader;

      // 3. 添加设备信息
      final deviceId = authService.deviceId;
      if (deviceId != null) {
        options.headers['X-Emby-Device-Id'] = deviceId;
        options.headers['X-Emby-Client'] = 'Xremby';
        options.headers['X-Emby-Device-Name'] = authService.deviceName;
        options.headers['X-Emby-Client-Version'] = authService.appVersion;
      }

      logger.v(
        'Auth headers added for Emby API: ${options.method} ${options.path}',
        tag: 'AuthInterceptor',
      );
    } catch (e) {
      logger.w('Failed to add auth headers', tag: 'AuthInterceptor', error: e);
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // 处理认证错误（401 Unauthorized）
    if (err.response?.statusCode == 401) {
      logger.w(
        '401 Unauthorized - Token may be expired',
        tag: 'AuthInterceptor',
      );

      try {
        // 尝试刷新 Token（如果 AuthService 支持）
        final hasRefreshMethod = authService.hasRefreshCapability;

        if (hasRefreshMethod) {
          logger.i('Attempting to refresh token...', tag: 'AuthInterceptor');

          final refreshed = await authService.refreshToken();

          if (refreshed) {
            // Token 刷新成功，重试原请求
            logger.i(
              'Token refreshed, retrying request',
              tag: 'AuthInterceptor',
            );

            final options = err.requestOptions;

            // 更新 Token
            final newToken = authService.accessToken;
            if (newToken != null) {
              options.queryParameters = {
                ...options.queryParameters,
                'api_key': newToken,
              };
              options.headers['X-Emby-Token'] = newToken;
            }

            try {
              // 重试请求，复用主 Dio 实例的连接池
              final response = await dio.fetch<dynamic>(options);
              return handler.resolve(response);
            } catch (e) {
              logger.e(
                'Failed to retry request after token refresh',
                tag: 'AuthInterceptor',
                error: e,
              );
            }
          }
        }

        // Token 刷新失败或不支持刷新，通知用户重新登录
        logger.w('Session expired, notifying user', tag: 'AuthInterceptor');
        authService.notifySessionExpired();
      } catch (e) {
        logger.e(
          'Error handling 401 response',
          tag: 'AuthInterceptor',
          error: e,
        );
      }
    }

    handler.next(err);
  }
}
