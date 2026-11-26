import 'package:equatable/equatable.dart';
import 'package:xremby/features/player/data/models/danmu_source.dart';

enum HwDecType { autoSafe, mediacodec, no }
enum UiPerformanceMode { high, balanced, extremePerformance }

/// [修复版] 设置状态 - 仅保留业务核心，剔除实验性干扰项
class SettingsState extends Equatable {
  const SettingsState({
    this.isLoading = true,
    this.errorMessage,
    this.defaultDanmuSourceId = '',
    this.danmuSources = const [],
    this.fastForwardSeconds = 10,
    this.fastBackwardSeconds = 10,
    this.longPressRate = 2.0,
    this.disabledDanmuLibraries = const [],
    this.disabledCarouselLibraries = const [],
    this.hwDec = HwDecType.autoSafe,
    this.maxCacheSizeMb = 500,
    this.autoHideSeconds = 5,
    this.carouselItemCount = 5,
    this.uiPerformanceMode = UiPerformanceMode.high,
    this.serverUrl = '未连接',
    this.username = '未知用户',
    this.appVersion = '1.0.0',
    this.cacheSizeStr = '计算中...',
    this.imageCacheSizeStr = '0 B',
    this.databaseSizeStr = '0 B',
    this.logSizeStr = '0 B',
    this.cleaningStatus = const {},
    this.subAssOverride = 'no',
    this.boolSettings = const {
      'is_history_section_hidden': false,
      'is_episode_count_hidden': false,
      'is_rating_hidden': false,
      'is_carousel_enabled': true,
      'is_auto_check_update_enabled': true,
      'auto_clean_cache': false,
      'remember_danmu_source': false,
      'is_background_playback_enabled': true,
      'is_pip_enabled': true,
      'is_cast_enabled': true,
      'is_preload_next_episode_enabled': true,
      'is_subtitle_blending_enabled': true,
      'is_embedded_fonts_enabled': true,
    },
    this.showHwDecFallbackWarning = false,
  });

  final bool showHwDecFallbackWarning;
  final bool isLoading;
  final String? errorMessage;
  final String defaultDanmuSourceId;
  final List<DanmuSource> danmuSources;
  final int fastForwardSeconds;
  final int fastBackwardSeconds;
  final double longPressRate;
  final List<String> disabledDanmuLibraries;
  final List<String> disabledCarouselLibraries;
  final HwDecType hwDec;
  final int maxCacheSizeMb;
  final int autoHideSeconds;
  final int carouselItemCount;
  final UiPerformanceMode uiPerformanceMode;
  final String serverUrl;
  final String username;
  final String appVersion;
  final String cacheSizeStr;
  final String imageCacheSizeStr;
  final String databaseSizeStr;
  final String logSizeStr;
  final Map<String, bool> cleaningStatus;
  final String subAssOverride;
  
  /// 统一的布尔设置映射，所有开关的状态都在这里承载。
  final Map<String, bool> boolSettings;

  // 向后兼容的布尔属性便捷 Getter
  bool get autoCleanCache => boolSettings['auto_clean_cache'] ?? false;
  bool get isRememberDanmuSourceEnabled => boolSettings['remember_danmu_source'] ?? false;
  bool get isAutoCheckUpdateEnabled => boolSettings['is_auto_check_update_enabled'] ?? true;
  bool get isBackgroundPlaybackEnabled =>
      boolSettings['is_background_playback_enabled'] ?? true;
  bool get isPipEnabled => boolSettings['is_pip_enabled'] ?? true;
  bool get isCastEnabled => boolSettings['is_cast_enabled'] ?? true;
  bool get isCarouselEnabled => boolSettings['is_carousel_enabled'] ?? true;
  bool get isHistorySectionHidden => boolSettings['is_history_section_hidden'] ?? false;
  bool get isEpisodeCountHidden => boolSettings['is_episode_count_hidden'] ?? false;
  bool get isRatingHidden => boolSettings['is_rating_hidden'] ?? false;
  bool get isSubtitleBlendingEnabled => boolSettings['is_subtitle_blending_enabled'] ?? true;
  bool get isEmbeddedFontsEnabled => boolSettings['is_embedded_fonts_enabled'] ?? true;
  bool get isPreloadNextEpisodeEnabled => boolSettings['is_preload_next_episode_enabled'] ?? true;

