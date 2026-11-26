import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/network/dio_client.dart';
import 'package:xremby/core/network/http_client.dart';
import 'package:xremby/core/services/cache_manager_service.dart';
import 'package:xremby/core/services/connectivity_service.dart';
import 'package:xremby/core/services/loading_service.dart';
import 'package:xremby/core/services/performance_service.dart';
import 'package:xremby/core/services/sync_manager.dart';
import 'package:xremby/core/services/update_service.dart';
import 'package:xremby/core/services/window_manager_service.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/data/repositories/library_repository.dart';
import 'package:xremby/data/repositories/media_repository.dart';
import 'package:xremby/data/services/audio/audio_service.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/services/home_layout_service.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/data/services/media_matcher_service.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/data/sources/remote/emby_api_client.dart';
import 'package:xremby/data/sources/remote/tmdb_api_client.dart';
import 'package:xremby/features/cast/cast_controller.dart';
import 'package:xremby/features/home/presentation/manager/home_bloc.dart';
import 'package:xremby/features/library/presentation/manager/library_bloc.dart';
import 'package:xremby/features/player/core/player_persist.dart';
import 'package:xremby/features/player/core/subtitle_style.dart';
import 'package:xremby/features/player/core/video_engine.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/shared/utils/logger.dart';

final locator = GetIt.instance;

/// [性能优化] 快速注册服务（不执行耗时初始化）
/// 此方法应在 main() 中同步调用或快速 await，确保 GetIt 容器可用
void setupServiceLocator() {
  // 1. 基础服务 (日志，偏好设置等)
  locator.registerLazySingleton(LogService.new);
  locator.registerLazySingleton(
    () => ConnectivityService(logger: locator<LogService>()),
  );
  locator.registerLazySingleton(PerformanceService.new);
  locator.registerLazySingleton(LoadingService.new);
  
  // 数据库 (Drift/SQLite)
  locator.registerLazySingleton(AppDatabase.new);

  // SharedPreferences 注册为异步单例，或在 initCoreServices 中初始化后注册
  // 为了不阻塞 main，我们这里先注册一个 Async 占位或推迟注册
  // 方案：改为在 initCoreServices 中注册实例，这里先不注册需要 await 的单例

  // 核心服务注册 (Lazy - 只有用到时才创建，但如果构造函数有耗时操作则需注意)
  locator.registerLazySingleton(AuthService.new);
  locator.registerLazySingleton(
    () => DioClient(
      authService: locator<AuthService>(),
      database: locator<AppDatabase>(),
      logger: locator<LogService>(),
    ),
  );
  locator.registerLazySingleton(HttpClient.new);
  locator.registerLazySingleton(MediaHelper.new);
  locator.registerLazySingleton(ServerManager.new);
  locator.registerLazySingleton(TmdbApiClient.new);

  locator.registerLazySingleton(
    () => EmbyRepository(locator<EmbyApiClient>(), locator<AuthService>()),
  );
  locator.registerLazySingleton(
    () => LibraryRepository(locator<EmbyApiClient>(), locator<AuthService>()),
  );
  locator.registerLazySingleton(
    () => MediaRepository(locator<EmbyApiClient>(), locator<AuthService>()),
  );


  locator.registerLazySingleton(
    () => MediaMatcherService(
      embyRepository: locator<EmbyRepository>(),
      tmdbApiClient: locator<TmdbApiClient>(),
    ),
  );

  locator.registerLazySingleton(ThemeManager.new);
  locator.registerLazySingleton(AppAudioService.new);
  locator.registerLazySingleton(UpdateService.new);
  locator.registerLazySingleton(WindowManagerService.new);
  locator.registerLazySingleton(SettingsCubit.new);
  locator.registerLazySingleton(() => HomeLayoutService(locator<SharedPreferences>()));

  locator.registerLazySingleton(
    () => EmbyCacheManager(logger: locator<LogService>()),
  );

  // 播放器模块
  locator.registerLazySingleton(
    () => SubtitleStyleService(logger: locator<LogService>()),
  );

  // PlayerPersist 需要 init，改为在 initBackgroundServices 中初始化
  // 这里注册一个未初始化的实例，或者使用 registerSingletonAsync
  // 为简单起见，我们保留 LazySingleton，但在使用前确保 init 被调用
  locator.registerLazySingleton(
    () => PlayerPersist(
      database: locator<AppDatabase>(),
      logger: locator<LogService>(),
    ),
  );

  // 仅在主 Isolate 中注册播放相关的重量级服务
  if (Isolate.current.debugName == 'main') {
    locator.registerSingleton(VideoEngine());

    locator.registerFactory(
      () => PlayerController(
        videoEngine: locator<VideoEngine>(),
        embyRepository: locator<EmbyRepository>(),
        mediaHelper: locator<MediaHelper>(),
        logger: locator<LogService>(),
      ),
    );
  }

  locator.registerLazySingleton(CastController.new);



  locator.registerFactory(
    () => LibraryBloc(
      libraryRepository: locator<LibraryRepository>(),
      logger: locator<LogService>(),
    ),
  );
  
  locator.registerFactory(
    () => HomeBloc(
      libraryRepository: locator<LibraryRepository>(),
      mediaRepository: locator<MediaRepository>(),
    ),
  );



  // EmbyApiClient - 虽然有 init，但构造函数是轻量的
  locator.registerLazySingleton(EmbyApiClient.new);


}

