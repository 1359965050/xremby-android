import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_header.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/ui/kit/ios_settings_tile.dart';

class PlaybackSettingsPage extends StatelessWidget {
  const PlaybackSettingsPage({
    super.key,
    required this.delegate,
    this.isEmbedded = false,
  });

  final SettingsUIDelegate delegate;
  final bool isEmbedded;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final theme = delegate.theme;
          final l10n = AppLocalizations.of(context)!;

          final content = RepaintBoundary(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                  isEmbedded ? 0 : 16, 0, isEmbedded ? 0 : 16, 40),
              children: [
                if (!isEmbedded)
                  XrembyHeader(
                    title: l10n.settingsPlayback,
                  ),
                _buildSectionTitle(l10n.decodingAndRendering, theme),
                _buildCard(
                  theme: theme,
                  children: [
                    IosSettingsTile(
                      icon: Icons.high_quality_rounded,
                      iconBackgroundColor: const Color(0xFF34C759),
                      title: l10n.hardwareDecoding,
                      trailingText: _getHwDecName(
                        state.hwDec,
                      ),
                      theme: theme,
                      onTapWithContext: (ctx) =>
                          _showHwDecPicker(ctx, delegate, state.hwDec),
                    ),
                    IosSettingsTile(
                      icon: Icons.storage_rounded,
                      iconBackgroundColor: const Color(0xFFFF9500),
                      title: l10n.maxCacheSize,
                      trailingText: _getCacheSizeName(
                        state.maxCacheSizeMb,
                      ),
                      theme: theme,
                      onTapWithContext: (ctx) =>
                          _showCacheSizePicker(ctx, delegate, state.maxCacheSizeMb),
                      showDivider: false,
                    ),
                  ],
                ),
                _buildSectionTitle(l10n.subtitleEffects, theme),
                _buildCard(
                  theme: theme,
                  children: [
                    IosSettingsTile(
                      icon: Icons.subtitles_rounded,
                      iconBackgroundColor: const Color(0xFFFF2D55),
                      title: l10n.assStyleStrategy,
                      trailingText: _getSubAssOverrideName(
                        state.subAssOverride,
                        l10n,
                      ),
                      theme: theme,
                      onTapWithContext: (ctx) =>
                          _showSubAssOverridePicker(ctx, delegate, state.subAssOverride),
                    ),
                    IosSettingsTile(
                      icon: Icons.font_download_rounded,
                      iconBackgroundColor: const Color(0xFF5856D6),
                      title: l10n.embeddedFonts,
                      subtitle: l10n.embeddedFontsSubtitle,
                      theme: theme,
                      trailingWidget: CupertinoSwitch(
                        activeTrackColor: theme.primary,
                        value: state.isEmbeddedFontsEnabled,
                        onChanged: delegate.onEmbeddedFontsToggled,
                      ),
                    ),
                    IosSettingsTile(
                      icon: Icons.layers_rounded,
                      iconBackgroundColor: const Color(0xFF007AFF),
                      title: l10n.subtitleBlending,
                      subtitle: l10n.subtitleBlendingSubtitle,
                      theme: theme,
                      trailingWidget: CupertinoSwitch(
                        activeTrackColor: theme.primary,
                        value: state.isSubtitleBlendingEnabled,
                        onChanged: delegate.onSubtitleBlendingToggled,
                      ),
                      showDivider: false,
                    ),
                  ],
                ),
                _buildSectionTitle(l10n.extendedFeatures, theme),
                _buildCard(
                  theme: theme,
                  children: [

                    IosSettingsTile(
                      icon: Icons.picture_in_picture_alt_rounded,
                      iconBackgroundColor: const Color(0xFF007AFF),
                      title: l10n.pipTitle,
                      subtitle: l10n.pipSubtitle,
                      theme: theme,
                      trailingWidget: CupertinoSwitch(
                        activeTrackColor: theme.primary,
                        value: state.isPipEnabled,
                        onChanged: delegate.onPipToggled,
                      ),
                    ),
                    IosSettingsTile(
                      icon: Icons.cast_rounded,
                      iconBackgroundColor: const Color(0xFF5856D6),
                      title: l10n.castTitle,
                      subtitle: l10n.castSubtitle,
                      theme: theme,
                      trailingWidget: CupertinoSwitch(
                        activeTrackColor: theme.primary,
                        value: state.isCastEnabled,
                        onChanged: delegate.onCastToggled,
                      ),
                    ),
                    IosSettingsTile(
                      icon: Icons.headphones_rounded,
                      iconBackgroundColor: const Color(0xFF34C759),
                      title: l10n.backgroundPlayback,
                      subtitle: l10n.backgroundPlaybackSubtitle,
                      theme: theme,
                      trailingWidget: CupertinoSwitch(
                        activeTrackColor: theme.primary,
                        value: state.isBackgroundPlaybackEnabled,
                        onChanged: delegate.onBackgroundPlaybackToggled,
                      ),
                      showDivider: false,
                    ),
                  ],
                ),
                _buildSectionTitle(l10n.interactionControls, theme),
                _buildCard(
                  theme: theme,
                  children: [
                    IosSettingsTile(
                      icon: Icons.fast_forward_rounded,
                      iconBackgroundColor: const Color(0xFF34C759),
                      title: l10n.fastForwardDuration,
                      trailingText:
                          '${state.fastForwardSeconds}s',
                      theme: theme,
                      onTapWithContext: (ctx) => _showSecondsPicker(
                        ctx,
                        l10n.fastForwardDuration,
                        state.fastForwardSeconds,
                        delegate.onFastForwardSecondsChanged,
                        theme: theme,
                      ),
                    ),
                    IosSettingsTile(
                      icon: Icons.fast_rewind_rounded,
                      iconBackgroundColor: const Color(0xFF34C759),
                      title: l10n.fastBackwardDuration,
                      trailingText:
                          '${state.fastBackwardSeconds}s',
                      theme: theme,
                      onTapWithContext: (ctx) => _showSecondsPicker(
                        ctx,
                        l10n.fastBackwardDuration,
                        state.fastBackwardSeconds,
                        delegate.onFastBackwardSecondsChanged,
                        theme: theme,
                      ),
                    ),
                    IosSettingsTile(
                      icon: Icons.timer_outlined,
                      iconBackgroundColor: const Color(0xFF5856D6),
                      title: l10n.controlsAutoHideTime,
                      trailingText: '${state.autoHideSeconds}s',
                      theme: theme,
                      onTapWithContext: (ctx) => _showSecondsPicker(
                        ctx,
                        l10n.controlsAutoHideTimeTitle,
                        state.autoHideSeconds,
                        delegate.onAutoHideSecondsChanged,
                        theme: theme,
                        options: [3, 5, 8, 10, 20, 30],
                      ),
                    ),
                    IosSettingsTile(
                      icon: Icons.speed_rounded,
                      iconBackgroundColor: const Color(0xFFFF3B30),
                      title: l10n.longPressRate,
                      trailingText: '${state.longPressRate}x',
                      theme: theme,
                      onTapWithContext: (ctx) =>
                          _showRatePicker(ctx, delegate, state.longPressRate),
                      showDivider: false,
                    ),
                  ],
                ),
              ],
            ),
          );

          if (isEmbedded) return content;

          return Scaffold(
            extendBodyBehindAppBar: true,
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                const Positioned.fill(child: AppBackground()),
                SafeArea(
                  child: content,
                ),
              ],
            ),
          );
        },
      );

  String _getHwDecName(HwDecType type) {
    switch (type) {
      case HwDecType.autoSafe:
        return 'Auto-Safe';
      case HwDecType.mediacodec:
        return 'MediaCodec';
      case HwDecType.no:
        return 'None (Software)';
    }
  }

  void _showHwDecPicker(
          BuildContext targetContext, SettingsUIDelegate delegate, HwDecType current) =>
      _showScrollPicker<HwDecType>(
        context: targetContext,
        targetContext: targetContext,
        title: AppLocalizations.of(targetContext)!.hardwareDecoder,
        current: current,
        options: HwDecType.values,
        labelBuilder: _getHwDecName,
        onSelected: delegate.onHwDecChanged,
        theme: delegate.theme,
      );



  String _getCacheSizeName(int mb) {
    if (mb >= 1000) {
      return '${(mb / 1000).toStringAsFixed(0)} GB';
    }
    return '$mb MB';
  }

  void _showCacheSizePicker(
      BuildContext targetContext, SettingsUIDelegate delegate, int current) {
    final options = [100, 200, 500, 1000, 2000];
    _showScrollPicker<int>(
      context: targetContext,
      targetContext: targetContext,
      title: AppLocalizations.of(targetContext)!.maxCacheSize,
      current: current,
      options: options,
      labelBuilder: _getCacheSizeName,
      onSelected: delegate.onMaxCacheSizeChanged,
      theme: delegate.theme,
    );
  }



  String _getSubAssOverrideName(String value, AppLocalizations l10n) {
    switch (value) {
      case 'no':
        return l10n.assOverrideFollowOriginal;
      case 'yes':
        return l10n.assOverrideAllow;
      case 'force':
        return l10n.assOverrideForce;
      default:
        return l10n.assOverrideFollowOriginal;
    }
  }

  void _showSubAssOverridePicker(
    BuildContext targetContext,
    SettingsUIDelegate delegate,
    String current,
  ) {
    final l10n = AppLocalizations.of(targetContext)!;
    final options = ['no', 'yes', 'force'];
    _showScrollPicker<String>(
      context: targetContext,
      targetContext: targetContext,
      title: l10n.assStyleStrategy,
      current: current,
      options: options,
      labelBuilder: (value) => _getSubAssOverrideName(value, l10n),
      onSelected: delegate.onSubAssOverrideChanged,
      theme: delegate.theme,
    );
  }

  Widget _buildSectionTitle(String title, AppTheme theme) => Padding(
        padding: const EdgeInsets.only(left: 16, bottom: 8, top: 16),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            color: theme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      );

  Widget _buildCard({
    required List<Widget> children,
    required AppTheme theme,
  }) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: theme.surface.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(children: children),
        ),
      );

  void _showSecondsPicker(
    BuildContext targetContext,
    String title,
    int current,
    ValueChanged<int>? onSelected, {
    required AppTheme theme,
    List<int> options = const [5, 10, 15, 30],
  }) {
    final context = targetContext;
    // 确保当前值在选项中，如果不在则添加
    final effectiveOptions = List<int>.from(options);
    if (!effectiveOptions.contains(current)) {
      effectiveOptions.add(current);
      effectiveOptions.sort();
    }

    _showScrollPicker<int>(
      context: context,
      targetContext: targetContext,
      title: title,
      current: current,
      options: effectiveOptions,
      labelBuilder: (s) => '${s}s',
      onSelected: onSelected,
      theme: theme,
    );
  }

  void _showRatePicker(
      BuildContext targetContext, SettingsUIDelegate delegate, double current) {
    final options = [1.5, 2.0, 3.0];
    final context = targetContext;
    _showScrollPicker<double>(
      context: context,
      targetContext: targetContext,
      title: AppLocalizations.of(targetContext)!.longPressRate,
      current: current,
      options: options,
      labelBuilder: (r) => '${r}x',
      onSelected: delegate.onLongPressRateChanged,
      theme: delegate.theme,
    );
  }

  void _showScrollPicker<T>({
    required BuildContext context,
    required BuildContext targetContext,
    required String title,
    required T current,
    required List<T> options,
    required String Function(T) labelBuilder,
    required ValueChanged<T>? onSelected,
    required AppTheme theme,
    String? Function(T)? subtitleBuilder,
  }) {
    T tempValue = current;
    final initialIndex = options.indexOf(current).clamp(0, options.length - 1);

    if (!context.mounted) return;


    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Material(
        color: Colors.transparent,
        child: Container(
          height: 320,
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: theme.onSurface.withValues(alpha: 0.1),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          AppLocalizations.of(context)!.cancel,
                          style: TextStyle(
                            color: theme.onSurfaceVariant,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                          color: theme.onSurface,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        onPressed: () {
                          onSelected?.call(tempValue);
                          Navigator.pop(context);
                        },
                        child: Text(
                          AppLocalizations.of(context)!.done,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Picker
                Expanded(
                  child: CupertinoPicker(
                    backgroundColor: theme.surface,
                    itemExtent: 52,
                    scrollController: FixedExtentScrollController(
                      initialItem: initialIndex,
                    ),
                    onSelectedItemChanged: (index) {
                      tempValue = options[index];
                    },
                    children: options.map((v) {
                      final subtitle = subtitleBuilder?.call(v);
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              labelBuilder(v),
                              style: TextStyle(
                                color: theme.onSurface,
                                fontSize: 20,
                                decoration: TextDecoration.none,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                            if (subtitle != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: theme.onSurfaceVariant.withValues(
                                      alpha: 0.7,
                                    ),
                                    fontSize: 11,
                                    decoration: TextDecoration.none,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
