import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/connectivity_service.dart';
import 'package:xremby/core/services/local_progress_store.dart';
import 'package:xremby/core/services/performance_service.dart';
import 'package:xremby/core/services/pip_service.dart';
import 'package:xremby/core/services/sync_manager.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/features/cast/cast_controller.dart';
import 'package:xremby/features/player/core/base_video_engine.dart';
import 'package:xremby/features/player/core/player_persist.dart';
import 'package:xremby/features/player/core/video_engine.dart';
import 'package:xremby/features/player/data/models/dandan_model.dart';
import 'package:xremby/features/player/data/services/danmu_settings.dart';
import 'package:xremby/features/player/logic/player_background_handler.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_fit_menu.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_hud.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_playlist_panel.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_stats_overlay.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_subtitle_menu.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/mobile_player_controls.dart';
import 'package:xremby/features/search/presentation/pages/mobile_search_page.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/shared/utils/logger.dart';

class _MockVideoEngine extends Mock implements VideoEngine {}

class _MockEmbyRepository extends Mock implements EmbyRepository {}

class _MockMediaHelper extends Mock implements MediaHelper {}

class _MockAuthService extends Mock implements AuthService {}

class _MockSettingsCubit extends Mock implements SettingsCubit {}

class _MockLogService extends Mock implements LogService {}

class _MockPlayer extends Mock implements Player {}

class _MockPlayerStream extends Mock implements PlayerStream {}

class _MockConnectivity extends Mock implements Connectivity {}

class _MockPlayerPersist extends Mock implements PlayerPersist {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _FakeBaseVideoEngine implements BaseVideoEngine {
  _FakeBaseVideoEngine(this.internalPlayer);

  @override
  final Player internalPlayer;

  final positionController = StreamController<Duration>.broadcast();
  final durationController = StreamController<Duration>.broadcast();
  final playingController = StreamController<bool>.broadcast();
  final bufferingController = StreamController<bool>.broadcast();
  final completedController = StreamController<bool>.broadcast();
  final errorController = StreamController<String>.broadcast();
  final tracksController = StreamController<void>.broadcast();
  final rateController = StreamController<double>.broadcast();

  final List<({String url, Duration? startTime})> openCalls = [];
  final List<Duration> seekCalls = [];
  final List<double> rateCalls = [];
  final List<({String uri, String? title, String? language})>
      externalSubtitleCalls = [];
  final List<String> aspectOverrideCalls = [];
  double mockNetworkSpeed = 0.0;
  PlaybackStats mockPlaybackStats = const PlaybackStats();
  int playCount = 0;
  int stopCount = 0;
  int statsCallCount = 0;

  @override
  bool get isInitialized => true;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {
    await positionController.close();
    await durationController.close();
    await playingController.close();
    await bufferingController.close();
    await completedController.close();
    await errorController.close();
    await tracksController.close();
    await rateController.close();
  }

  @override
  Future<void> open(
    String url, {
    Map<String, String>? headers,
    Duration? startTime,
  }) async {
    openCalls.add((url: url, startTime: startTime));
  }

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> seek(Duration position) async {
    seekCalls.add(position);
  }

  @override
  Future<void> setRate(double rate) async {
    rateCalls.add(rate);
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setHardwareDecoding(HwDecType type) async {}

  @override
  Future<void> setSubtitleBlending(bool enabled) async {}

  @override
  Future<void> setEmbeddedFonts(bool enabled) async {}

  @override
  Future<void> setSubAssOverride(String mode) async {}

  @override
  Future<void> addExternalSubtitle(
    String uri, {
    String? title,
    String? language,
  }) async {
    externalSubtitleCalls.add((uri: uri, title: title, language: language));
  }

  @override
  Future<void> setVideoAspectOverride(String aspect) async {
    aspectOverrideCalls.add(aspect);
  }

  @override
  Stream<Duration> get positionStream => positionController.stream;

  @override
  Stream<Duration> get durationStream => durationController.stream;

  @override
  Stream<bool> get playingStream => playingController.stream;

  @override
  Stream<bool> get bufferingStream => bufferingController.stream;

  @override
  Stream<bool> get completedStream => completedController.stream;

  @override
  Stream<String> get errorStream => errorController.stream;

  @override
  Stream<void> get tracksStream => tracksController.stream;

  @override
  Stream<double> get rateStream => rateController.stream;

  @override
  Future<double> getNetworkSpeedBytesPerSec() async => mockNetworkSpeed;

  @override
  Future<PlaybackStats> getPlaybackStats() async {
    statsCallCount++;
    return mockPlaybackStats;
  }

  @override
  PlaybackSnapshot get snapshot => const PlaybackSnapshot(
        position: Duration.zero,
        isPlaying: false,
        rate: 1.0,
        volume: 100.0,
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(
      const EmbyItem(id: 'fallback', name: 'fallback', type: 'Episode'),
    );
    registerFallbackValue(AudioTrack.auto());
    registerFallbackValue(SubtitleTrack.auto());
    registerFallbackValue(Duration.zero);
  });

  late _MockVideoEngine mockVideoEngine;
  late _FakeBaseVideoEngine fakeBaseEngine;
  late _MockPlayer mockPlayer;
  late _MockPlayerStream mockPlayerStreams;
  late _MockEmbyRepository mockEmbyRepo;
  late _MockMediaHelper mockMediaHelper;
  late _MockAuthService mockAuthService;
  late _MockSettingsCubit mockSettingsCubit;
  late _MockLogService mockLogger;
  late _MockConnectivity mockConnectivity;
  late StreamController<List<ConnectivityResult>> connectivityStreamController;
  late ConnectivityService connectivityService;

  const testItem = EmbyItem(
    id: 'item-1',
    name: 'Test Movie',
    type: 'Movie',
    runTimeTicks: 36000000000, // 1 hour
    userData: UserData(
      playbackPositionTicks: 1200000000, // 120 seconds
    ),
  );

