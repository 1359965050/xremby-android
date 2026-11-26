import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/mobile/settings_mobile_view.dart';
import 'package:xremby/features/settings/presentation/pages/about_page.dart';
import 'package:xremby/features/settings/presentation/pages/cache_settings_page.dart';
import 'package:xremby/features/settings/presentation/pages/carousel_library_selector_page.dart';
import 'package:xremby/features/settings/presentation/pages/danmu_settings_page.dart';
import 'package:xremby/features/settings/presentation/pages/general_settings_page.dart';
import 'package:xremby/features/settings/presentation/pages/media_library_settings_page.dart';
import 'package:xremby/features/settings/presentation/pages/playback_settings_page.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 极致纯净版设置入口 - 已修复二级界面导航及类型安全问题
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final themeManager = locator<ThemeManager>();

          return BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, state) {
              final delegate = SettingsUIDelegate(
                state: state,
                theme: themeManager.current,
                onHwDecChanged: (v) =>
                    context.read<SettingsCubit>().updateHwDec(v),
                onClearCacheCategory: (v) =>
                    context.read<SettingsCubit>().clearCacheCategory(v),
                onMaxCacheSizeChanged: (v) =>
                    context.read<SettingsCubit>().updateMaxCacheSize(v),
                onHistorySectionToggled: (v) =>
                    context.read<SettingsCubit>().toggleHistoryHidden(v),
                onEpisodeCountToggled: (v) =>
                    context.read<SettingsCubit>().toggleEpisodeCountHidden(v),
                onRatingToggled: (v) =>
                    context.read<SettingsCubit>().toggleRatingHidden(v),
                onUiPerformanceModeChanged: (v) =>
                    context.read<SettingsCubit>().updateUiPerformanceMode(v),
                onAutoCleanCacheToggled: (v) =>
                    context.read<SettingsCubit>().toggleAutoCleanCache(v),
                onAutoCheckUpdateToggled: (v) =>
                    context.read<SettingsCubit>().toggleAutoCheckUpdate(v),
                onCarouselToggled: (v) =>
                    context.read<SettingsCubit>().toggleCarousel(v),
                onCarouselLibraryToggled: (v) =>
                    context.read<SettingsCubit>().toggleCarouselLibrary(v),
                onDanmuLibraryToggled: (v) =>
                    context.read<SettingsCubit>().toggleDanmuLibrary(v),
                onFastBackwardSecondsChanged: (v) =>
                    context.read<SettingsCubit>().updateFastBackwardSeconds(v),
                onRememberDanmuSourceToggled: (v) =>
                    context.read<SettingsCubit>().toggleRememberDanmuSource(v),
                onDefaultDanmuSourceChanged: (v) =>
                    context.read<SettingsCubit>().setDefaultDanmuSource(v),
                onAddDanmuSource: (v) =>
                    context.read<SettingsCubit>().addDanmuSource(v),
                onUpdateDanmuSource: (v) =>
                    context.read<SettingsCubit>().updateDanmuSource(v),
                onDeleteDanmuSource: (v) =>
                    context.read<SettingsCubit>().deleteDanmuSource(v),
                
                // 导航回调实现
                onGeneralSettingsClicked: () => _push(context, (d) => GeneralSettingsPage(delegate: d)),
                onPlaybackSettingsClicked: () => _push(context, (d) => PlaybackSettingsPage(delegate: d)),
                onDanmuSettingsClicked: () => _push(context, (d) => DanmuSettingsPage(delegate: d)),
                onCacheSettingsClicked: () {
                  context.read<SettingsCubit>().calculateCacheSize();
                  _push(context, (d) => CacheSettingsPage(delegate: d));
                },
                onMediaLibrarySettingsClicked: () => _push(context, (d) => MediaLibrarySettingsPage(delegate: d)),
                onAboutClicked: () => _push(context, (d) => AboutPage(delegate: d)),
              );

              return SettingsMobileView(delegate: delegate);
            },
          );
        },
      );

  void _push(BuildContext context, Widget Function(SettingsUIDelegate) builder) {
    final state = context.read<SettingsCubit>().state;
    final theme = locator<ThemeManager>().current;
    
    late final SettingsUIDelegate subDelegate;
    subDelegate = SettingsUIDelegate(
      state: state,
      theme: theme,
      onHwDecChanged: (v) => context.read<SettingsCubit>().updateHwDec(v),
      onClearCacheCategory: (v) => context.read<SettingsCubit>().clearCacheCategory(v),
      onMaxCacheSizeChanged: (v) => context.read<SettingsCubit>().updateMaxCacheSize(v),
      onHistorySectionToggled: (v) => context.read<SettingsCubit>().toggleHistoryHidden(v),
      onEpisodeCountToggled: (v) => context.read<SettingsCubit>().toggleEpisodeCountHidden(v),
      onRatingToggled: (v) => context.read<SettingsCubit>().toggleRatingHidden(v),
      onUiPerformanceModeChanged: (v) => context.read<SettingsCubit>().updateUiPerformanceMode(v),
      onFastForwardSecondsChanged: (v) => context.read<SettingsCubit>().updateFastForwardSeconds(v),
      onLongPressRateChanged: (v) => context.read<SettingsCubit>().updateLongPressRate(v),
      onPipToggled: (v) => context.read<SettingsCubit>().togglePip(v),
      onBackgroundPlaybackToggled: (v) =>
          context.read<SettingsCubit>().toggleBackgroundPlayback(v),
      onCastToggled: (v) => context.read<SettingsCubit>().toggleCast(v),
      onPreloadNextEpisodeToggled: (v) => context.read<SettingsCubit>().togglePreloadNextEpisode(v),
      onSubtitleBlendingToggled: (v) => context.read<SettingsCubit>().toggleSubtitleBlending(v),
      onAutoCleanCacheToggled: (v) => context.read<SettingsCubit>().toggleAutoCleanCache(v),
      onAutoCheckUpdateToggled: (v) => context.read<SettingsCubit>().toggleAutoCheckUpdate(v),
      onAutoHideSecondsChanged: (v) => context.read<SettingsCubit>().updateAutoHideSeconds(v),
      onEmbeddedFontsToggled: (v) => context.read<SettingsCubit>().toggleEmbeddedFonts(v),
      onSubAssOverrideChanged: (v) => context.read<SettingsCubit>().updateSubAssOverride(v),
      onCarouselToggled: (v) => context.read<SettingsCubit>().toggleCarousel(v),
      onCarouselLibraryToggled: (v) => context.read<SettingsCubit>().toggleCarouselLibrary(v),
      onDanmuLibraryToggled: (v) => context.read<SettingsCubit>().toggleDanmuLibrary(v),
      onFastBackwardSecondsChanged: (v) => context.read<SettingsCubit>().updateFastBackwardSeconds(v),
      onRememberDanmuSourceToggled: (v) => context.read<SettingsCubit>().toggleRememberDanmuSource(v),
      onDefaultDanmuSourceChanged: (v) => context.read<SettingsCubit>().setDefaultDanmuSource(v),
      onAddDanmuSource: (v) => context.read<SettingsCubit>().addDanmuSource(v),
      onUpdateDanmuSource: (v) => context.read<SettingsCubit>().updateDanmuSource(v),
      onDeleteDanmuSource: (v) => context.read<SettingsCubit>().deleteDanmuSource(v),
      onCheckUpdateClicked: () => locator.updateService.checkAndShowUpdateDialog(context),
      onCarouselLibrarySelected: () => Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => CarouselLibrarySelectorPage(delegate: subDelegate)),
      ),
    );

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => builder(subDelegate)),
    );
  }
}
