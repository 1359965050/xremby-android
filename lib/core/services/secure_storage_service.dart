import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 安全存储服务
///
/// 使用平台原生安全存储保护敏感信息：
///   - Android: KeyStore
///   - Windows: Credential Manager
class SecureStorageService {
  // 单例模式
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  // 配置安全存储选项
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // 密钥常量
  static const _keyBaseUrl = 'emby_base_url';
  static const _keyAccessToken = 'emby_access_token';
  static const _keyUserId = 'emby_user_id';
  static const _keySessionId = 'emby_session_id';

  /// 保存完整凭据
  Future<void> saveCredentials({
    required String baseUrl,
    required String accessToken,
    required String userId,
    String? sessionId,
  }) async {
    debugPrint('🔐 [SecureStorage] saveCredentials:');
    debugPrint('   - baseUrl: ${baseUrl.isNotEmpty ? "有值" : "空"}');
    debugPrint(
      '   - accessToken: ${accessToken.isNotEmpty ? "有值(长度:${accessToken.length})" : "空"}',
    );
    debugPrint('   - userId: ${userId.isNotEmpty ? "有值" : "空"}');
    debugPrint('   - sessionId: ${sessionId != null ? "有值" : "null"}');

    try {
      // 逐个保存并立即验证
      await _storage.write(key: _keyBaseUrl, value: baseUrl);
      final savedBaseUrl = await _storage.read(key: _keyBaseUrl);
      debugPrint('   ✓ baseUrl 保存验证: ${savedBaseUrl != null ? "成功" : "失败!"}');

      await _storage.write(key: _keyAccessToken, value: accessToken);
      final savedToken = await _storage.read(key: _keyAccessToken);
      debugPrint('   ✓ accessToken 保存验证: ${savedToken != null ? "成功" : "失败!"}');

      await _storage.write(key: _keyUserId, value: userId);
      final savedUserId = await _storage.read(key: _keyUserId);
      debugPrint('   ✓ userId 保存验证: ${savedUserId != null ? "成功" : "失败!"}');

      if (sessionId != null) {
        await _storage.write(key: _keySessionId, value: sessionId);
        final savedSessionId = await _storage.read(key: _keySessionId);
        debugPrint(
          '   ✓ sessionId 保存验证: ${savedSessionId != null ? "成功" : "失败!"}',
        );
      }

      debugPrint('✅ [SecureStorage] 凭据保存成功');
    } catch (e) {
      debugPrint('❌ [SecureStorage] 保存失败: $e');
      rethrow;
    }
  }

  /// 读取完整凭据
  Future<Map<String, String?>> getCredentials() async {
    try {
      final results = await Future.wait([
        _storage.read(key: _keyBaseUrl),
        _storage.read(key: _keyAccessToken),
        _storage.read(key: _keyUserId),
        _storage.read(key: _keySessionId),
      ]);

      // 调试日志已根据要求隐藏

      return {
        'baseUrl': results[0],
        'accessToken': results[1],
        'userId': results[2],
        'sessionId': results[3],
      };
    } catch (e) {
      debugPrint('❌ [SecureStorage] getCredentials 异常: $e');
      return {
        'baseUrl': null,
        'accessToken': null,
        'userId': null,
        'sessionId': null,
      };
    }
  }

  /// 保存 Session ID
  Future<void> saveSessionId(String sessionId) async {
    await _storage.write(key: _keySessionId, value: sessionId);
  }

  /// 读取 Session ID
  Future<String?> getSessionId() async => _storage.read(key: _keySessionId);

  /// 保存特定服务器的 Access Token
  Future<void> saveAccessToken(String serverId, String token) async {
    await _storage.write(key: 'token_$serverId', value: token);
  }

  /// 获取特定服务器的 Access Token
  Future<String?> getAccessToken(String serverId) =>
      _storage.read(key: 'token_$serverId');

  /// 删除特定服务器的 Access Token
  Future<void> deleteAccessToken(String serverId) async {
    await _storage.delete(key: 'token_$serverId');
  }

  /// 删除所有凭据
  Future<void> deleteAllCredentials() async {
    await Future.wait([
      _storage.delete(key: _keyBaseUrl),
      _storage.delete(key: _keyAccessToken),
      _storage.delete(key: _keyUserId),
      _storage.delete(key: _keySessionId),
    ]);
  }

  /// 检查是否有存储的凭据
  Future<bool> hasCredentials() async {
    final baseUrl = await _storage.read(key: _keyBaseUrl);
    final accessToken = await _storage.read(key: _keyAccessToken);
    return baseUrl != null && accessToken != null;
  }

  // ───── 多服务器存储 ─────

  static const _keyServerProfilePrefix = 'srv_profile_';
  static const _keyServerIdList = 'srv_id_list';
  static const _keyActiveServerId = 'srv_active_id';

  /// 保存一个服务器配置 (JSON 字符串)
  Future<void> saveServerProfile(String id, String profileJson) async {
    try {
      await _storage.write(key: '$_keyServerProfilePrefix$id', value: profileJson);

      // 更新 ID 列表
      final ids = await _getServerIdList();
      if (!ids.contains(id)) {
        ids.add(id);
        await _storage.write(key: _keyServerIdList, value: ids.join(','));
      }

      debugPrint('✅ [SecureStorage] 服务器配置已保存: $id');
    } catch (e) {
      debugPrint('❌ [SecureStorage] 保存服务器配置失败: $e');
    }
  }

  /// 读取一个服务器配置 (JSON 字符串)
  Future<String?> getServerProfile(String id) async =>
      _storage.read(key: '$_keyServerProfilePrefix$id');

  /// 获取所有已保存的服务器配置 (JSON Map 列表)
  Future<List<Map<String, dynamic>>> getAllServerProfiles() async {
    final ids = await _getServerIdList();
    final profiles = <Map<String, dynamic>>[];

    for (final id in ids) {
      final json = await _storage.read(key: '$_keyServerProfilePrefix$id');
      if (json != null) {
        try {
          final decoded = _decodeJson(json);
          if (decoded is Map<String, dynamic>) {
            profiles.add(decoded);
          }
        } catch (e) {
          debugPrint('⚠️ [SecureStorage] 解析服务器 $id 失败: $e');
        }
      }
    }

    return profiles;
  }

  /// 删除一个服务器配置
  Future<void> deleteServerProfile(String id) async {
    await _storage.delete(key: '$_keyServerProfilePrefix$id');

    // 从 ID 列表中移除
    final ids = await _getServerIdList();
    ids.remove(id);
    await _storage.write(key: _keyServerIdList, value: ids.join(','));

    // 如果删除的是当前激活的，清空激活 ID
    final activeId = await getActiveServerId();
    if (activeId == id) {
      await _storage.delete(key: _keyActiveServerId);
    }

    debugPrint('✅ [SecureStorage] 服务器配置已删除: $id');
  }

  /// 保存当前激活的服务器 ID
  Future<void> saveActiveServerId(String id) async {
    await _storage.write(key: _keyActiveServerId, value: id);
  }

  /// 读取当前激活的服务器 ID
  Future<String?> getActiveServerId() async =>
      _storage.read(key: _keyActiveServerId);

  // ───── 内部工具 ─────

  Future<List<String>> _getServerIdList() async {
    final raw = await _storage.read(key: _keyServerIdList);
    if (raw == null || raw.isEmpty) return [];
    return raw.split(',').where((s) => s.isNotEmpty).toList();
  }

  dynamic _decodeJson(String source) => jsonDecode(source);
}