Completer<bool>? _initCompleter;

/// [性能优化] 核心服务初始化 - 必须在 Splash 期间完成
/// 返回 bool 表示是否已登录
Future<bool> initCoreServices() async {
  if (_initCompleter != null) {
    debugPrint('⏭️ [CoreInit] 核心服务正在初始化或已完成，跳过重复调用');
    return _initCompleter!.future;
  }
  _initCompleter = Completer<bool>();
  
  try {
    debugPrint('🚀 [CoreInit] 开始初始化核心服务...');
    final stopwatch = Stopwatch()..start();

    // 1. 初始化最基础项 (LogService)
    locator<LogService>().initialize();
    
    // 2. 并行加载其他基础项 (SharedPreferences)
    final baseInitResults = await Future.wait<dynamic>([
      SharedPreferences.getInstance(),
    ]);
    
    final prefs = baseInitResults[0] as SharedPreferences;
    debugPrint('🔧 SharedPreferences 已就绪');

    if (locator.isRegistered<SharedPreferences>()) {
      locator.unregister<SharedPreferences>();
    }
    locator.registerLazySingleton(() => prefs);

    // 2. 并行初始化第二梯队服务 (依赖 SharedPreferences 但互不依赖)
    // EmbyApiClient.init() 是瞬时的，AuthService.init() 负责恢复凭据
    // ThemeManager 和 SettingsCubit 负责加载 UI 配置
    debugPrint('🔧 正在并行初始化 AuthService, ThemeManager, SettingsCubit...');
    await Future.wait([
      locator<EmbyApiClient>().init(),
      locator<AuthService>().init(),
      locator<ThemeManager>().loadSettings(),
      locator<SettingsCubit>().loadSettings(),
    ]);

    // 3. 初始化 ServerManager (依赖 AuthService 的基础环境)
    // ServerManager 会根据已保存的服务器列表覆盖 AuthService 的凭据
    await locator<ServerManager>().init();
    final bool isLoggedIn = locator<ServerManager>().hasServers;

    stopwatch.stop();
    debugPrint('✅ [CoreInit] 核心服务初始化完成，耗时: ${stopwatch.elapsedMilliseconds}ms');
    
    final result = isLoggedIn;
    _initCompleter!.complete(result);
    return result;
  } catch (e, stack) {
    debugPrint('❌ [CoreInit] 核心服务初始化失败: $e');
    debugPrint('Stack: $stack');
    _initCompleter!.completeError(e, stack);
    _initCompleter = null; // 允许重试
    rethrow;
  }
}

