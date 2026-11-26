import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/update_service.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/dialogs/update_dialog.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDio mockDio;
  late SharedPreferences prefs;
  late Directory tempDir;

  setUpAll(() {
    registerFallbackValue(Options());
    registerFallbackValue(CancelToken());
  });

  setUp(() async {
    await locator.reset();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    mockDio = _MockDio();
    tempDir = await Directory.systemTemp.createTemp('xremby_update_test_');
    locator.registerSingleton<SharedPreferences>(prefs);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  UpdateService createService({
    List<String> abis = const ['arm64-v8a', 'armeabi-v7a'],
    String version = '1.3.4',
  }) =>
      UpdateService(
        dio: mockDio,
        prefs: prefs,
        currentVersionLoader: () async => version,
        supportedAbisLoader: () async => abis,
        tempDirLoader: () async => tempDir,
      );

  group('UpdateService 仓库配置与镜像源回退测试', () {
    test('仓库常量指向 1359965050/xremby-android 且镜像前缀映射不重复套壳', () {
      expect(
        UpdateService.releasesApiUrl,
        'https://api.github.com/repos/1359965050/xremby-android/releases/latest',
      );
      expect(
        UpdateService.releasesLatestPageUrl,
        'https://github.com/1359965050/xremby-android/releases/latest',
      );

      const mirror = UpdateMirror(
        id: 'ghproxy_com',
        name: 'gh-proxy.com',
        prefix: 'https://gh-proxy.com/',
      );
      const alreadyMirrored =
          'https://github.chenc.dev/https://github.com/1359965050/xremby-android/releases/download/v1.3.5/app-arm64-v8a-release.apk';
      expect(
        mirror.resolveUrl(alreadyMirrored),
        'https://gh-proxy.com/https://github.com/1359965050/xremby-android/releases/download/v1.3.5/app-arm64-v8a-release.apk',
      );

      const direct = UpdateMirror(
        id: UpdateService.directMirrorId,
        name: 'GitHub Direct',
        prefix: '',
      );
      expect(
        direct.resolveUrl(alreadyMirrored),
        'https://github.com/1359965050/xremby-android/releases/download/v1.3.5/app-arm64-v8a-release.apk',
      );
    });

    test('selectBestApkAsset 按设备 ABI 优先选择对应分包 APK', () {
      final assets = [
        {
          'name': 'app-armeabi-v7a-release.apk',
          'browser_download_url': 'https://github.com/a/b/v7a.apk',
        },
        {
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': 'https://github.com/a/b/v8a.apk',
        },
        {
          'name': 'app-x86_64-release.apk',
          'browser_download_url': 'https://github.com/a/b/x64.apk',
        },
      ];

      final v7aMatch = UpdateService.selectBestApkAsset(
        assets,
        const ['armeabi-v7a'],
      );
      expect(v7aMatch?['name'], 'app-armeabi-v7a-release.apk');

      final v8aMatch = UpdateService.selectBestApkAsset(
        assets,
        const ['arm64-v8a', 'armeabi-v7a'],
      );
      expect(v8aMatch?['name'], 'app-arm64-v8a-release.apk');
    });

    test('checkUpdate：GitHub API 直连失败时自动回退镜像 API 并记忆节点', () async {
      final service = createService(abis: const ['armeabi-v7a']);
      final requestedUrls = <String>[];

      when(
        () => mockDio.get<Map<String, dynamic>>(
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer((inv) async {
        final url = inv.positionalArguments[0] as String;
        requestedUrls.add(url);
        if (url == UpdateService.releasesApiUrl) {
          throw DioException(
            requestOptions: RequestOptions(path: url),
            type: DioExceptionType.connectionTimeout,
          );
        }
        if (url.startsWith('https://gh-proxy.com/')) {
          return Response<Map<String, dynamic>>(
            requestOptions: RequestOptions(path: url),
            statusCode: 200,
            data: {
              'tag_name': 'v1.4.0',
              'body': '新增镜像源回退支持',
              'assets': [
                {
                  'name': 'app-arm64-v8a-release.apk',
                  'browser_download_url':
                      'https://github.com/1359965050/xremby-android/releases/download/v1.4.0/app-arm64-v8a-release.apk',
                },
                {
                  'name': 'app-armeabi-v7a-release.apk',
                  'browser_download_url':
                      'https://github.com/1359965050/xremby-android/releases/download/v1.4.0/app-armeabi-v7a-release.apk',
                },
              ],
            },
          );
        }
        throw DioException(requestOptions: RequestOptions(path: url));
      });

      final info = await service.checkUpdate();
      expect(info, isNotNull);
      expect(info!.hasUpdate, isTrue);
      expect(info.latestVersion, '1.4.0');
      expect(
        info.downloadUrl,
        'https://github.com/1359965050/xremby-android/releases/download/v1.4.0/app-armeabi-v7a-release.apk',
      );
      expect(info.resolvedMirrorId, 'ghproxy_com');
      expect(service.lastWorkingMirrorId, 'ghproxy_com');
      expect(requestedUrls.first, UpdateService.releasesApiUrl);
    });

    test('checkUpdate：全部 API 节点失败时自动回退至 Releases Atom + 资产页解析', () async {
      final service = createService(abis: const ['arm64-v8a']);

      when(
        () => mockDio.get<Map<String, dynamic>>(
          any(),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(requestOptions: RequestOptions(path: 'api')),
      );

      when(
        () => mockDio.get<String>(
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer((inv) async {
        final url = inv.positionalArguments[0] as String;
        if (url ==
            'https://gh.llkk.cc/https://github.com/1359965050/xremby-android/releases.atom') {
          return Response<String>(
            requestOptions: RequestOptions(path: url),
            statusCode: 200,
            data:
                '<feed><entry><link href="/1359965050/xremby-android/releases/tag/v1.5.0"/></entry></feed>',
          );
        }
        if (url ==
            'https://gh.llkk.cc/https://github.com/1359965050/xremby-android/releases/expanded_assets/v1.5.0') {
          return Response<String>(
            requestOptions: RequestOptions(path: url),
            statusCode: 200,
            data:
                '<a href="/1359965050/xremby-android/releases/download/v1.5.0/app-arm64-v8a-release.apk">apk</a>',
          );
        }
        throw DioException(requestOptions: RequestOptions(path: url));
      });

      final info = await service.checkUpdate();
      expect(info, isNotNull);
      expect(info!.hasUpdate, isTrue);
      expect(info.latestVersion, '1.5.0');
      expect(info.resolvedMirrorId, 'gh_llkk');
      expect(
        info.downloadUrl,
        'https://github.com/1359965050/xremby-android/releases/download/v1.5.0/app-arm64-v8a-release.apk',
      );
    });

    test('downloadUpdate：主镜像失败自动顺延回退，成功后持久化节点并在下次置顶', () async {
      final service = createService();
      final attemptedMirrors = <String>[];

      when(
        () => mockDio.download(
          any(),
          any<dynamic>(),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((inv) async {
        final url = inv.positionalArguments[0] as String;
        final savePath = inv.positionalArguments[1] as String;
        if (url.startsWith('https://gh.llkk.cc/')) {
          File(savePath).writeAsBytesSync([1, 2, 3, 4]);
          final onProgress =
              inv.namedArguments[#onReceiveProgress] as ProgressCallback?;
          onProgress?.call(4, 4);
          return Response<dynamic>(
            requestOptions: RequestOptions(path: url),
            statusCode: 200,
          );
        }
        throw DioException(
          requestOptions: RequestOptions(path: url),
          type: DioExceptionType.connectionError,
        );
      });

      final l10n = lookupAppLocalizations(const Locale('zh'));
      String? completedPath;
      String? errorMsg;

      await service.downloadUpdate(
        url:
            'https://github.com/1359965050/xremby-android/releases/download/v1.4.0/app-arm64-v8a-release.apk',
        fileName: 'xremby-1.4.0.apk',
        l10n: l10n,
        onMirrorAttempt: (mirror, attempt, total) {
          attemptedMirrors.add(mirror.id);
        },
        onProgress: (_) {},
        onCompleted: (path) => completedPath = path,
        onError: (err) => errorMsg = err,
      );

      expect(errorMsg, isNull);
      expect(completedPath, isNotNull);
      expect(File(completedPath!).existsSync(), isTrue);
      expect(attemptedMirrors, ['ghproxy_com', 'gh_llkk']);
      expect(service.lastWorkingMirrorId, 'gh_llkk');
      expect(service.buildCandidateMirrors().first.id, 'gh_llkk');
    });

    test('downloadUpdate：用户手动 CancelToken 中断后立即停止回退不报错', () async {
      final service = createService();
      final cancelToken = CancelToken();
      final attemptedMirrors = <String>[];
      var cancelledCalled = false;
      String? errorMsg;

      when(
        () => mockDio.download(
          any(),
          any<dynamic>(),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((inv) async {
        final token = inv.namedArguments[#cancelToken] as CancelToken?;
        token?.cancel();
        throw DioException(
          requestOptions: RequestOptions(path: inv.positionalArguments[0] as String),
          type: DioExceptionType.cancel,
        );
      });

      await service.downloadUpdate(
        url:
            'https://github.com/1359965050/xremby-android/releases/download/v1.4.0/app-arm64-v8a-release.apk',
        fileName: 'xremby-1.4.0.apk',
        l10n: lookupAppLocalizations(const Locale('zh')),
        cancelToken: cancelToken,
        onMirrorAttempt: (mirror, _, _) => attemptedMirrors.add(mirror.id),
        onProgress: (_) {},
        onCompleted: (_) {},
        onCancelled: () => cancelledCalled = true,
        onError: (err) => errorMsg = err,
      );

      expect(cancelledCalled, isTrue);
      expect(errorMsg, isNull);
      expect(attemptedMirrors.length, 1);
    });

    testWidgets('UpdateDialog 支持切换更新镜像源、显示当前回退节点并响应完成回调',
        (tester) async {
      final service = createService();
      locator.registerSingleton<UpdateService>(service);
      locator.registerSingleton<ThemeManager>(ThemeManager());

      when(
        () => mockDio.download(
          any(),
          any<dynamic>(),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((inv) async {
        final url = inv.positionalArguments[0] as String;
        final savePath = inv.positionalArguments[1] as String;
        File(savePath).writeAsBytesSync([9, 9, 9]);
        final onProgress =
            inv.namedArguments[#onReceiveProgress] as ProgressCallback?;
        onProgress?.call(3, 3);
        return Response<dynamic>(
          requestOptions: RequestOptions(path: url),
          statusCode: 200,
        );
      });

      final info = UpdateInfo(
        hasUpdate: true,
        latestVersion: '1.4.0',
        currentVersion: '1.3.4',
        downloadUrl:
            'https://github.com/1359965050/xremby-android/releases/download/v1.4.0/app-arm64-v8a-release.apk',
        releaseNotes: '修复已知问题',
        resolvedMirrorId: 'ghproxy_com',
        resolvedMirrorName: 'gh-proxy.com',
      );

      String? installedPath;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: Scaffold(
            body: UpdateDialog(
              updateInfo: info,
              onInstallApk: (path) async => installedPath = path,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('更新源: gh-proxy.com'), findsOneWidget);
      expect(find.text('自动（智能回退）'), findsOneWidget);

      // 打开镜像选择器并选择 GitHub 官方直连
      await tester.tap(find.text('更新镜像源'));
      await tester.pumpAndSettle();
      expect(find.text('选择更新镜像源'), findsOneWidget);

      final directFinder = find.text('GitHub 官方直连');
      await tester.ensureVisible(directFinder);
      await tester.pumpAndSettle();
      await tester.tap(directFinder);
      await tester.pumpAndSettle();
      expect(service.preferredMirrorId, UpdateService.directMirrorId);
      expect(find.text('GitHub 官方直连'), findsOneWidget);

      // 开始下载并完成回调
      await tester.tap(find.text('立即更新'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(installedPath, isNotNull);
      expect(find.text('下载完成，准备启动安装'), findsOneWidget);
    });
  });
}
