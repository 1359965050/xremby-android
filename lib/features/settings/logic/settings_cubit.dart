import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/cache_manager_service.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/features/player/data/models/danmu_source.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(const SettingsState());

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = await PackageInfo.fromPlatform();

      // 检测上一次播放是否异常闪退
      final lastPlayActive = prefs.getBool('playback_active') ?? false;
      final lastPlayHwDec = prefs.getInt('playback_hwdec_mode') ?? -1;
      
      final int rawHwDec = prefs.getInt('hwdec') ?? 0;
      HwDecType hwDec = HwDecType.values[rawHwDec];
      bool showFallbackWarning = prefs.getBool('show_hwdec_fallback_warning') ?? false;
      
      if (lastPlayActive && lastPlayHwDec == HwDecType.mediacodec.index) {
        // 发生硬解崩溃闪退，回退到 autoSafe 并设置警告标志
        hwDec = HwDecType.autoSafe;
        await prefs.setInt('hwdec', HwDecType.autoSafe.index);
        await prefs.setBool('show_hwdec_fallback_warning', true);
        showFallbackWarning = true;
      }
      
      // 清除播放活动状态，防止重复触发
      await prefs.setBool('playback_active', false);

      // 全自动遍历并从 SharedPreferences 加载所有布尔值设置
      final loadedBoolSettings = <String, bool>{};
      for (final entry in state.boolSettings.entries) {
        loadedBoolSettings[entry.key] = prefs.getBool(entry.key) ?? entry.value;
      }

      emit(state.copyWith(
        isLoading: false,
        appVersion: packageInfo.version,
        serverUrl: prefs.getString('server_url') ?? '未连接',
        username: prefs.getString('username') ?? '未知用户',
        
        // 性能模式与硬解
        uiPerformanceMode: UiPerformanceMode.values[prefs.getInt('ui_performance_mode') ?? 0],
        hwDec: hwDec,
        showHwDecFallbackWarning: showFallbackWarning,
        
        // 播放相关数值
        fastForwardSeconds: prefs.getInt('fast_forward_seconds') ?? 10,
        fastBackwardSeconds: prefs.getInt('fast_backward_seconds') ?? 10,
        longPressRate: prefs.getDouble('long_press_rate') ?? 2.0,
        autoHideSeconds: prefs.getInt('auto_hide_seconds') ?? 5,

        // 首页与库
        carouselItemCount: prefs.getInt('carousel_item_count') ?? 5,
        
        // 缓存与弹幕源
        maxCacheSizeMb: prefs.getInt('max_cache_size') ?? 500,
        disabledDanmuLibraries: prefs.getStringList('disabled_danmu_libraries') ?? const [],
        danmuSources: (prefs.getStringList('danmu_sources') ?? [])
            .map((e) => DanmuSource.fromJson(jsonDecode(e) as Map<String, dynamic>))
            .toList(),
        disabledCarouselLibraries: prefs.getStringList('disabled_carousel_libraries') ?? const [],
        defaultDanmuSourceId: prefs.getString('default_danmu_source') ?? '',
        subAssOverride: prefs.getString('sub_ass_override') ?? 'no',
        
        // 统一注入自动加载的布尔设置映射
        boolSettings: loadedBoolSettings,
      ));

      // 异步计算缓存大小
      calculateCacheSize();
    } catch (e) {
      emit(state.copyWith(isLoading: false));
    }
  }

  // --- 补全 UI 依赖的方法 ---
  Future<void> updateHwDec(HwDecType value) async => _update('hwdec', value.index, (s) => s.copyWith(hwDec: value));
  
  Future<void> clearHwDecFallbackWarning() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('show_hwdec_fallback_warning');
    emit(state.copyWith(showHwDecFallbackWarning: false));
  }
  
  Future<void> toggleHistoryHidden(bool value) async => updateBoolSetting('is_history_section_hidden', value);
  Future<void> toggleEpisodeCountHidden(bool value) async => updateBoolSetting('is_episode_count_hidden', value);
  Future<void> toggleRatingHidden(bool value) async => updateBoolSetting('is_rating_hidden', value);
  Future<void> toggleCarousel(bool value) async => updateBoolSetting('is_carousel_enabled', value);
  Future<void> updateCarouselItemCount(int value) async => _update('carousel_item_count', value, (s) => s.copyWith(carouselItemCount: value));
  Future<void> toggleAutoCheckUpdate(bool value) async => updateBoolSetting('is_auto_check_update_enabled', value);
  Future<void> toggleAutoCleanCache(bool value) async => updateBoolSetting('auto_clean_cache', value);

  Future<void> toggleRememberDanmuSource(bool value) async => updateBoolSetting('remember_danmu_source', value);
  Future<void> setDefaultDanmuSource(String sourceId) async => _update('default_danmu_source', sourceId, (s) => s.copyWith(defaultDanmuSourceId: sourceId));

  Future<void> clearCacheCategory(String category) async {
    try {
      final db = locator<AppDatabase>();
      if (category == 'Images') {
        // 1. 清空图片缓存以及底层的 CacheObjects 数据库记录
        await locator<EmbyCacheManager>().emptyCache();
        
        // 2. 额外清理系统级临时目录 (放入后台 Isolate 避免阻塞 UI)
        final tempDir = await getTemporaryDirectory();
        await Isolate.run(() => _clearDirectoryContentsSync(tempDir.path));

        // 3. 异步调度 SQLite 碎片整理
        db.vacuum().catchError((_) {});
      } else if (category == 'Logs') {
        final appDir = await getApplicationDocumentsDirectory();
        final logsDirPath = '${appDir.path}/logs';
        await Isolate.run(() => _recreateDirectorySync(logsDirPath));
      } else if (category == 'Database') {
        // 1. 主动清理主数据库中占用大体积的临时缓存表，释放表级空间
        await db.clearApiCaches();
        await db.clearLocalItems();

        // 2. 安全清理其他无关的缓存数据库文件 (排除主 sqlite 数据库)
        final appDir = await getApplicationDocumentsDirectory();
        await Isolate.run(() => _clearExtraDbFilesSync(appDir.path));

        // 3. 底层异步调度 SQLite 碎片整理，彻底释放刚才清理的缓存空间
        db.vacuum().catchError((_) {});
      }
      await calculateCacheSize();
    } catch (_) {}
  }
  Future<void> addDanmuSource(DanmuSource source) async {
    final list = List<DanmuSource>.from(state.danmuSources)..add(source);
    await _saveDanmuSources(list);
  }

  Future<void> deleteDanmuSource(String id) async {
    final list = List<DanmuSource>.from(state.danmuSources)..removeWhere((e) => e.id == id);
    await _saveDanmuSources(list);
  }

  Future<void> updateDanmuSource(DanmuSource source) async {
    final list = state.danmuSources.map((e) => e.id == source.id ? source : e).toList();
    await _saveDanmuSources(list);
  }

  Future<void> _saveDanmuSources(List<DanmuSource> sources) async {
    final jsonList = sources.map((e) => jsonEncode(e.toJson())).toList();
    await _update('danmu_sources', jsonList, (s) => s.copyWith(danmuSources: sources));
  }
  Future<void> toggleDanmuLibrary(String id) async {
    final list = List<String>.from(state.disabledDanmuLibraries);
    if (list.contains(id)) {
      list.remove(id);
    } else {
      list.add(id);
    }
    await _update('disabled_danmu_libraries', list, (s) => s.copyWith(disabledDanmuLibraries: list));
  }

  Future<void> toggleCarouselLibrary(String id) async {
    final list = List<String>.from(state.disabledCarouselLibraries);
    if (list.contains(id)) {
      list.remove(id);
    } else {
      list.add(id);
    }
    await _update('disabled_carousel_libraries', list, (s) => s.copyWith(disabledCarouselLibraries: list));
  }
  
  Future<void> updateMaxCacheSize(int value) async => _update('max_cache_size', value, (s) => s.copyWith(maxCacheSizeMb: value));
  Future<void> updateUiPerformanceMode(UiPerformanceMode value) async => _update('ui_performance_mode', value.index, (s) => s.copyWith(uiPerformanceMode: value));

  // --- 播放设置相关 ---
  Future<void> updateFastForwardSeconds(int value) async => _update('fast_forward_seconds', value, (s) => s.copyWith(fastForwardSeconds: value));
  Future<void> updateFastBackwardSeconds(int value) async => _update('fast_backward_seconds', value, (s) => s.copyWith(fastBackwardSeconds: value));
  Future<void> updateLongPressRate(double value) async => _update('long_press_rate', value, (s) => s.copyWith(longPressRate: value));
  Future<void> togglePip(bool value) async => updateBoolSetting('is_pip_enabled', value);
  Future<void> toggleBackgroundPlayback(bool value) async =>
      updateBoolSetting('is_background_playback_enabled', value);
  Future<void> toggleCast(bool value) async => updateBoolSetting('is_cast_enabled', value);
  Future<void> togglePreloadNextEpisode(bool value) async => updateBoolSetting('is_preload_next_episode_enabled', value);
  Future<void> toggleSubtitleBlending(bool value) async => updateBoolSetting('is_subtitle_blending_enabled', value);
  Future<void> updateAutoHideSeconds(int value) async => _update('auto_hide_seconds', value, (s) => s.copyWith(autoHideSeconds: value));
  Future<void> toggleEmbeddedFonts(bool value) async => updateBoolSetting('is_embedded_fonts_enabled', value);
  Future<void> updateSubAssOverride(String value) async => _update('sub_ass_override', value, (s) => s.copyWith(subAssOverride: value));

  /// [统一开关持久化] 集中处理设置中所有开关（布尔值）的保存与状态同步。
  /// 以后若添加任何新的开关，只需在 state.boolSettings 的默认 Map 中定义其初始值即可，
  /// 无需在这里修改任何代码！调用 updateBoolSetting('key', value) 将会自动实现持久化与状态更新。
  Future<void> updateBoolSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);

    final updatedMap = Map<String, bool>.from(state.boolSettings)..[key] = value;
    emit(state.copyWith(boolSettings: updatedMap));
  }

  // 辅助方法
  Future<void> _update(String key, dynamic value, SettingsState Function(SettingsState) updater) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is double) {
      await prefs.setDouble(key, value);
    } else if (value is String) {
      await prefs.setString(key, value);
    } else if (value is List<String>) {
      await prefs.setStringList(key, value);
    }
    emit(updater(state));
  }

  Future<void> calculateCacheSize() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final appDir = await getApplicationDocumentsDirectory();
      final logsDir = Directory('${appDir.path}/logs');

      final sizes = await Future.wait<int>([
        _getDirSize(tempDir),
        _getDbSize(appDir),
        _getDirSize(logsDir),
      ]);
      final imageSize = sizes[0];
      final dbSize = sizes[1];
      final logSize = sizes[2];

      final total = imageSize + dbSize + logSize;

      emit(state.copyWith(
        cacheSizeStr: _formatSize(total),
        imageCacheSizeStr: _formatSize(imageSize),
        databaseSizeStr: _formatSize(dbSize),
        logSizeStr: _formatSize(logSize),
      ));
    } catch (e) {
      emit(state.copyWith(cacheSizeStr: '计算失败'));
    }
  }

  Future<int> _getDirSize(Directory dir) =>
      Isolate.run(() => _calculateDirSizeSync(dir.path));

  Future<int> _getDbSize(Directory dir) =>
      Isolate.run(() => _calculateDbSizeSync(dir.path));

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    final i = (log(bytes) / log(1024)).floor();
    return '${(bytes / pow(1024, i)).toStringAsFixed(1)} ${suffixes[i]}';
  }
}

