import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/player/data/models/danmu_source.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// [修复版] UI 委托 - 补全所有设置页面按钮依赖的回调接口
class SettingsUIDelegate {
  const SettingsUIDelegate({
    @Deprecated('Use BlocBuilder state instead') required this.state,
    AppTheme? theme,
    required this.onHwDecChanged,
    required this.onMaxCacheSizeChanged,
    required this.onClearCacheCategory,
    required this.onHistorySectionToggled,
    // 补全业务回调
    this.onGeneralSettingsClicked,
    this.onMediaLibrarySettingsClicked,
    this.onPlaybackSettingsClicked,
    this.onDanmuSettingsClicked,
    this.onCacheSettingsClicked,
    this.onAboutClicked,
    this.onCheckUpdateClicked,
    this.onAutoCheckUpdateToggled,
    this.onAutoCleanCacheToggled,
    this.onEpisodeCountToggled,
    this.onRatingToggled,
    this.onUiPerformanceModeChanged,
    this.onCarouselLibrarySelected,
    this.onCarouselItemCountChanged,
    this.onFastForwardSecondsChanged,
    this.onLongPressRateChanged,
    this.onPipToggled,
    this.onBackgroundPlaybackToggled,
    this.onCastToggled,
    this.onPreloadNextEpisodeToggled,
    this.onSubtitleBlendingToggled,
    this.onAutoHideSecondsChanged,
    this.onEmbeddedFontsToggled,
    this.onSubAssOverrideChanged,
    this.onCarouselToggled,
    this.onCarouselLibraryToggled,
    this.onDanmuLibraryToggled,
    this.onFastBackwardSecondsChanged,
    this.onRememberDanmuSourceToggled,
    this.onDefaultDanmuSourceChanged,
    this.onAddDanmuSource,
    this.onUpdateDanmuSource,
    this.onDeleteDanmuSource,
    this.isMobile = true,
  }) : _theme = theme;

  @Deprecated('Use BlocBuilder state instead')
  final SettingsState state;
  final AppTheme? _theme;
  AppTheme get theme => _theme ?? locator<ThemeManager>().current;

  final ValueChanged<HwDecType> onHwDecChanged;
  final ValueChanged<int> onMaxCacheSizeChanged;
  final ValueChanged<String> onClearCacheCategory;
  final ValueChanged<bool> onHistorySectionToggled;

  // 业务跳转与控制回调
  final VoidCallback? onGeneralSettingsClicked;
  final VoidCallback? onMediaLibrarySettingsClicked;
  final VoidCallback? onPlaybackSettingsClicked;
  final VoidCallback? onDanmuSettingsClicked;
  final VoidCallback? onCacheSettingsClicked;
  final VoidCallback? onAboutClicked;
  final VoidCallback? onCheckUpdateClicked;
  final ValueChanged<bool>? onAutoCheckUpdateToggled;
  final ValueChanged<bool>? onAutoCleanCacheToggled;
  final ValueChanged<bool>? onEpisodeCountToggled;
  final ValueChanged<bool>? onRatingToggled;
  final ValueChanged<UiPerformanceMode>? onUiPerformanceModeChanged;
  final VoidCallback? onCarouselLibrarySelected;
  final ValueChanged<int>? onCarouselItemCountChanged;
  
  final ValueChanged<int>? onFastForwardSecondsChanged;
  final ValueChanged<double>? onLongPressRateChanged;
  final ValueChanged<bool>? onPipToggled;
  final ValueChanged<bool>? onBackgroundPlaybackToggled;
  final ValueChanged<bool>? onCastToggled;
  final ValueChanged<bool>? onPreloadNextEpisodeToggled;
  final ValueChanged<bool>? onSubtitleBlendingToggled;
  final ValueChanged<int>? onAutoHideSecondsChanged;
  final ValueChanged<bool>? onEmbeddedFontsToggled;
  final ValueChanged<String>? onSubAssOverrideChanged;

  final ValueChanged<bool>? onCarouselToggled;
  final ValueChanged<String>? onCarouselLibraryToggled;
  final ValueChanged<String>? onDanmuLibraryToggled;
  final ValueChanged<int>? onFastBackwardSecondsChanged;
  final ValueChanged<bool>? onRememberDanmuSourceToggled;
  final ValueChanged<String>? onDefaultDanmuSourceChanged;
  final ValueChanged<DanmuSource>? onAddDanmuSource;
  final ValueChanged<DanmuSource>? onUpdateDanmuSource;
  final ValueChanged<String>? onDeleteDanmuSource;
  
  final bool isMobile;
}
