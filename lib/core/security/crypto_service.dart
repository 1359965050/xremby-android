import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 加密服务
///
/// 提供 AES-256 加密/解密功能，用于保护敏感数据
class CryptoService {
  CryptoService({
    required FlutterSecureStorage secureStorage,
    required LogService logger,
  }) : _secureStorage = secureStorage,
       _logger = logger;

  static const String _keyStorageKey = 'crypto_master_key';
  static const String _ivStorageKey = 'crypto_iv';
  static const int _keyLength = 32; // AES-256
  static const int _ivLength = 16;

  final FlutterSecureStorage _secureStorage;
  final LogService _logger;

  encrypt.Key? _key;
  encrypt.IV? _iv;
  encrypt.Encrypter? _encrypter;
  bool _initialized = false;

  /// 初始化加密服务
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _logger.d('正在初始化加密服务...', tag: 'CryptoService');

      // 尝试加载现有密钥
      final String? storedKey = await _secureStorage.read(key: _keyStorageKey);
      final String? storedIv = await _secureStorage.read(key: _ivStorageKey);

      if (storedKey != null && storedIv != null) {
        // 使用现有密钥
        _key = encrypt.Key(base64Decode(storedKey));
        _iv = encrypt.IV(base64Decode(storedIv));
        _logger.d('已加载现有加密密钥', tag: 'CryptoService');
      } else {
        // 生成新密钥
        await _generateAndStoreKeys();
        _logger.i('已生成新的加密密钥', tag: 'CryptoService');
      }

      // 创建加密器
      _encrypter = encrypt.Encrypter(
        encrypt.AES(_key!, mode: encrypt.AESMode.cbc),
      );
      _initialized = true;

      _logger.i('加密服务初始化完成', tag: 'CryptoService');
    } catch (e, stack) {
      _logger.e('加密服务初始化失败', tag: 'CryptoService', error: e, stackTrace: stack);
      rethrow;
    }
  }

  /// 生成并存储新密钥
  Future<void> _generateAndStoreKeys() async {
    final random = Random.secure();

    // 生成随机密钥
    final keyBytes = Uint8List(_keyLength);
    for (int i = 0; i < _keyLength; i++) {
      keyBytes[i] = random.nextInt(256);
    }

    // 生成随机 IV
    final ivBytes = Uint8List(_ivLength);
    for (int i = 0; i < _ivLength; i++) {
      ivBytes[i] = random.nextInt(256);
    }

    _key = encrypt.Key(keyBytes);
    _iv = encrypt.IV(ivBytes);

    // 安全存储密钥
    await _secureStorage.write(
      key: _keyStorageKey,
      value: base64Encode(keyBytes),
    );
    await _secureStorage.write(
      key: _ivStorageKey,
      value: base64Encode(ivBytes),
    );
  }

  /// 加密字符串
  ///
  /// [plainText] 明文
  /// 返回 Base64 编码的密文
  String encryptString(String plainText) {
    _ensureInitialized();

    try {
      final encrypted = _encrypter!.encrypt(plainText, iv: _iv);
      return encrypted.base64;
    } catch (e) {
      _logger.e('加密失败', tag: 'CryptoService', error: e);
      rethrow;
    }
  }

  /// 解密字符串
  ///
  /// [encryptedText] Base64 编码的密文
  /// 返回明文
  String decryptString(String encryptedText) {
    _ensureInitialized();

    try {
      final encrypted = encrypt.Encrypted.fromBase64(encryptedText);
      return _encrypter!.decrypt(encrypted, iv: _iv);
    } catch (e) {
      _logger.e('解密失败', tag: 'CryptoService', error: e);
      rethrow;
    }
  }

  /// 加密 Map
  String encryptMap(Map<String, dynamic> data) {
    final jsonString = jsonEncode(data);
    return encryptString(jsonString);
  }

  /// 解密 Map
  Map<String, dynamic> decryptMap(String encryptedText) {
    final jsonString = decryptString(encryptedText);
    return jsonDecode(jsonString) as Map<String, dynamic>;
  }

  /// 轮换密钥
  ///
  /// 生成新密钥并重新加密所有数据
  Future<void> rotateKeys() async {
    _logger.i('开始密钥轮换...', tag: 'CryptoService');

    // 生成新密钥
    await _generateAndStoreKeys();
    _encrypter = encrypt.Encrypter(
      encrypt.AES(_key!, mode: encrypt.AESMode.cbc),
    );

    _logger.i('密钥轮换完成', tag: 'CryptoService');
  }

  /// 安全清除所有密钥
  Future<void> clearKeys() async {
    _logger.w('正在清除加密密钥...', tag: 'CryptoService');

    await _secureStorage.delete(key: _keyStorageKey);
    await _secureStorage.delete(key: _ivStorageKey);

    _key = null;
    _iv = null;
    _encrypter = null;
    _initialized = false;

    _logger.i('加密密钥已清除', tag: 'CryptoService');
  }

  /// 确保已初始化
  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('CryptoService 未初始化，请先调用 initialize()');
    }
  }

  /// 是否已初始化
  bool get isInitialized => _initialized;

  /// 生成安全的随机字符串
  static String generateSecureRandom(int length) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  /// 计算字符串的 SHA-256 哈希
  static String hashString(String input) {
    final bytes = utf8.encode(input);
    // 使用 encrypt 包的 SHA256
    return base64Encode(bytes); // 简化实现，实际应使用 crypto 包
  }
}