  SettingsState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool? autoCleanCache,
    bool? rememberDanmuSource,
    String? defaultDanmuSourceId,
    List<DanmuSource>? danmuSources,
    bool? isAutoCheckUpdateEnabled,
    int? fastForwardSeconds,
    int? fastBackwardSeconds,
    double? longPressRate,
    List<String>? disabledDanmuLibraries,
    List<String>? disabledCarouselLibraries,
    HwDecType? hwDec,
    int? maxCacheSizeMb,
    int? autoHideSeconds,
    bool? isPipEnabled,
    bool? isBackgroundPlaybackEnabled,
    bool? isCastEnabled,
    bool? isCarouselEnabled,
    int? carouselItemCount,
    UiPerformanceMode? uiPerformanceMode,
    bool? isHistorySectionHidden,
    bool? isEpisodeCountHidden,
    bool? isRatingHidden,
    String? serverUrl,
    String? username,
    String? appVersion,
    String? cacheSizeStr,
    String? imageCacheSizeStr,
    String? databaseSizeStr,
    String? logSizeStr,
    Map<String, bool>? cleaningStatus,
    bool? isSubtitleBlendingEnabled,
    bool? isEmbeddedFontsEnabled,
    bool? isPreloadNextEpisodeEnabled,
    String? subAssOverride,
    bool? showHwDecFallbackWarning,
    Map<String, bool>? boolSettings,
  }) {
    // 构造合并后的新 boolSettings
    final updatedBoolSettings = Map<String, bool>.from(boolSettings ?? this.boolSettings);
    if (autoCleanCache != null) updatedBoolSettings['auto_clean_cache'] = autoCleanCache;
    if (rememberDanmuSource != null) updatedBoolSettings['remember_danmu_source'] = rememberDanmuSource;
    if (isAutoCheckUpdateEnabled != null) updatedBoolSettings['is_auto_check_update_enabled'] = isAutoCheckUpdateEnabled;
    if (isPipEnabled != null) updatedBoolSettings['is_pip_enabled'] = isPipEnabled;
    if (isBackgroundPlaybackEnabled != null) {
      updatedBoolSettings['is_background_playback_enabled'] =
          isBackgroundPlaybackEnabled;
    }
    if (isCastEnabled != null) updatedBoolSettings['is_cast_enabled'] = isCastEnabled;
    if (isCarouselEnabled != null) updatedBoolSettings['is_carousel_enabled'] = isCarouselEnabled;
    if (isHistorySectionHidden != null) updatedBoolSettings['is_history_section_hidden'] = isHistorySectionHidden;
    if (isEpisodeCountHidden != null) updatedBoolSettings['is_episode_count_hidden'] = isEpisodeCountHidden;
    if (isRatingHidden != null) updatedBoolSettings['is_rating_hidden'] = isRatingHidden;
    if (isSubtitleBlendingEnabled != null) updatedBoolSettings['is_subtitle_blending_enabled'] = isSubtitleBlendingEnabled;
    if (isEmbeddedFontsEnabled != null) updatedBoolSettings['is_embedded_fonts_enabled'] = isEmbeddedFontsEnabled;
    if (isPreloadNextEpisodeEnabled != null) updatedBoolSettings['is_preload_next_episode_enabled'] = isPreloadNextEpisodeEnabled;

    return SettingsState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      defaultDanmuSourceId: defaultDanmuSourceId ?? this.defaultDanmuSourceId,
      danmuSources: danmuSources ?? this.danmuSources,
      fastForwardSeconds: fastForwardSeconds ?? this.fastForwardSeconds,
      fastBackwardSeconds: fastBackwardSeconds ?? this.fastBackwardSeconds,
      longPressRate: longPressRate ?? this.longPressRate,
      disabledDanmuLibraries: disabledDanmuLibraries ?? this.disabledDanmuLibraries,
      disabledCarouselLibraries: disabledCarouselLibraries ?? this.disabledCarouselLibraries,
      hwDec: hwDec ?? this.hwDec,
      maxCacheSizeMb: maxCacheSizeMb ?? this.maxCacheSizeMb,
      autoHideSeconds: autoHideSeconds ?? this.autoHideSeconds,
      carouselItemCount: carouselItemCount ?? this.carouselItemCount,
      uiPerformanceMode: uiPerformanceMode ?? this.uiPerformanceMode,
      serverUrl: serverUrl ?? this.serverUrl,
      username: username ?? this.username,
      appVersion: appVersion ?? this.appVersion,
      cacheSizeStr: cacheSizeStr ?? this.cacheSizeStr,
      imageCacheSizeStr: imageCacheSizeStr ?? this.imageCacheSizeStr,
      databaseSizeStr: databaseSizeStr ?? this.databaseSizeStr,
      logSizeStr: logSizeStr ?? this.logSizeStr,
      cleaningStatus: cleaningStatus ?? this.cleaningStatus,
      subAssOverride: subAssOverride ?? this.subAssOverride,
      showHwDecFallbackWarning: showHwDecFallbackWarning ?? this.showHwDecFallbackWarning,
      boolSettings: updatedBoolSettings,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        errorMessage,
        defaultDanmuSourceId,
        danmuSources,
        fastForwardSeconds,
        fastBackwardSeconds,
        longPressRate,
        disabledDanmuLibraries,
        disabledCarouselLibraries,
        hwDec,
        maxCacheSizeMb,
        autoHideSeconds,
        carouselItemCount,
        uiPerformanceMode,
        serverUrl,
        username,
        appVersion,
        cacheSizeStr,
        imageCacheSizeStr,
        databaseSizeStr,
        logSizeStr,
        cleaningStatus,
        subAssOverride,
        showHwDecFallbackWarning,
        boolSettings, // Equatable 将自动做 Map 的内容深度值比较
      ];
}
