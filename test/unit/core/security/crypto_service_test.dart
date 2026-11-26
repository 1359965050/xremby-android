import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:xremby/core/security/crypto_service.dart';
import 'package:xremby/shared/utils/logger.dart';

import 'crypto_service_test.mocks.dart';

@GenerateMocks([FlutterSecureStorage, LogService])
void main() {
  late CryptoService cryptoService;
  late MockFlutterSecureStorage mockSecureStorage;
  late MockLogService mockLogger;

  setUp(() {
    mockSecureStorage = MockFlutterSecureStorage();
    mockLogger = MockLogService();
    cryptoService = CryptoService(
      secureStorage: mockSecureStorage,
      logger: mockLogger,
    );
  });

  group('CryptoService Tests', () {
    test('Initialize generates new keys when none exist', () async {
      when(
        mockSecureStorage.read(key: anyNamed('key')),
      ).thenAnswer((_) async => null);
      when(
        mockSecureStorage.write(key: anyNamed('key'), value: anyNamed('value')),
      ).thenAnswer((_) async => {});

      await cryptoService.initialize();

      verify(mockSecureStorage.read(key: 'crypto_master_key')).called(1);
      verify(mockSecureStorage.read(key: 'crypto_iv')).called(1);
      verify(
        mockSecureStorage.write(
          key: 'crypto_master_key',
          value: anyNamed('value'),
        ),
      ).called(1);
      verify(
        mockSecureStorage.write(key: 'crypto_iv', value: anyNamed('value')),
      ).called(1);
      expect(cryptoService.isInitialized, true);
    });

    test('Encrypt and decrypt string works correctly', () async {
      // Mock key/iv storage
      final key = base64Encode(List<int>.filled(32, 1));
      final iv = base64Encode(List<int>.filled(16, 2));

      when(
        mockSecureStorage.read(key: 'crypto_master_key'),
      ).thenAnswer((_) async => key);
      when(
        mockSecureStorage.read(key: 'crypto_iv'),
      ).thenAnswer((_) async => iv);

      await cryptoService.initialize();

      const originalText = 'Hello, World!';
      final encrypted = cryptoService.encryptString(originalText);
      final decrypted = cryptoService.decryptString(encrypted);

      expect(encrypted, isNot(originalText));
      expect(decrypted, originalText);
    });

    test('Encrypt and decrypt Map works correctly', () async {
      // Mock key/iv storage
      when(
        mockSecureStorage.read(key: anyNamed('key')),
      ).thenAnswer((_) async => null);
      when(
        mockSecureStorage.write(key: anyNamed('key'), value: anyNamed('value')),
      ).thenAnswer((_) async => {});

      await cryptoService.initialize();

      final originalMap = {'name': 'test', 'value': 123};
      final encrypted = cryptoService.encryptMap(originalMap);
      final decrypted = cryptoService.decryptMap(encrypted);

      expect(decrypted, originalMap);
    });
  });
}
