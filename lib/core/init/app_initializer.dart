// ignore_for_file: directives_ordering
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/error/error_tracker.dart';
import 'package:xremby/core/services/pip_service.dart';
import 'package:xremby/features/player/data/services/danmu_settings.dart';
import 'package:xremby/shared/utils/logger.dart';

final class StartupGuard {
  static bool _initialized = false;
  static int? _firstIsolateHash;

  static bool checkAndSet() {
    if (_initialized) return true;
    _initialized = true;
    _firstIsolateHash = Isolate.current.hashCode;
    return false;
  }

  static int? get firstIsolateHash => _firstIsolateHash;
}

/// 负责应用启动前的各种底层库和环境初始化 (移动端专用)
class AppInitializer {
  static const String _mainIsolatePortName = 'xremby_main_isolate_port';

  /// 预启动检查与初始化
  static Future<bool> preRun() async {
    WidgetsFlutterBinding.ensureInitialized();

    if (!_checkIsolateAndRegisterAsMain()) {
      return false; 
    }

    LogService().initialize();
    LogService().v('日志服务已初始化', tag: 'AppInitializer');

    debugPrint('========================================');
    debugPrint('🚀 xremby 正在启动 (Mobile Mode)...');
    debugPrint('========================================');

    _setupImageCache();
    await _initErrorTracker();

    FlutterError.onError = handleFlutterError;
    PlatformDispatcher.instance.onError = _handlePlatformError;

    _initMediaKit();
    debugPrint('✅ MediaKit 初始化完成');
    PipService.init();
    debugPrint('✅ PipService 初始化完成');

    try {
      debugPrint('🔧 正在设置服务定位器...');
      setupServiceLocator();
      debugPrint('✅ 服务定位器设置完成');
      
      final prefs = await SharedPreferences.getInstance();
      if (!locator.isRegistered<SharedPreferences>()) {
        locator.registerSingleton<SharedPreferences>(prefs);
      }



      await DanmuSettings.ensureInitialized();
    } catch (e, stack) {
      LogService().e('Critical Initialization Error', error: e, stackTrace: stack, tag: 'AppInitializer');
    }

    await _setupSystemUI();
    return true;
  }

  static bool _checkIsolateAndRegisterAsMain() {
    final bool alreadyHasMain = IsolateNameServer.lookupPortByName(_mainIsolatePortName) != null;
    final bool hasView = PlatformDispatcher.instance.views.isNotEmpty;

    // 如果我们没有 View，且已经有主 Isolate，那我们就作为辅助 Isolate (例如后台任务)
    if (!hasView && alreadyHasMain) {
      setupServiceLocator();
      return false;
    }

    // 如果我们有 View，无论是否已经有记录，我们都强制接管 (处理热重启残留)
    if (hasView) {
      if (alreadyHasMain) {
        IsolateNameServer.removePortNameMapping(_mainIsolatePortName);
      }
      
      IsolateNameServer.registerPortWithName(
        ReceivePort().sendPort,
        _mainIsolatePortName,
      );
    }

    if (StartupGuard.checkAndSet()) {
      return false;
    }

    return true;
  }

  static void _setupImageCache() {
    PaintingBinding.instance.imageCache.maximumSizeBytes = 1024 * 1024 * 150;
    PaintingBinding.instance.imageCache.maximumSize = 200;
  }

  static Future<void> _initErrorTracker() async {
    await ErrorTracker.initialize();
  }

  static void _initMediaKit() {
    MediaKit.ensureInitialized();
  }

  static Future<void> _setupSystemUI() async {
    // 强制竖屏初始化 (播放器内会自动切换)
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Android 特有优化
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        final bool isX86 = androidInfo.supportedAbis.any((abi) => abi.toLowerCase().contains('x86'));
        
        if (!isX86) {
          await FlutterDisplayMode.setHighRefreshRate();
        }
      } catch (e) {
        debugPrint('无法设置高刷新率: $e');
      }

      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      );
    }
  }

  static void handleGlobalError(Object error, StackTrace stack) {
    debugPrint('Unhandled Error in Zone: $error\n$stack');
    try {
      locator<LogService>().e(
        'Unhandled Error',
        error: error,
        stackTrace: stack,
        tag: 'GlobalErrorHandler',
      );
    } catch (_) {}
  }

  static void handleFlutterError(FlutterErrorDetails details) {
    FlutterError.presentError(details);
    try {
      locator<LogService>().e(
        'Flutter Framework Error',
        error: details.exception,
        stackTrace: details.stack,
        tag: 'GlobalErrorHandler',
      );
    } catch (_) {}
  }

  static bool _handlePlatformError(Object error, StackTrace stack) {
    try {
      locator<LogService>().e(
        'Platform Error',
        error: error,
        stackTrace: stack,
        tag: 'GlobalErrorHandler',
      );
    } catch (_) {}
    return true;
  }
}