int _calculateDirSizeSync(String dirPath) {
  int totalSize = 0;
  try {
    final dir = Directory(dirPath);
    if (dir.existsSync()) {
      final entities = dir.listSync(recursive: true, followLinks: false);
      for (final entity in entities) {
        if (entity is File) {
          try {
            totalSize += entity.lengthSync();
          } catch (_) {
            // 忽略单个文件访问错误
          }
        }
      }
    }
  } catch (_) {
    // 忽略目录访问错误
  }
  return totalSize;
}

int _calculateDbSizeSync(String dirPath) {
  int totalSize = 0;
  try {
    final dir = Directory(dirPath);
    if (dir.existsSync()) {
      final entities = dir.listSync(recursive: true, followLinks: false);
      for (final entity in entities) {
        if (entity is File && _isDbCacheFile(entity.path.toLowerCase())) {
          try {
            totalSize += entity.lengthSync();
          } catch (_) {
            // 忽略单个文件访问错误
          }
        }
      }
    }
  } catch (_) {
    // 忽略目录访问错误
  }
  return totalSize;
}

bool _isDbCacheFile(String lowerPath) =>
    lowerPath.endsWith('.db') ||
    lowerPath.endsWith('.isar') ||
    lowerPath.contains('isar_lock') ||
    lowerPath.endsWith('.bin') ||
    lowerPath.endsWith('.sqlite') ||
    lowerPath.endsWith('.sqlite-wal') ||
    lowerPath.endsWith('.sqlite-shm');

void _clearDirectoryContentsSync(String dirPath) {
  try {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return;
    for (final entity in dir.listSync()) {
      try {
        entity.deleteSync(recursive: true);
      } catch (_) {}
    }
  } catch (_) {}
}

void _recreateDirectorySync(String dirPath) {
  try {
    final dir = Directory(dirPath);
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
    dir.createSync(recursive: true);
  } catch (_) {}
}

void _clearExtraDbFilesSync(String dirPath) {
  try {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return;
    for (final entity in dir.listSync(recursive: true, followLinks: false)) {
      if (entity is File) {
        final path = entity.path.toLowerCase();
        if (!path.endsWith('app_database.sqlite') && _isDbCacheFile(path)) {
          try {
            entity.deleteSync();
          } catch (_) {}
        }
      }
    }
  } catch (_) {}
}