/// [性能优化] 后台服务初始化 - 在 App 启动后悄悄运行
Future<void> initBackgroundServices() async {
  // 延时一点点，让 UI 先渲染完成
  await Future<void>.delayed(const Duration(milliseconds: 600));

  debugPrint('🚀 [BgInit] 开始并行初始化后台服务...');
  final swatch = Stopwatch()..start();

  // 并行执行后台任务
  await Future.wait([
    // 1. PlayerPersist (读数据库/文件)
    locator<PlayerPersist>().init().catchError((Object e) {
      debugPrint('⚠️ [BgInit] PlayerPersist failed: $e');
    }),

    // 2. 自动缓存清理
    _runAutoCacheCleanup().catchError((Object e) {
      debugPrint('⚠️ [BgInit] Auto Cache Cleanup failed: $e');
    }),

    // 3. 网络状态监控初始化
    locator<ConnectivityService>().initialize().catchError((Object e) {
      debugPrint('⚠️ [BgInit] ConnectivityService failed: $e');
    }),

    // 4. 插件预热 (如果将来有的话)
    Future<void>.value(),
  ]);

  // 启动离线播放进度自动同步监听
  SyncManager.instance.init();

  debugPrint('✅ [BgInit] 所有后台服务初始化完成，总耗时: ${swatch.elapsedMilliseconds}ms');
}

Future<void> _runAutoCacheCleanup() async {
  final prefs = locator.sharedPreferences;
  
  // 1. 全自动前置空间维护：读取设置的最大缓存容量并执行基于 LRU 算法的强制截断
  final int maxCacheSizeMb = prefs.getInt('max_cache_size') ?? 500;
  debugPrint('🧹 [BgInit] 正在执行基于 LRU 的前置空间检查，上限: ${maxCacheSizeMb}MB');
  await locator.cacheManager.enforceMaxCacheSize(maxSizeMB: maxCacheSizeMb);

  // 2. 清理过期（超过 30 天）缓存文件（若开启了自动清理）
  if (prefs.getBool('auto_clean_cache') ?? false) {
    debugPrint('🧹 [BgInit] 正在清理超过 30 天的过期文件...');
    await locator.cacheManager.cleanOldCache();
  }
}


extension ServiceLocatorExtension on GetIt {
  AuthService get authService => this<AuthService>();

  EmbyRepository get embyRepository => this<EmbyRepository>();
  LibraryRepository get libraryRepository => this<LibraryRepository>();
  MediaRepository get mediaRepository => this<MediaRepository>();
  HomeBloc get homeBloc => this<HomeBloc>();
  MediaHelper get mediaHelper => this<MediaHelper>();
  ThemeManager get themeManager => this<ThemeManager>();
  SharedPreferences get sharedPreferences => this<SharedPreferences>();
  LogService get logger => this<LogService>();
  ConnectivityService get connectivityService => this<ConnectivityService>();
  HttpClient get httpClient => this<HttpClient>();
  DioClient get dioClient => this<DioClient>();
  EmbyCacheManager get cacheManager => this<EmbyCacheManager>();
  ServerManager get serverManager => this<ServerManager>();
  PerformanceService get performance => this<PerformanceService>();

  // 模块化服务扩展
  SubtitleStyleService get subtitleStyleService => this<SubtitleStyleService>();
  VideoEngine get videoEngine => this<VideoEngine>();
  PlayerPersist get playerPersist => this<PlayerPersist>();
  CastController get castController => this<CastController>();

  // 媒体匹配服务
  MediaMatcherService get mediaMatcherService => this<MediaMatcherService>();

  // 数据库
  AppDatabase get database => this<AppDatabase>();

  SettingsCubit get settingsCubit => this<SettingsCubit>();
  UpdateService get updateService => this<UpdateService>();
  HomeLayoutService get homeLayoutService => this<HomeLayoutService>();
}