  setUp(() async {
    await locator.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await DanmuSettings.ensureInitialized();

    mockVideoEngine = _MockVideoEngine();
    mockPlayer = _MockPlayer();
    mockPlayerStreams = _MockPlayerStream();
    fakeBaseEngine = _FakeBaseVideoEngine(mockPlayer);
    mockEmbyRepo = _MockEmbyRepository();
    mockMediaHelper = _MockMediaHelper();
    mockAuthService = _MockAuthService();
    mockSettingsCubit = _MockSettingsCubit();
    mockLogger = _MockLogService();
    mockConnectivity = _MockConnectivity();
    connectivityStreamController =
        StreamController<List<ConnectivityResult>>.broadcast();

    when(() => mockVideoEngine.isInitialized).thenReturn(true);
    when(() => mockVideoEngine.engine).thenReturn(fakeBaseEngine);

    when(() => mockPlayer.stream).thenReturn(mockPlayerStreams);
    when(() => mockPlayerStreams.track)
        .thenAnswer((_) => const Stream<Track>.empty());
    when(() => mockPlayer.state).thenReturn(const PlayerState());

    when(() => mockSettingsCubit.state).thenReturn(const SettingsState());
    when(() => mockSettingsCubit.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockAuthService.deviceId).thenReturn('device-test');
    when(
      () => mockEmbyRepo.reportPlaybackStart(
        itemId: any(named: 'itemId'),
        mediaSourceId: any(named: 'mediaSourceId'),
        positionTicks: any(named: 'positionTicks'),
        playSessionId: any(named: 'playSessionId'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockEmbyRepo.reportPlaybackStopped(
        itemId: any(named: 'itemId'),
        mediaSourceId: any(named: 'mediaSourceId'),
        positionTicks: any(named: 'positionTicks'),
        playSessionId: any(named: 'playSessionId'),
      ),
    ).thenAnswer((_) async {});

    when(
      () => mockMediaHelper.getPlaybackHeaders(url: any(named: 'url')),
    ).thenReturn({'User-Agent': 'test'});

    when(() => mockConnectivity.checkConnectivity())
        .thenAnswer((_) async => [ConnectivityResult.wifi]);
    when(() => mockConnectivity.onConnectivityChanged)
        .thenAnswer((_) => connectivityStreamController.stream);

    locator.registerSingleton<SharedPreferences>(prefs);
    locator.registerSingleton<SettingsCubit>(mockSettingsCubit);
    locator.registerSingleton<AuthService>(mockAuthService);

    connectivityService = ConnectivityService(
      logger: mockLogger,
      connectivity: mockConnectivity,
    );
    await connectivityService.initialize();
  });

  tearDown(() async {
    connectivityService.dispose();
    await connectivityStreamController.close();
    await fakeBaseEngine.dispose();
    await locator.reset();
  });

  group('PlayerController 切网与断网恢复测试', () {
    test('起播加载期间切网（先断网再连新网）会自动以 forceRefresh 重新加载并保留续播进度', () async {
      when(
        () => mockMediaHelper.getBestPlayUrl(
          testItem,
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((invocation) async {
        final forceRefresh = invocation.namedArguments[#forceRefresh] as bool;
        return forceRefresh
            ? 'https://new-network.example.com/stream.mp4'
            : 'https://old-wifi.example.com/stream.mp4';
      });

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(testItem);
      expect(controller.status, PlayerStatus.loading);
      expect(fakeBaseEngine.openCalls.length, 1);
      expect(fakeBaseEngine.openCalls.first.url, 'https://old-wifi.example.com/stream.mp4');
      expect(fakeBaseEngine.openCalls.first.startTime, const Duration(seconds: 120));

      // 模拟 WiFi 断开
      connectivityStreamController.add([ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);

      expect(controller.status, PlayerStatus.loading);
      expect(controller.showRetryOSD, isTrue);
      expect(controller.retryReason, PlayerRetryReason.networkDisconnected);

      // 模拟切换到另一个网络（如移动网络或新 WiFi）
      connectivityStreamController.add([ConnectivityResult.mobile]);
      await Future<void>.delayed(const Duration(milliseconds: 550));

      verify(
        () => mockMediaHelper.getBestPlayUrl(
          testItem,
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: true,
        ),
      ).called(1);
      expect(fakeBaseEngine.stopCount, 1);
      expect(fakeBaseEngine.openCalls.length, 2);
      expect(fakeBaseEngine.openCalls.last.url, 'https://new-network.example.com/stream.mp4');
      expect(fakeBaseEngine.openCalls.last.startTime, const Duration(seconds: 120));

      // 模拟新网络起播成功
      fakeBaseEngine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);

      expect(controller.status, PlayerStatus.playing);
      expect(controller.showRetryOSD, isFalse);

      controller.dispose();
    });

    test('起播加载期间底层流抛出网络错误会自动重试恢复，不再卡死在 loading', () async {
      var callIndex = 0;
      when(
        () => mockMediaHelper.getBestPlayUrl(
          testItem,
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async {
        callIndex++;
        return 'https://example.com/stream_$callIndex.mp4';
      });

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(testItem);
      expect(controller.status, PlayerStatus.loading);

      // 模拟 libmpv 抛出切网导致的连接错误
      fakeBaseEngine.errorController.add('Failed to open https://example.com/stream_1.mp4: Connection reset by peer');
      await Future<void>.delayed(const Duration(milliseconds: 950));

      expect(fakeBaseEngine.openCalls.length, 2);
      expect(fakeBaseEngine.openCalls.last.url, 'https://example.com/stream_2.mp4');

      fakeBaseEngine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, PlayerStatus.playing);
      expect(controller.showRetryOSD, isFalse);

      controller.dispose();
    });

    test('401 鉴权错误不会触发网络重试，直接进入 error 状态；调用 retry 可手动恢复', () async {
      when(
        () => mockMediaHelper.getBestPlayUrl(
          testItem,
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://example.com/stream.mp4');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(testItem);
      fakeBaseEngine.errorController.add('HTTP error 401 Unauthorized');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.status, PlayerStatus.error);
      expect(fakeBaseEngine.openCalls.length, 1);

      await controller.retry();
      expect(fakeBaseEngine.openCalls.length, 2);

      fakeBaseEngine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, PlayerStatus.playing);

      controller.dispose();
    });
  });

  group('PlayerController 下一集切换与列表补全测试', () {
    const ep1 = EmbyItem(
      id: 'ep-1',
      name: '第 1 集',
      type: 'Episode',
      seriesId: 'series-1',
      seriesName: '测试剧集',
      parentIndexNumber: 1,
      indexNumber: 1,
    );
    const ep2 = EmbyItem(
      id: 'ep-2',
      name: '第 2 集',
      type: 'Episode',
      seriesId: 'series-1',
      seriesName: '测试剧集',
      parentIndexNumber: 1,
      indexNumber: 2,
    );
    const ep3 = EmbyItem(
      id: 'ep-3',
      name: '第 3 集',
      type: 'Episode',
      seriesId: 'series-1',
      seriesName: '测试剧集',
      parentIndexNumber: 1,
      indexNumber: 3,
    );

    test('未传 episodes 播放单集时自动补全剧集列表，点击 playNext 可正常切换下一集', () async {
      when(
        () => mockEmbyRepo.getItems(
          parentId: any(named: 'parentId'),
          recursive: any(named: 'recursive'),
          includeItemTypes: any(named: 'includeItemTypes'),
          sortBy: any(named: 'sortBy'),
          sortOrder: any(named: 'sortOrder'),
          fields: any(named: 'fields'),
        ),
      ).thenAnswer((_) async => [ep3, ep1, ep2]);

      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((invocation) async {
        final item = invocation.positionalArguments.first as EmbyItem;
        return 'https://example.com/${item.id}.mp4';
      });

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(ep1);
      await Future<void>.delayed(Duration.zero);

      expect(controller.playlist.length, 3);
      expect(controller.currentIndex, 0);
      expect(controller.hasNext, isTrue);

      await controller.playNext();
      expect(controller.currentItem?.id, 'ep-2');
      expect(controller.currentIndex, 1);
      expect(fakeBaseEngine.openCalls.last.url, 'https://example.com/ep-2.mp4');

      controller.dispose();
    });

    test('停止上报网络挂起时点击下一集不被阻塞，且连续点击可顺延切换', () async {
      final stopCompleter = Completer<void>();
      when(
        () => mockEmbyRepo.reportPlaybackStopped(
          itemId: any(named: 'itemId'),
          mediaSourceId: any(named: 'mediaSourceId'),
          positionTicks: any(named: 'positionTicks'),
          playSessionId: any(named: 'playSessionId'),
        ),
      ).thenAnswer((_) => stopCompleter.future);

      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((invocation) async {
        final item = invocation.positionalArguments.first as EmbyItem;
        return 'https://example.com/${item.id}.mp4';
      });

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(ep1, episodes: const [ep1, ep2, ep3]);
      expect(controller.currentIndex, 0);

      // 不等待挂起的 reportPlaybackStopped，快速连续触发两次 playNext
      final f1 = controller.playNext();
      final f2 = controller.playNext();
      await Future.wait([f1, f2]).timeout(const Duration(seconds: 2));

      expect(controller.currentIndex, 2);
      expect(controller.currentItem?.id, 'ep-3');
      expect(fakeBaseEngine.openCalls.last.url, 'https://example.com/ep-3.mp4');

      stopCompleter.complete();
      controller.dispose();
    });

    test('id 不一致时按季集号兜底匹配索引，且最后一集点击下一集显示边界提示', () async {
      const ep2AltId = EmbyItem(
        id: 'ep-2-alt',
        name: '第 2 集',
        type: 'Episode',
        seriesId: 'series-1',
        parentIndexNumber: 1,
        indexNumber: 2,
      );

      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((invocation) async {
        final item = invocation.positionalArguments.first as EmbyItem;
        return 'https://example.com/${item.id}.mp4';
      });

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(ep2AltId, episodes: const [ep1, ep2, ep3]);
      expect(controller.currentIndex, 1);
      expect(controller.hasNext, isTrue);

      await controller.playNext();
      expect(controller.currentIndex, 2);
      expect(controller.hasNext, isFalse);

      await controller.playNext();
      expect(controller.showRetryOSD, isTrue);
      expect(controller.retryReason, PlayerRetryReason.noNextEpisode);

      controller.dispose();
    });
  });

  group('PlayerController 进阶功能与体验优化测试', () {
    test('seekRelative 正确钳位到 [0, duration]', () async {
      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://example.com/stream.mp4');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(testItem);
      fakeBaseEngine.durationController.add(const Duration(seconds: 100));
      fakeBaseEngine.positionController.add(const Duration(seconds: 5));
      await Future<void>.delayed(Duration.zero);

      await controller.seekRelative(const Duration(seconds: -20));
      expect(fakeBaseEngine.seekCalls.last, Duration.zero);

      await controller.seekRelative(const Duration(seconds: 200));
      expect(fakeBaseEngine.seekCalls.last, const Duration(seconds: 100));

      controller.dispose();
    });

    test('真实网速轮询通过 networkSpeedNotifier 更新并在 stop 后清零', () async {
      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://example.com/stream.mp4');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(testItem);
      fakeBaseEngine.mockNetworkSpeed = 1572864.0;
      fakeBaseEngine.playingController.add(true);

      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(controller.networkSpeed, 1572864.0);
      expect(controller.networkSpeedNotifier.value, 1572864.0);

      await controller.stop();
      expect(controller.networkSpeedNotifier.value, 0.0);

      controller.dispose();
    });

    test('通过 PipService 统一接收画中画模式切换回调', () async {
      PipService.init();
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      expect(controller.isInPipMode, isFalse);

      await messenger.handlePlatformMessage(
        'com.xianren.xremby/pip',
        codec.encodeMethodCall(const MethodCall('onPipModeChanged', true)),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.isInPipMode, isTrue);
      expect(PipService.isInPipMode, isTrue);

      await messenger.handlePlatformMessage(
        'com.xianren.xremby/pip',
        codec.encodeMethodCall(const MethodCall('onPipModeChanged', false)),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.isInPipMode, isFalse);
      expect(PipService.isInPipMode, isFalse);

      controller.dispose();
    });

    testWidgets('MobilePlayerControls 使用自定义快进/快退秒数，且长按后恢复原倍速', (tester) async {
      locator.registerSingleton<ThemeManager>(ThemeManager());

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      fakeBaseEngine.durationController.add(const Duration(seconds: 300));
      fakeBaseEngine.positionController.add(const Duration(seconds: 60));
      await controller.setPlaybackRate(1.5);
      await tester.pump();

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: Material(
            color: Colors.black,
            child: MultiProvider(
              providers: [
                BlocProvider<SettingsCubit>.value(value: mockSettingsCubit),
                ChangeNotifierProvider<PlayerController>.value(value: controller),
              ],
              child: MobilePlayerControls(
                playerController: controller,
                title: 'Test Movie',
                brightness: 0.5,
                onBack: () {},
                onPlaylistPressed: () {},
                onDanmuToggle: ({danmuBtnLink}) async {},
                onDanmuSettings: () {},
                onDanmuSearch: null,
                onRateMenuShow: () async {},
                onAudioMenuShow: () async {},
                onSubtitleMenuShow: () async {},
                onVersionMenuShow: () async {},
                onFitMenuShow: ({link}) async {},
                onPipPressed: () {},
                onCastPressed: (_) async {},
                onBrightnessChanged: (_) {},
                systemVolume: 0.5,
                onSystemVolumeChanged: (_) {},
                fastForwardSeconds: 25,
                fastBackwardSeconds: 15,
                longPressRate: 3.0,
              ),
            ),
          ),
        ),
      );

      // 默认测试视口宽 800：右侧 (> 533) 双击触发 +25s 快进（60 + 25 = 85s）
      await tester.tapAt(const Offset(700, 200));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(700, 200));
      await tester.pump(const Duration(milliseconds: 350));
      expect(fakeBaseEngine.seekCalls.last, const Duration(seconds: 85));

      // 左侧 (< 266) 双击触发 -15s 快退（85 - 15 = 70s）
      await tester.tapAt(const Offset(100, 200));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(100, 200));
      await tester.pump(const Duration(milliseconds: 350));
      expect(fakeBaseEngine.seekCalls.last, const Duration(seconds: 70));

      // 中间区域长按触发 3.0x，松开后恢复为原来的 1.5x
      final gesture = await tester.startGesture(const Offset(400, 200));
      await tester.pump(const Duration(milliseconds: 600));
      expect(controller.playbackRate, 3.0);

      await gesture.up();
      await tester.pump();
      expect(controller.playbackRate, 1.5);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      controller.dispose();
    });

    testWidgets('MobilePlayerControls 亮度与拖拽进度通过 ValueNotifier 局部刷新 HUD 且触发 seek',
        (tester) async {
      locator.registerSingleton<ThemeManager>(ThemeManager());

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      fakeBaseEngine.durationController.add(const Duration(seconds: 300));
      fakeBaseEngine.positionController.add(const Duration(seconds: 30));
      await tester.pump();

      final brightnessNotifier = ValueNotifier<double>(0.5);
      final volumeNotifier = ValueNotifier<double>(0.5);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: Material(
            color: Colors.black,
            child: MultiProvider(
              providers: [
                BlocProvider<SettingsCubit>.value(value: mockSettingsCubit),
                ChangeNotifierProvider<PlayerController>.value(value: controller),
              ],
              child: MobilePlayerControls(
                playerController: controller,
                title: 'Test Movie',
                brightness: brightnessNotifier.value,
                brightnessListenable: brightnessNotifier,
                onBack: () {},
                onPlaylistPressed: () {},
                onDanmuToggle: ({danmuBtnLink}) async {},
                onDanmuSettings: () {},
                onDanmuSearch: null,
                onRateMenuShow: () async {},
                onAudioMenuShow: () async {},
                onSubtitleMenuShow: () async {},
                onVersionMenuShow: () async {},
                onFitMenuShow: ({link}) async {},
                onPipPressed: () {},
                onCastPressed: (_) async {},
                onBrightnessChanged: (v) => brightnessNotifier.value = v,
                systemVolume: volumeNotifier.value,
                systemVolumeListenable: volumeNotifier,
                onSystemVolumeChanged: (v) => volumeNotifier.value = v,
              ),
            ),
          ),
        ),
      );

      // 1. 左侧上滑调亮：验证 HUD 局部显示亮度变化，且连续滑动基于最新 brightnessNotifier
      final brightnessGesture = await tester.startGesture(const Offset(60, 300));
      await brightnessGesture.moveBy(const Offset(0, -30)); // 触发 onPanStart
      await tester.pump();
      expect(find.byType(MobilePlayerHud), findsOneWidget);

      await brightnessGesture.moveBy(const Offset(0, -120)); // 触发 onPanUpdate
      await tester.pump();
      final firstBrightness = brightnessNotifier.value;
      expect(firstBrightness, greaterThan(0.5));

      await brightnessGesture.moveBy(const Offset(0, -60)); // 连续移动应基于最新值继续增加
      await tester.pump();
      expect(brightnessNotifier.value, greaterThan(firstBrightness));
      await brightnessGesture.up();
      await tester.pump();

      // 2. 拖动底部 Slider：显示进度 HUD 且松手后 seekTo 新位置
      final sliderFinder = find.byType(Slider);
      expect(sliderFinder, findsOneWidget);
      await tester.drag(sliderFinder, const Offset(150, 0));
      await tester.pump();
      expect(fakeBaseEngine.seekCalls, isNotEmpty);

      brightnessNotifier.dispose();
      volumeNotifier.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
      controller.dispose();
    });

    testWidgets('MobilePlayerPlaylistPanel 打开时自动滚动定位到当前播放剧集', (tester) async {
      locator.registerSingleton<MediaHelper>(mockMediaHelper);
      final episodes = List.generate(
        30,
        (i) => EmbyItem(
          id: 'ep-${i + 1}',
          name: 'Episode ${i + 1}',
          type: 'Episode',
          indexNumber: i + 1,
          parentIndexNumber: 1,
          seriesId: 'series-playlist',
        ),
      );
      when(() => mockMediaHelper.getImageUrl(any(), tag: any(named: 'tag'), width: any(named: 'width')))
          .thenReturn('');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(episodes[14], episodes: episodes);
      expect(controller.currentIndex, 14);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: Material(
            color: Colors.black,
            child: BlocProvider<SettingsCubit>.value(
              value: mockSettingsCubit,
              child: MobilePlayerPlaylistPanel(
                controller: controller,
                onEpisodeSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 第 15 集应居中可见，第 1 集因列表向右滚动而不应在视口内
      expect(find.text('第 15 集'), findsOneWidget);
      expect(find.text('第 1 集'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      controller.dispose();
    });

    testWidgets('MobileSearchPage 实时显示清除按钮、清空取消防抖并防异步竞态',
        (tester) async {
      locator.registerSingleton<ThemeManager>(ThemeManager());
      locator.registerSingleton<PerformanceService>(PerformanceService());
      locator.registerSingleton<EmbyRepository>(mockEmbyRepo);
      locator.registerSingleton<MediaHelper>(mockMediaHelper);
      when(
        () => mockMediaHelper.getImageUrl(
          any(),
          tag: any(named: 'tag'),
          type: any(named: 'type'),
          width: any(named: 'width'),
        ),
      ).thenReturn('');

      final slowCompleter = Completer<List<EmbyItem>>();
      final fastCompleter = Completer<List<EmbyItem>>();

      when(() => mockEmbyRepo.searchItems('slow')).thenAnswer((_) => slowCompleter.future);
      when(() => mockEmbyRepo.searchItems('fast')).thenAnswer((_) => fastCompleter.future);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('zh'),
          home: MobileSearchPage(),
        ),
      );
      await tester.pump();

      // 输入关键词立即显示清空图标
      await tester.enterText(find.byType(TextField), 'slow');
      await tester.pump();
      final clearIconFinder = find.byIcon(CupertinoIcons.xmark_circle_fill);
      expect(clearIconFinder, findsOneWidget);

      // 等待 500ms 防抖发出 slow 搜索，紧接着改为 fast 并提交
      await tester.pump(const Duration(milliseconds: 520));
      verify(() => mockEmbyRepo.searchItems('slow')).called(1);

      await tester.enterText(find.byType(TextField), 'fast');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      verify(() => mockEmbyRepo.searchItems('fast')).called(1);

      // 快请求先返回 "Fast Movie"，随后慢请求返回 "Slow Movie"，后者应被丢弃
      fastCompleter.complete([
        const EmbyItem(id: 'fast-1', name: 'Fast Movie', type: 'Movie'),
      ]);
      await tester.pump();
      expect(find.text('Fast Movie'), findsOneWidget);

      slowCompleter.complete([
        const EmbyItem(id: 'slow-1', name: 'Slow Movie', type: 'Movie'),
      ]);
      await tester.pump();
      expect(find.text('Fast Movie'), findsOneWidget);
      expect(find.text('Slow Movie'), findsNothing);

      // 点击清除按钮清空结果且不触发多余搜索
      await tester.tap(clearIconFinder);
      await tester.pump();
      expect(find.text('Fast Movie'), findsNothing);

      await tester.pump(const Duration(milliseconds: 600));
      verifyNever(() => mockEmbyRepo.searchItems(''));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test('CastController 不再包含硬编码的模拟投屏设备', () {
      final castController = CastController();
      expect(castController.devices, isEmpty);
      castController.dispose();
    });

    test('传入 mediaUrl 与 audioStreamIndex/subtitleStreamIndex 时被准确消费', () async {
      final itemWithStreams = EmbyItem(
        id: 'movie-streams',
        name: 'Multi Track Movie',
        type: 'Movie',
        mediaSources: [
          MediaSource(
            id: 'src-1',
            name: '1080p',
            mediaStreams: [
              MediaStream(type: 'Video', index: 0),
              MediaStream(type: 'Audio', index: 1, language: 'eng', displayTitle: 'English'),
              MediaStream(type: 'Audio', index: 2, language: 'jpn', displayTitle: 'Japanese'),
              MediaStream(type: 'Subtitle', index: 3, language: 'chi', displayTitle: '简体中文'),
            ],
          ),
        ],
      );

      const track1 = AudioTrack('1', 'English', 'eng');
      const track2 = AudioTrack('2', 'Japanese', 'jpn');
      const sub1 = SubtitleTrack('1', '简体中文', 'chi');

      when(() => mockPlayer.state).thenReturn(
        PlayerState(
          tracks: Tracks(
            audio: [AudioTrack.auto(), AudioTrack.no(), track1, track2],
            subtitle: [SubtitleTrack.auto(), SubtitleTrack.no(), sub1],
          ),
        ),
      );
      when(() => mockPlayer.setAudioTrack(any())).thenAnswer((_) async {});
      when(() => mockPlayer.setSubtitleTrack(any())).thenAnswer((_) async {});

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );

      await controller.loadAndPlay(
        itemWithStreams,
        mediaSourceId: 'src-1',
        audioStreamIndex: 2,
        subtitleStreamIndex: 3,
        mediaUrl: 'https://direct-url.example.com/movie.mkv',
      );

      // 透传 mediaUrl 时无需重新解析直链
      verifyNever(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
      expect(fakeBaseEngine.openCalls.last.url, 'https://direct-url.example.com/movie.mkv');

      // 触发 tracksStream 并校验音轨 2（index=2）与字幕 1（index=3）被正确选中
      fakeBaseEngine.tracksController.add(null);
      await Future<void>.delayed(Duration.zero);

      verify(() => mockPlayer.setAudioTrack(track2)).called(1);
      verify(() => mockPlayer.setSubtitleTrack(sub1)).called(1);

      controller.dispose();
    });

    test('离线进度同步（LocalProgressStore + SyncManager）与 PlayerPersist 持久化接入播放主链路', () async {
      final mockPersist = _MockPlayerPersist();
      const offlineItem = EmbyItem(
        id: 'offline-item-1',
        name: 'Offline Test',
        type: 'Episode',
        seriesId: 'series-offline',
        runTimeTicks: 36000000000,
      );

      when(() => mockPersist.getPlaybackPosition('offline-item-1'))
          .thenAnswer((_) async => const Duration(seconds: 95));
      when(mockPersist.getPlaybackSpeed).thenAnswer((_) async => 1.5);
      when(() => mockPersist.savePlaybackSpeed(any())).thenAnswer((_) async {});
      when(() => mockPersist.saveLastPlayedItem(any())).thenAnswer((_) async {});
      when(
        () => mockPersist.savePlaybackPosition(
          any(),
          any(),
          isSynced: any(named: 'isSynced'),
          name: any(named: 'name'),
          type: any(named: 'type'),
          primaryImageTag: any(named: 'primaryImageTag'),
          backdropImageTag: any(named: 'backdropImageTag'),
          seriesName: any(named: 'seriesName'),
          seriesId: any(named: 'seriesId'),
          seasonNumber: any(named: 'seasonNumber'),
          episodeNumber: any(named: 'episodeNumber'),
        ),
      ).thenAnswer((_) async {});
      when(() => mockPersist.markAsSynced(any())).thenAnswer((_) async {});
      when(
        () => mockPersist.getTrackPreference(any(), any()),
      ).thenAnswer((_) async => null);
      when(() => mockPersist.getDanmuPreference(any())).thenAnswer((_) async => null);
      when(mockPersist.getVideoAspectMode).thenAnswer((_) async => null);
      when(() => mockPersist.saveVideoAspectMode(any())).thenAnswer((_) async {});

      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://example.com/offline.mp4');

      // 模拟上报停止失败，触发离线暂存
      when(
        () => mockEmbyRepo.reportPlaybackStopped(
          itemId: any(named: 'itemId'),
          mediaSourceId: any(named: 'mediaSourceId'),
          positionTicks: any(named: 'positionTicks'),
          playSessionId: any(named: 'playSessionId'),
        ),
      ).thenThrow(Exception('Network offline'));

      locator.registerSingleton<PlayerPersist>(mockPersist);
      locator.registerSingleton<EmbyRepository>(mockEmbyRepo);
      when(() => mockAuthService.isLoggedIn).thenReturn(ValueNotifier<bool>(true));

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
        playerPersist: mockPersist,
        localProgressStore: LocalProgressStore.instance,
      );

      await controller.loadAndPlay(offlineItem);

      // 1. 恢复本地断点 95s 与记忆倍速 1.5x
      expect(fakeBaseEngine.openCalls.last.startTime, const Duration(seconds: 95));
      expect(controller.playbackRate, 1.5);

      fakeBaseEngine.positionController.add(const Duration(seconds: 120));
      await Future<void>.delayed(Duration.zero);

      // 2. 停止上报失败后自动写入 LocalProgressStore 与本地未同步记录
      await controller.stop();
      await Future<void>.delayed(Duration.zero);

      final pending = await LocalProgressStore.instance.getPendingProgress();
      expect(pending.length, 1);
      expect(pending.first.itemId, 'offline-item-1');
      expect(pending.first.isStopped, isTrue);

      verify(
        () => mockPersist.savePlaybackPosition(
          'offline-item-1',
          const Duration(seconds: 120),
          name: 'Offline Test',
          type: 'Episode',
          seriesId: 'series-offline',
        ),
      ).called(1);

      // 3. 网络恢复后 SyncManager 自动补传并清理队列
      when(
        () => mockEmbyRepo.reportPlaybackStopped(
          itemId: any(named: 'itemId'),
          mediaSourceId: any(named: 'mediaSourceId'),
          positionTicks: any(named: 'positionTicks'),
          playSessionId: any(named: 'playSessionId'),
        ),
      ).thenAnswer((_) async {});

      await SyncManager.instance.syncPendingProgress();
      expect(await LocalProgressStore.instance.getPendingCount(), 0);
      verify(() => mockPersist.markAsSynced('offline-item-1')).called(1);

      controller.dispose();
    });

    test('后台播放开关可真实关闭并持久化，不再恒为 true', () async {
      const initialState = SettingsState();
      expect(initialState.isBackgroundPlaybackEnabled, isTrue);
      expect(
        initialState.copyWith(isBackgroundPlaybackEnabled: false).isBackgroundPlaybackEnabled,
        isFalse,
      );

      final realCubit = SettingsCubit();
      await realCubit.toggleBackgroundPlayback(false);
      expect(realCubit.state.isBackgroundPlaybackEnabled, isFalse);

      await realCubit.toggleBackgroundPlayback(true);
      expect(realCubit.state.isBackgroundPlaybackEnabled, isTrue);
      await realCubit.close();
    });

    test('跨集偏好记忆：seriesId 继承归一化音轨语言、远端外挂字幕与弹幕源偏移', () async {
      final memSettings = <String, String>{};
      final mockDb = _MockAppDatabase();
      when(() => mockDb.savePlayerSetting(any(), any())).thenAnswer((inv) async {
        memSettings[inv.positionalArguments[0] as String] =
            inv.positionalArguments[1] as String;
      });
      when(() => mockDb.getPlayerSetting(any())).thenAnswer(
        (inv) async => memSettings[inv.positionalArguments[0] as String],
      );

      final realPersist = PlayerPersist(database: mockDb, logger: mockLogger);
      await realPersist.saveTrackPreference('series-anime', 'audio', 'chi', null);
      await realPersist.saveTrackPreference(
        'series-anime',
        'subtitle',
        'chi',
        '简体外挂',
      );

      final ep2 = EmbyItem(
        id: 'ep-2',
        name: 'Episode 2',
        type: 'Episode',
        seriesId: 'series-anime',
        seriesName: 'My Anime',
        indexNumber: 2,
        parentIndexNumber: 1,
        mediaSources: [
          MediaSource(
            id: 'src-2',
            name: '1080p',
            mediaStreams: [
              MediaStream(
                type: 'Subtitle',
                index: 5,
                language: 'zho',
                displayTitle: '简体外挂',
                codec: 'ass',
                deliveryUrl: '/Videos/ep-2/src-2/Subtitles/5/Stream.ass',
                isExternal: true,
              ),
            ],
          ),
        ],
      );

      const audioEng = AudioTrack('1', 'English', 'eng');
      const audioZho = AudioTrack('2', '中文配音', 'zho');
      when(() => mockPlayer.state).thenReturn(
        PlayerState(
          tracks: Tracks(
            audio: [AudioTrack.auto(), audioEng, audioZho],
            subtitle: [SubtitleTrack.no()],
          ),
        ),
      );
      when(() => mockPlayer.setAudioTrack(any())).thenAnswer((_) async {});
      when(() => mockPlayer.setSubtitleTrack(any())).thenAnswer((_) async {});
      when(() => mockMediaHelper.baseUrl).thenReturn('https://emby.example.com');
      when(() => mockMediaHelper.apiKey).thenReturn('secret-key');
      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://emby.example.com/ep2.mkv');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
        playerPersist: realPersist,
      );

      await controller.loadAndPlay(ep2);
      fakeBaseEngine.tracksController.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 1. chi 归一化匹配到 zho 音轨
      verify(() => mockPlayer.setAudioTrack(audioZho)).called(1);
      // 2. 自动跨集继承并挂载 Emby 远端外挂字幕
      expect(fakeBaseEngine.externalSubtitleCalls.length, 1);
      expect(
        fakeBaseEngine.externalSubtitleCalls.first.uri,
        'https://emby.example.com/Videos/ep-2/src-2/Subtitles/5/Stream.ass?api_key=secret-key',
      );

      // 3. 手动绑定弹幕剧集后，seriesId 精准记住 animeId 与 episodeOffset
      final anime = DandanAnime(
        animeId: 12345,
        animeTitle: 'My Anime S1',
        type: 'tvseries',
        typeDescription: 'TV',
        imageUrl: '',
        source: 'dandan',
      );
      final episode = DandanEpisode(
        episodeId: 99001,
        episodeTitle: '第03话',
        episodeNumber: '3',
      );
      await controller.onDanmuEpisodeManuallySelected(anime, episode);
      final rememberedDanmu = await realPersist.getDanmuPreference('series-anime');
      expect(rememberedDanmu, isNotNull);
      expect(rememberedDanmu!.animeId, 12345);
      expect(rememberedDanmu.animeTitle, 'My Anime S1');
      expect(rememberedDanmu.episodeOffset, 1); // Ep2 对齐到 第3话 -> offset +1

      controller.dispose();
    });

    testWidgets('外挂字幕：格式校验、挂载本地文件以及字幕菜单展示远端与本地选项',
        (tester) async {
      when(() => mockMediaHelper.baseUrl).thenReturn('https://emby.example.com');
      when(() => mockMediaHelper.apiKey).thenReturn('token-1');
      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://emby.example.com/video.mkv');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );
      final extStream = MediaStream(
        type: 'Subtitle',
        index: 4,
        language: 'chi',
        displayTitle: '特效中文字幕',
        codec: 'ass',
        deliveryUrl: '/Items/item-ext/Subtitles/4/stream.ass',
        isExternal: true,
      );
      final itemWithExt = EmbyItem(
        id: 'item-ext',
        name: 'Ext Sub Test',
        type: 'Movie',
        mediaSources: [
          MediaSource(id: 'src-ext', name: '1080p', mediaStreams: [extStream]),
        ],
      );

      await controller.loadAndPlay(itemWithExt);
      expect(await controller.loadExternalSubtitleFile('/tmp/invalid.txt'), isFalse);
      expect(await controller.loadExternalSubtitleFile('/tmp/subtitles.ass'), isTrue);
      expect(fakeBaseEngine.externalSubtitleCalls.last.uri, 'file:///tmp/subtitles.ass');
      expect(fakeBaseEngine.externalSubtitleCalls.last.title, 'subtitles.ass');

      // 测试 MobilePlayerSubtitleMenu 展示本地与远端字幕选项并可点击挂载
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: Material(
            color: Colors.black,
            child: BlocProvider<SettingsCubit>.value(
              value: mockSettingsCubit,
              child: MobilePlayerSubtitleMenu(
                tracks: const [],
                currentTrack: SubtitleTrack.no(),
                onTrackSelected: (_) {},
                externalStreams: controller.embyExternalSubtitles,
                onExternalStreamSelected: controller.loadEmbyExternalSubtitle,
                onLoadLocalFile: controller.loadExternalSubtitleFile,
                onPickSubtitlePath: () async => '/storage/emulated/0/movie.srt',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('加载本地字幕 (.ass/.srt/.vtt)'), findsOneWidget);
      expect(find.text('服务端外挂字幕'), findsOneWidget);
      expect(find.text('特效中文字幕'), findsOneWidget);

      await tester.tap(find.text('特效中文字幕'));
      await tester.pump();
      expect(
        fakeBaseEngine.externalSubtitleCalls.last.uri,
        'https://emby.example.com/Items/item-ext/Subtitles/4/stream.ass?api_key=token-1',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      controller.dispose();
    });

    test('后台播放通知态：暂停态保持 ready 不撤掉锁屏卡片且含切集控制', () async {
      expect(
        PlayerBackgroundHandler.resolveProcessingState(PlayerStatus.paused),
        AudioProcessingState.ready,
      );
      expect(
        PlayerBackgroundHandler.resolveProcessingState(PlayerStatus.buffering),
        AudioProcessingState.buffering,
      );
      expect(
        PlayerBackgroundHandler.resolveProcessingState(PlayerStatus.completed),
        AudioProcessingState.completed,
      );

      const ep1 = EmbyItem(id: 'ep-1', name: 'Ep 1', type: 'Episode', indexNumber: 1);
      const ep2 = EmbyItem(id: 'ep-2', name: 'Ep 2', type: 'Episode', indexNumber: 2);
      const ep3 = EmbyItem(id: 'ep-3', name: 'Ep 3', type: 'Episode', indexNumber: 3);
      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://example.com/ep2.mp4');

      final controller = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
      );
      await controller.loadAndPlay(ep2, episodes: const [ep1, ep2, ep3]);
      fakeBaseEngine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);
      fakeBaseEngine.playingController.add(false);
      await Future<void>.delayed(Duration.zero);

      final playbackState = PlayerBackgroundHandler.buildPlaybackState(
        controller,
        isPlaying: false,
        position: const Duration(seconds: 42),
      );
      expect(playbackState.playing, isFalse);
      expect(playbackState.processingState, AudioProcessingState.ready);
      expect(playbackState.systemActions, contains(MediaAction.skipToPrevious));
      expect(playbackState.systemActions, contains(MediaAction.skipToNext));
      expect(playbackState.systemActions, contains(MediaAction.seek));
      expect(playbackState.controls, contains(MediaControl.play));
      expect(playbackState.androidCompactActionIndices, [0, 1, 2]);

      controller.dispose();
    });

    testWidgets('Stats for Nerds 采样、画面比例记忆、与屏幕锁屏防误触交互',
        (tester) async {
      locator.registerSingleton<ThemeManager>(ThemeManager());
      final memSettings = <String, String>{};
      final mockDb = _MockAppDatabase();
      when(() => mockDb.savePlayerSetting(any(), any())).thenAnswer((inv) async {
        memSettings[inv.positionalArguments[0] as String] =
            inv.positionalArguments[1] as String;
      });
      when(() => mockDb.getPlayerSetting(any())).thenAnswer(
        (inv) async => memSettings[inv.positionalArguments[0] as String],
      );
      final realPersist = PlayerPersist(database: mockDb, logger: mockLogger);

      fakeBaseEngine.mockPlaybackStats = const PlaybackStats(
        videoWidth: 3840,
        videoHeight: 2160,
        videoCodec: 'hevc',
        audioCodec: 'eac3',
        hwdecCurrent: 'mediacodec',
        demuxerCacheDuration: 18.5,
        networkSpeedBytesPerSec: 4 * 1024 * 1024,
        droppedFrames: 2,
        fps: 23.98,
      );
      when(
        () => mockMediaHelper.getBestPlayUrl(
          any(),
          mediaSourceId: any(named: 'mediaSourceId'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => 'https://example.com/4k.mkv');

      final controller1 = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
        playerPersist: realPersist,
      );
      await controller1.setAspectMode(VideoAspectMode.ratio16x9);
      expect(controller1.aspectRatioOverride, closeTo(16 / 9, 0.001));
      expect(fakeBaseEngine.aspectOverrideCalls.last, '16:9');
      controller1.dispose();

      // 模拟重启新建 PlayerController，自动恢复上次记住的 16:9 画面比例
      final controller2 = PlayerController(
        videoEngine: mockVideoEngine,
        embyRepository: mockEmbyRepo,
        mediaHelper: mockMediaHelper,
        logger: mockLogger,
        connectivityService: connectivityService,
        playerPersist: realPersist,
      );
      await controller2.loadAndPlay(testItem);
      fakeBaseEngine.playingController.add(true);
      await tester.pump();
      expect(controller2.aspectMode, VideoAspectMode.ratio16x9);
      expect(controller2.aspectRatioOverride, closeTo(16 / 9, 0.001));

      // 开启 Stats for Nerds，校验异步采样更新
      controller2.setStatsEnabled(true);
      await tester.pump();
      expect(controller2.statsNotifier.value.resolutionLabel, '3840x2160');
      expect(controller2.statsNotifier.value.hwdecCurrent, 'mediacodec');

      // 渲染 Stats Overlay、FitMenu（含 5 个选项）与 Controls 锁屏防误触
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: Material(
            color: Colors.black,
            child: MultiProvider(
              providers: [
                BlocProvider<SettingsCubit>.value(value: mockSettingsCubit),
                ChangeNotifierProvider<PlayerController>.value(value: controller2),
              ],
              child: Stack(
                children: [
                  Positioned.fill(
                    child: MobilePlayerControls(
                      playerController: controller2,
                      title: 'Stats Test',
                      brightness: 0.5,
                      onBack: () {},
                      onPlaylistPressed: () {},
                      onDanmuToggle: ({danmuBtnLink}) async {},
                      onDanmuSettings: () {},
                      onDanmuSearch: null,
                      onRateMenuShow: () async {},
                      onAudioMenuShow: () async {},
                      onSubtitleMenuShow: () async {},
                      onVersionMenuShow: () async {},
                      onFitMenuShow: ({link}) async {},
                      onPipPressed: () {},
                      onCastPressed: (_) async {},
                      onBrightnessChanged: (_) {},
                      systemVolume: 0.5,
                      onSystemVolumeChanged: (_) {},
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 140,
                    child: MobilePlayerStatsOverlay(controller: controller2),
                  ),
                  Align(
                    alignment: Alignment.topRight,
                    child: MobilePlayerFitMenu(
                      currentMode: controller2.aspectMode,
                      onModeSelected: controller2.setAspectMode,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Stats 展示校验
      expect(find.text('3840x2160'), findsOneWidget);
      expect(find.text('hevc'), findsOneWidget);
      expect(find.text('mediacodec'), findsOneWidget);
      expect(find.text('4.0 MB/s'), findsOneWidget);

      // FitMenu 展示 5 档比例
      expect(find.text('16:9'), findsOneWidget);
      expect(find.text('原始比例'), findsOneWidget);

      // 锁定屏幕并测试防误触：锁屏后双击不产生 seekCalls 且显示提示气泡
      final seekBeforeLock = fakeBaseEngine.seekCalls.length;
      await tester.tap(find.byIcon(Icons.lock_open_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
      expect(find.text('屏幕已锁定，点击锁图标解锁'), findsOneWidget);

      await tester.tapAt(const Offset(700, 200));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(700, 200));
      await tester.pump(const Duration(milliseconds: 350));
      expect(fakeBaseEngine.seekCalls.length, seekBeforeLock);

      // 再次点击锁图标可正常解锁
      await tester.tap(find.byIcon(Icons.lock_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byIcon(Icons.lock_open_rounded), findsOneWidget);

      // 销毁前关闭 Stats 采集与耗尽隐藏定时器与锁屏提示气泡定时器
      controller2.setStatsEnabled(false);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
      controller2.dispose();
    });
  });
}
