import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:xremby/core/services/connectivity_service.dart';
import 'package:xremby/shared/utils/logger.dart';

import 'connectivity_service_test.mocks.dart';

@GenerateMocks([Connectivity, LogService])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ConnectivityService connectivityService;
  late MockConnectivity mockConnectivity;
  late MockLogService mockLogger;

  setUp(() {
    mockConnectivity = MockConnectivity();
    mockLogger = MockLogService();
    connectivityService = ConnectivityService(
      logger: mockLogger,
      connectivity: mockConnectivity,
    );
  });

  tearDown(() {
    connectivityService.dispose();
  });

  group('ConnectivityService Tests', () {
    test('Initialize checks initial status', () async {
      when(
        mockConnectivity.checkConnectivity(),
      ).thenAnswer((_) async => [ConnectivityResult.wifi]);
      when(
        mockConnectivity.onConnectivityChanged,
      ).thenAnswer((_) => Stream.value([ConnectivityResult.wifi]));

      await connectivityService.initialize();

      verify(mockConnectivity.checkConnectivity()).called(1);
      expect(connectivityService.currentStatus, ConnectionStatus.wifi);
      expect(connectivityService.isWifi, true);
    });

    test('Status updates when connectivity changes', () async {
      final controller = StreamController<List<ConnectivityResult>>();

      when(
        mockConnectivity.checkConnectivity(),
      ).thenAnswer((_) async => [ConnectivityResult.mobile]);
      when(
        mockConnectivity.onConnectivityChanged,
      ).thenAnswer((_) => controller.stream);

      final events = <NetworkChangeEvent>[];
      final sub = connectivityService.networkChangeStream.listen(events.add);

      await connectivityService.initialize();
      expect(connectivityService.currentStatus, ConnectionStatus.mobile);

      // Simulate change to None
      controller.add([ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(connectivityService.currentStatus, ConnectionStatus.disconnected);
      expect(connectivityService.isConnected, false);

      // Simulate change to Wifi
      controller.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(Duration.zero);
      expect(connectivityService.currentStatus, ConnectionStatus.wifi);
      expect(connectivityService.isConnected, true);

      expect(events.length, 2);
      expect(events[0].isConnected, false);
      expect(events[1].isConnected, true);
      expect(events[1].isNetworkSwitch, true);

      await sub.cancel();
      await controller.close();
    });

    test('Android native network channel detects WiFi-to-WiFi switch', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      const channelName = 'com.xianren.xremby/network';
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      messenger.setMockMethodCallHandler(
        const MethodChannel(channelName),
        (call) async => null,
      );
      addTearDown(() {
        messenger.setMockMethodCallHandler(
          const MethodChannel(channelName),
          null,
        );
      });

      when(
        mockConnectivity.checkConnectivity(),
      ).thenAnswer((_) async => [ConnectivityResult.wifi]);
      when(
        mockConnectivity.onConnectivityChanged,
      ).thenAnswer((_) => const Stream<List<ConnectivityResult>>.empty());

      final events = <NetworkChangeEvent>[];
      final sub = connectivityService.networkChangeStream.listen(events.add);

      await connectivityService.initialize();
      expect(connectivityService.isWifi, true);

      // 模拟 Android 原生层直接从 WiFi A 切换到 WiFi B（connectivity_plus 类型仍为 wifi）
      await messenger.handlePlatformMessage(
        channelName,
        codec.encodeSuccessEnvelope({
          'type': 'available',
          'networkHandle': 987654,
          'connected': true,
        }),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);

      expect(events.length, 1);
      expect(events.first.isConnected, true);
      expect(events.first.isNetworkSwitch, true);
      expect(events.first.reason, 'android:available');

      await sub.cancel();
    });
  });
}
