import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/error/exceptions.dart';
import 'package:xremby/core/services/secure_storage_service.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/shared/utils/logger.dart';

class AuthService {
  // 不再使用单例模式，而是通过 GetIt 管理单例
  AuthService();

  final _secureStorage = SecureStorageService.instance;

  final ValueNotifier<bool> isLoggedIn = ValueNotifier(false);

  final StreamController<void> _sessionExpiredController =
      StreamController.broadcast();
  Stream<void> get sessionExpiredStream => _sessionExpiredController.stream;

  String? _baseUrl;
  String? _accessToken;
  String? _userId;
  String? _userName;
  String? _sessionId;
  String? _authHeader;
  String? _deviceId;
  String? _deviceName;

  Dio? _dio;

  bool _isProcessingSessionExpired = false;

  Completer<bool>? _initCompleter;


  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;

  String appVersion = '1.0.0';

  // Getters
  String? get baseUrl => _baseUrl;
  String? get accessToken => _accessToken;
  String? get userId => _userId;
  String? get userName => _userName;
  String? get sessionId => _sessionId;
  String? get deviceId => _deviceId;
  String? get deviceName => _deviceName;

  /// [多服务器] 将一个 ServerProfile 的凭据应用到当前 AuthService
  void applyServerProfile(ServerProfile profile) {
    _baseUrl = profile.baseUrl;
    _accessToken = profile.accessToken;
    _userId = profile.userId;
    _userName = profile.userName;
    _sessionId = profile.sessionId;
    _isAdmin = profile.isAdmin;
    isLoggedIn.value = true;

    debugPrint(
      '✅ [AuthService] 已应用服务器配置: ${profile.name} (${LogService.redactUrl(profile.baseUrl, maskHost: true)})',
    );
  }

  /// [多服务器] 根据当前内部状态构建一个 ServerProfile
  ServerProfile buildServerProfile({
    required String id,
    required String name,
  }) => ServerProfile(
        id: id,
        name: name,
        baseUrl: _baseUrl ?? '',
        userId: _userId ?? '',
        userName: _userName ?? '',
        accessToken: _accessToken ?? '',
        sessionId: _sessionId,
        isAdmin: _isAdmin,
        lastUsed: DateTime.now(),
      );

  String get sessionIdentifier => _sessionId ?? _userId ?? '';

  Future<String?> createSession() async {
    if (_accessToken == null || _userId == null) {
      debugPrint('❌ 无法创建会话：缺少accessToken或userId');
      return null;
    }

    try {
      final apiUrl = '$_baseUrl/Sessions/Capabilities';
      final response = await _dio!.post<dynamic>(
        apiUrl,
        options: Options(
          headers: {
            'X-Emby-Authorization':
                'MediaBrowser Client="xremby", Device="$_deviceName", DeviceId="$_deviceId", Version="1.0.0", Token="$_accessToken"',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'IconUrl': '',
          'PlayableMediaTypes': ['Video', 'Audio', 'Photo'],
          'SupportedCommands': [
            'MoveUp',
            'MoveDown',
            'MoveLeft',
            'MoveRight',
            'Select',
            'Back',
            'ToggleOsd',
            'ToggleContextMenu',
            'Select',
            'GoHome',
            'GoToSettings',
            'VolumeUp',
            'VolumeDown',
            'Mute',
            'Unmute',
            'ToggleMute',
            'SetVolume',
            'SetAudioStreamIndex',
            'SetSubtitleStreamIndex',
            'DisplayContent',
            'GoToSearch',
            'DisplayMessage',
            'SetRepeatMode',
          ],
          'SupportedMediaProtocols': ['Http', 'Hls'],
          'VideoPreviewToMs': 30000,
        },
      );

      if (response.statusCode == 204) {
        debugPrint('✅ 会话激活成功');
        // 如果当前有sessionId且不为空，直接返回
        if (_sessionId != null && _sessionId!.isNotEmpty) {
          return _sessionId;
        }

        // 如果没有sessionId，尝试从已存在的会话中获取一个
        final sessionsResponse = await _dio!.get<dynamic>(
          '$_baseUrl/Sessions',
          options: Options(
            headers: {
              'X-Emby-Authorization':
                  'MediaBrowser Client="xremby", Device="$_deviceName", DeviceId="$_deviceId", Version="1.0.0", Token="$_accessToken"',
            },
          ),
        );

        if (sessionsResponse.statusCode == 200 &&
            sessionsResponse.data != null) {
          final sessions = sessionsResponse.data as List;
          // 查找当前用户和设备的会话
          final currentSession = sessions.firstWhere(
            (session) =>
                session['UserId'] == _userId &&
                session['DeviceId'] == _deviceId,
            orElse: () => null,
          );

          if (currentSession != null && currentSession['Id'] != null) {
            final newSessionId = currentSession['Id'] as String?;
            debugPrint('✅ 获取到现有会话: $newSessionId');
            _sessionId = newSessionId;
            await _secureStorage.saveSessionId(_sessionId!);
            return newSessionId;
          }
        }

        debugPrint('⚠️ 未找到匹配的会话，将使用设备ID作为临时会话标识符');
        _sessionId = _deviceId;
        await _secureStorage.saveSessionId(_sessionId!);
        return _sessionId;
      }

      debugPrint('❌ 会话创建失败: 响应状态码 ${response.statusCode}');
      // 如果失败，回退到使用设备ID作为会话标识符
      _sessionId = _deviceId;
      await _secureStorage.saveSessionId(_sessionId!);
      return _sessionId;
    } catch (e) {
      debugPrint('❌ 会话创建异常: $e');
      // 异常情况下也使用设备ID作为会话标识符
      _sessionId = _deviceId;
      await _secureStorage.saveSessionId(_sessionId!);
      return _sessionId;
    }
  }

  Future<bool> isSessionValid() async {
    if (_sessionId == null || _sessionId!.isEmpty || _accessToken == null) {
      debugPrint('⚠️ SessionId或AccessToken为空，会话无效');
      return false;
    }

    try {
      // 首先验证令牌是否有效
      final tokenApiUrl = '$_baseUrl/System/Info';
      final tokenResponse = await _dio!.get<dynamic>(
        tokenApiUrl,
        options: Options(
          headers: {
            'X-Emby-Authorization':
                'MediaBrowser Client="xremby", Device="$_deviceName", DeviceId="$_deviceId", Version="1.0.0", Token="$_accessToken"',
          },
        ),
      );

      // 如果令牌有效，再验证会话
      if (tokenResponse.statusCode == 200) {
        final sessionApiUrl = '$_baseUrl/Sessions/$_sessionId';
        final sessionResponse = await _dio!.get<dynamic>(
          sessionApiUrl,
          options: Options(
            headers: {
              'X-Emby-Authorization':
                  'MediaBrowser Client="xremby", Device="$_deviceName", DeviceId="$_deviceId", Version="1.0.0", Token="$_accessToken"',
            },
          ),
        );

        if (sessionResponse.statusCode == 200 && sessionResponse.data != null) {
          debugPrint('✅ 会话和令牌验证成功: $_sessionId');
          return true;
        } else if (sessionResponse.statusCode == 404) {
          debugPrint('⚠️ 会话不存在 (404)，但令牌有效，保持登录状态');
          return true; // 令牌有效就保持登录
        } else {
          debugPrint('⚠️ 会话验证失败: 状态码 ${sessionResponse.statusCode}');
          return false;
        }
      } else {
        debugPrint('⚠️ 令牌验证失败: 状态码 ${tokenResponse.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('⚠️ 会话验证异常: $e');
      // 网络异常时保持当前状态，不强制登出
      return true;
    }
  }

  Future<String?> getValidSessionId({bool forceRefresh = false}) async {
    // 1. 如果不需要强制刷新，且本地已有 SessionId，直接返回
    // 只有在 API 报错 404/401 时，上层才应该调用 forceRefresh: true
    if (!forceRefresh && _sessionId != null && _sessionId!.isNotEmpty) {
      return _sessionId;
    }

    // 2. 如果强制刷新或本地为空，才进行网络检查/创建
    if (_sessionId != null && _sessionId!.isNotEmpty) {
      final isValid = await isSessionValid();
      if (isValid) {
        return _sessionId;
      } else {
        debugPrint('⚠️ 当前会话已过期，尝试创建新会话...');
        await _secureStorage.saveSessionId('');
        _sessionId = null;
      }
    }

    // 3. 创建新会话
    final newSessionId = await createSession();
    if (newSessionId != null) {
      debugPrint('✅ 新会话创建成功: $newSessionId');
    } else {
      debugPrint('❌ 新会话创建失败');
    }

    return newSessionId;
  }

  String? get authHeader => _authHeader;

  Future<void> _migrateToSecureStorage() async {
    final prefs = locator.sharedPreferences;

    // 检查是否已迁移
    if (prefs.getBool('migrated_to_secure_storage') == true) {
      return;
    }

    debugPrint('🔄 开始迁移敏感数据到安全存储...');

    try {
      // 读取旧数据
      final oldBaseUrl = prefs.getString('emby_base_url');
      final oldToken = prefs.getString('emby_access_token');
      final oldUserId = prefs.getString('emby_user_id');
      final oldSessionId = prefs.getString('emby_session_id');

      // 如果有旧数据，迁移到安全存储
      if (oldBaseUrl != null && oldToken != null && oldUserId != null) {
        await _secureStorage.saveCredentials(
          baseUrl: oldBaseUrl,
          accessToken: oldToken,
          userId: oldUserId,
          sessionId: oldSessionId,
        );

        debugPrint('✅ 数据已迁移到安全存储');

        // 删除旧数据
        await Future.wait([
          prefs.remove('emby_base_url'),
          prefs.remove('emby_access_token'),
          prefs.remove('emby_user_id'),
          prefs.remove('emby_session_id'),
        ]);

        debugPrint('✅ 已清除旧数据');
      }

      // 标记已迁移
      await prefs.setBool('migrated_to_secure_storage', true);
      debugPrint('✅ 迁移完成');
    } catch (e) {
      debugPrint('❌ 数据迁移失败: $e');
      // 迁移失败不影响后续流程
    }
  }

  // 初始化：从安全存储读取 Token 并获取版本号
  Future<bool> init() async {
    if (_initCompleter != null) {
      debugPrint('⏭️ [AuthService] 正在初始化或已完成，跳过重复调用');
      return _initCompleter!.future;
    }
    _initCompleter = Completer<bool>();

    try {
      if (!locator.isRegistered<SharedPreferences>()) {
      debugPrint('❌ 严重错误：SharedPreferences 未在 GetIt 中注册！');
      throw StateError(
        'SharedPreferences must be registered before AuthService.init(). '
        'This is a critical initialization order bug in setupServiceLocator().',
      );
    }

    await _migrateToSecureStorage();

    // 初始化 Dio（仅在首次调用时初始化）
    _dio ??= Dio()
      ..options.connectTimeout = const Duration(seconds: 30)
      ..options.receiveTimeout = const Duration(seconds: 45)
      ..options.sendTimeout = const Duration(seconds: 30)
      ..options.followRedirects = true
      ..options.maxRedirects = 5
      ..options.validateStatus = (status) => status != null && status < 600;

    // 从服务定位器获取 SharedPreferences
    final prefs = locator.sharedPreferences;

    // 获取 App 版本信息
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      appVersion = packageInfo.version;
    } catch (e) {
      debugPrint('Failed to get package info: $e');
    }

    // 生成/读取设备 ID
    _deviceId = prefs.getString('app_device_id');
    
    // [深度修复] 如果 ID 缺失，或者还是旧的 16 位格式，则强制升级为 UUID
    // 16 位格式容易触发 Windows NetBIOS (15位限制) 的重名检查错误
    if (_deviceId == null || _deviceId!.length <= 16) {
      _deviceId = _generateUuid(); 
      await prefs.setString('app_device_id', _deviceId!);
      debugPrint('🆕 [Auth] 已升级设备 ID 为 UUID 格式: $_deviceId');
    }

    String deviceName = 'Android Device';
    try {
      // 改为 "Android-编号" 格式
      deviceName = 'Android-${_generateUuid().substring(0, 4).toUpperCase()}';
    } catch (_) {}

    _deviceName = deviceName;

    // 改为 "应用名称" + "版本号"
    _authHeader =
        'MediaBrowser Client="Xremby", Device="$_deviceName", DeviceId="$_deviceId", Version="$appVersion"';

    final credentials = await _secureStorage.getCredentials();
    _baseUrl = credentials['baseUrl'];
    _accessToken = credentials['accessToken'];
    _userId = credentials['userId'];
    _userName = prefs.getString('emby_user_name');
    _sessionId = credentials['sessionId'];
    _isAdmin = prefs.getBool('emby_is_admin') ?? false;

    // [增强修复] 调试日志严格脱敏
    debugPrint(
      '🔍 restoreSession - BaseURL: ${_baseUrl != null ? LogService.redactUrl(_baseUrl!, maskHost: true) : "null"}',
    );
    debugPrint(
      '🔍 restoreSession - AccessToken: ${LogService.maskIdentifier(_accessToken)}',
    );
    debugPrint(
      '🔍 restoreSession - UserID: ${LogService.maskIdentifier(_userId)}',
    );
    debugPrint(
      '🔍 restoreSession - SessionID: ${LogService.maskIdentifier(_sessionId)}',
    );

    // [增强修复] 只有当 URL、Token 和 用户ID 都不为空且不为空字符串时，才算有效会话
    if (_baseUrl == null || _baseUrl!.isEmpty) {
      debugPrint('⚠️ BaseURL 在安全存储中为空，尝试从所有可能的普通存储键回退...');
      // 尝试几个可能的旧键名名
      _baseUrl =
          prefs.getString('emby_base_url') ??
          prefs.getString('emby_url') ??
          prefs.getString('server_url');

      if (_baseUrl != null && _baseUrl!.isNotEmpty) {
        debugPrint(
          '✅ 成功从普通存储找回 BaseURL: ${LogService.redactUrl(_baseUrl!, maskHost: true)}',
        );
        // 同步回安全存储以防下次再丢
        await _secureStorage.saveCredentials(
          baseUrl: _baseUrl!,
          accessToken: _accessToken ?? '',
          userId: _userId ?? '',
          sessionId: _sessionId,
        );
      }
    }

    final bool hasSession =
        _baseUrl != null &&
        _baseUrl!.isNotEmpty &&
        _accessToken != null &&
        _accessToken!.isNotEmpty &&
        _userId != null &&
        _userId!.isNotEmpty;

    if (!hasSession) {
      debugPrint('⚠️ restoreSession - 会话恢复失败，缺少必要参数');
      if (_baseUrl == null || _baseUrl!.isEmpty) {
        debugPrint('❌ BaseURL 为空');
      }
      if (_accessToken == null || _accessToken!.isEmpty) {
        debugPrint('❌ AccessToken 为空');
      }
      if (_userId == null || _userId!.isEmpty) {
        debugPrint('❌ UserID 为空');
      }
    } else {
      debugPrint('✅ restoreSession - 会话恢复成功');
    }

    isLoggedIn.value = hasSession;
    _initCompleter!.complete(hasSession);
    return hasSession;
    } catch (e, stack) {
      debugPrint('❌ [AuthService] 初始化异常: $e');
      _initCompleter?.completeError(e, stack);
      _initCompleter = null; // 允许重新初始化
      rethrow;
    }
  }

  Future<void> login(String url, String username, String password) async {
    if (_authHeader == null) await init();

    String cleanUrl = url.trim();
    cleanUrl = cleanUrl.replaceAll(RegExp(r'/+$'), '');

    try {
      final apiUrl = '$cleanUrl/Users/AuthenticateByName';

      final tempDio = Dio()
        // [优化] 缩短连接超时时间至 8 秒，以便用户输错地址时能更快得到反馈
        ..options.connectTimeout = const Duration(seconds: 8)
        ..options.receiveTimeout = const Duration(seconds: 45)
        ..options.sendTimeout = const Duration(seconds: 30)
        ..options.followRedirects = true
        ..options.maxRedirects = 5
        ..options.validateStatus = (status) => status != null && status < 600;

      final response = await tempDio.post<dynamic>(
        apiUrl,
        options: Options(
          headers: {
            'X-Emby-Authorization': _authHeader,
            'Content-Type': 'application/json',
          },
          responseType: ResponseType.plain, // 强制返回文本
        ),
        data: {'Username': username, 'Pw': password},
      );

      final String responseBody = response.data.toString();

      // 1. 检查是否是 HTML (错误的核心原因)
      if (responseBody.trim().toLowerCase().startsWith('<!doctype html') ||
          responseBody.trim().toLowerCase().startsWith('<html')) {
        debugPrint('Login failed: Server returned HTML');
        final preview = responseBody
            .substring(0, min(200, responseBody.length))
            .replaceAll(RegExp(r'[\r\n]'), ' ');
        debugPrint('❌ [AuthService] HTML Response Preview: $preview');
        throw AppException(
          '连接失败：服务器返回了网页而非数据。',
          details:
              '响应预览: $preview\n\n可能原因：\n1. 端口错误 (如 8096)\n2. 反代配置错误 (502/404)\n3. WAF/防火墙拦截',
        );
      }

      // 2. 优先处理非 200 状态码 (避免 401 纯文本报错被识别为 JSON 格式错误)
      if (response.statusCode == 401) {
        throw AuthException('用户名或密码错误');
      }

      // 3. 尝试解析 JSON
      Map<String, dynamic> data;
      try {
        data = jsonDecode(responseBody) as Map<String, dynamic>;
      } catch (e) {
        // 只有当状态码是 200 时，JSON 解析失败才认为是严重错误
        if (response.statusCode == 200) {
          throw ParseException('服务器返回数据格式错误', details: '非 JSON 格式响应');
        } else {
          // 其他错误状态码，如果解析失败，可能是纯文本错误信息
          throw ServerException(
            '服务器错误',
            statusCode: response.statusCode,
            details: responseBody,
          );
        }
      }

      // 4. 验证业务逻辑
      if (response.statusCode == 200) {
        if (data.containsKey('AccessToken') && data.containsKey('User')) {
          _accessToken = data['AccessToken'] as String?;
          _userId = data['User']['Id'] as String?;
          _userName = data['User']['Name'] as String?;

          if (data.containsKey('SessionInfo') &&
              data['SessionInfo']['Id'] != null) {
            _sessionId = data['SessionInfo']['Id'] as String?;
          } else {
            // 如果没有 SessionInfo，暂时留空，后续 API 调用可能需要 fallback
            debugPrint('Login response missing SessionInfo.Id');
          }

          // Emby 返回结构通常为: User -> Policy -> EnableContentDownloading (boolean)
          try {
            final policy = data['User']['Policy'];
            if (policy != null) {
              _isAdmin = (policy['IsAdministrator'] as bool?) ?? false;
            } else {
              _isAdmin = false;
            }
          } catch (e) {
            _isAdmin = false;
            debugPrint('权限解析失败: $e');
          }

          _baseUrl = cleanUrl;

          await _secureStorage.saveCredentials(
            baseUrl: _baseUrl!,
            accessToken: _accessToken!,
            userId: _userId!,
            sessionId: _sessionId,
          );

          // 非敏感信息仍使用 SharedPreferences
          final prefs = locator.sharedPreferences;
          await prefs.setBool('emby_is_admin', _isAdmin);
          await prefs.setString('emby_base_url', _baseUrl!);
          if (_userName != null) {
            await prefs.setString('emby_user_name', _userName!);
          }

          isLoggedIn.value = true;
          _isProcessingSessionExpired = false;
          debugPrint('✅ 登录成功，离线标记已清除');
          return; // 登录成功
        } else {
          throw AuthException('认证响应缺失关键字段');
        }
      } else if (response.statusCode == 401) {
        throw AuthException('用户名或密码错误');
      } else {
        throw ServerException(
          '服务器错误',
          statusCode: response.statusCode,
          details: responseBody,
        );
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout) {
        throw NetworkException('连接超时，请检查网络或防火墙设置');
      } else if (e.type == DioExceptionType.connectionError) {
        throw NetworkException('无法连接到服务器，请检查地址是否正确');
      }
      throw NetworkException('网络请求失败: ${e.message}');
    } catch (e) {
      // 如果已经是自定义异常，直接抛出
      if (e is AppException) rethrow;
      debugPrint('Login exception: $e');
      throw AppException('登录过程发生未知错误: $e');
    }
  }

  // 优化 logout 逻辑
  Future<void> logout() async {
    await _secureStorage.deleteAllCredentials();

    // 清除 SharedPreferences 中的非敏感信息
    final prefs = locator.sharedPreferences;
    await prefs.remove('emby_is_admin');

    _baseUrl = null;
    _accessToken = null;
    _userId = null;
    _userName = null;
    _sessionId = null;
    _isAdmin = false;

    isLoggedIn.value = false;

    // 清除用户名缓存
    await prefs.remove('emby_user_name');
  }

  void notifySessionExpired() {
    if (_isProcessingSessionExpired) {
      debugPrint('⏭️ 会话过期处理正在进行中,跳过重复调用');
      return;
    }

    // 防止短时间内频繁触发
    if (isLoggedIn.value) {
      _isProcessingSessionExpired = true;
      debugPrint('🔐 检测到会话过期，执行自动登出...');

      debugPrint('📋 过期会话信息:');
      debugPrint('   - Token: ${LogService.maskIdentifier(_accessToken)}');
      debugPrint('   - UserId: ${LogService.maskIdentifier(_userId)}');
      debugPrint(
        '   - BaseUrl: ${_baseUrl != null ? LogService.redactUrl(_baseUrl!, maskHost: true) : "null"}',
      );

      logout(); // 清除数据
      _sessionExpiredController.add(null); // 发送通知

      debugPrint('✅ 会话过期处理完成');
    }
  }

  Future<bool> tryReauthenticate() async {
    if (_baseUrl == null || _baseUrl!.isEmpty) {
      debugPrint('❌ 无法重新认证：缺少BaseUrl');
      return false;
    }

    try {
      // 检查服务器是否可达
      final pingResponse = await _dio!.get<dynamic>(
        '$_baseUrl/System/Info/Public',
        // [优化] 重连检测只需短超时 (5秒连接 + 5秒发送)
        options: Options(
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );

      if (pingResponse.statusCode == 200) {
        debugPrint('✅ 服务器可达，但需要重新登录');
        return true;
      }
    } catch (e) {
      debugPrint('❌ 服务器不可达: $e');
    }

    return false;
  }

  // 注：Emby 默认不支持 Token 刷新，Token 通常是永久的或很长时间有效
  // 这里返回 false，但保留接口以便将来扩展
  bool get hasRefreshCapability => false;

  // Emby 不支持 Token 刷新，返回 false
  // 如果需要新 Token，用户需要重新登录
  Future<bool> refreshToken() async {
    debugPrint('⚠️ Emby 不支持 Token 刷新，需要重新登录');
    return false;
  }

  String _generateUuid() {
    final rnd = Random();
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.split('').map((c) {
      if (c == 'x') {
        return rnd.nextInt(16).toRadixString(16);
      } else if (c == 'y') {
        return (rnd.nextInt(4) + 8).toRadixString(16);
      } else {
        return c;
      }
    }).join();
  }
}
