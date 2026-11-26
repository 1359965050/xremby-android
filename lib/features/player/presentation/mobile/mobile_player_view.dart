import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/player/presentation/mobile/mobile_player_ui_delegate.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_stats_overlay.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/mobile_player_controls.dart';
import 'package:xremby/features/player/vendor/danmaku_vendor.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';

class MobilePlayerView extends StatelessWidget {
  const MobilePlayerView({super.key, required this.delegate, this.osdWidget});
  final MobilePlayerUIDelegate delegate;
  final Widget? osdWidget;

  @override
  Widget build(BuildContext context) {
    final controller = delegate.controller;
    final vController = controller.videoEngine.controllerOrNull;
    final l10n = AppLocalizations.of(context)!;

    return Material(
      color: Colors.black,
      child: Stack(
        children: [
          // 1. 核心显示层 (带平滑转场)
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              switchInCurve: Curves.easeOutQuart,
              switchOutCurve: Curves.easeInQuart,
              child: (vController != null && controller.status != PlayerStatus.loading)
                  ? controller.videoEngine.buildVideoWidget(
                      context,
                      key: const ValueKey('video_surface'),
                      fit: controller.boxFit,
                      aspectRatio: controller.aspectRatioOverride,
                    )
                  : SizedBox.expand(
                      key: const ValueKey('placeholder_surface'),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (delegate.initialImageId != null)
                            Hero(
                              tag: delegate.heroTag ?? 'player_placeholder_${delegate.initialImageId}',
                              child: EmbyImage(
                                itemId: delegate.initialImageId!,
                                imageTag: delegate.initialImageTag,
                                imageType: delegate.initialImageType,
                              ),
                            ),
                          ClipRect(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                              child: Container(
                                color: Colors.black.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),

          // 2. 弹幕层
          if (controller.danmuManager.isEnabled && !controller.isInPipMode)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: DanmakuView(
                    controller: controller.danmuManager.controller,
                    option: controller.danmuManager.option,
                  ),
                ),
              ),
            ),

          // 3. 核心控制层 (移动端专属)
          if (!controller.isInPipMode)
            Positioned.fill(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: true,
                child: MobilePlayerControls(
                  playerController: controller,
                  title: controller.currentItem?.name ?? l10n.nowPlaying,
                  brightness: delegate.brightness,
                  brightnessListenable: delegate.brightnessListenable,
                  onBack: delegate.onBack,
                  onBrightnessChanged: delegate.onBrightnessChanged,
                  onPlaylistPressed: delegate.toggleEpisodesList,
                  onDanmuToggle: ({danmuBtnLink}) => delegate.showDanmuPanel(context, danmuBtnLink: danmuBtnLink),
                  onDanmuSettings: () => delegate.showDanmuSettings(context),
                  onDanmuSearch: (ctx, _) => delegate.showDanmuSearchDialog(
                    ctx, 
                    controller.currentItem?.seriesName ?? controller.currentItem?.name ?? ''
                  ),
                  onRateMenuShow: () => delegate.showRateMenu(context),
                  onAudioMenuShow: () => delegate.showAudioMenu(context),
                  onSubtitleMenuShow: () => delegate.showSubtitleMenu(context),
                  onVersionMenuShow: () => delegate.showVersionMenu(context),
                  onFitMenuShow: ({link}) => delegate.showFitMenu(context, link: link),
                  onPipPressed: delegate.onPipPressed,
                  onCastPressed: delegate.showCastPicker,
                  onVisibilityChanged: delegate.onVisibilityChanged,
                  systemVolume: delegate.systemVolume,
                  systemVolumeListenable: delegate.systemVolumeListenable,
                  onSystemVolumeChanged: delegate.onSystemVolumeChanged,
                  onStatsPressed: controller.toggleStats,
                  longPressRate: delegate.longPressRate,
                  fastForwardSeconds: delegate.fastForwardSeconds,
                  fastBackwardSeconds: delegate.fastBackwardSeconds,
                  autoHideSeconds: delegate.autoHideSeconds,
                ),
              ),
            ),

          // 4. 状态提示 (加载中 - 全屏毛玻璃遮盖)
          if (controller.isStatsEnabled && !controller.isInPipMode)
            Positioned(
              top: 64,
              right: 16,
              child: SafeArea(
                child: MobilePlayerStatsOverlay(controller: controller),
              ),
            ),

          if (controller.status == PlayerStatus.loading && !controller.isInPipMode)
            Positioned.fill(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CupertinoActivityIndicator(color: Colors.white, radius: 16),
                          const SizedBox(height: 24),
                          Text(
                            l10n.preparingContent,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9), 
                              fontSize: 15, 
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            controller.currentItem?.name ?? '',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5), 
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          if (controller.status == PlayerStatus.error && !controller.showRetryOSD && !controller.isInPipMode)
            Center(
              child: MobileIOSBlurContainer(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                backgroundColor: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.exclamationmark_circle_fill, color: Colors.red, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      l10n.playbackError,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      minimumSize: Size.zero,
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                      onPressed: () => unawaited(controller.retry()),
                      child: Text(
                        l10n.retry,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 5. 重试/边界提示 OSD (精简版)
          if (controller.showRetryOSD && !controller.isInPipMode)
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 100),
                child: MobileIOSBlurContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  backgroundColor: _isBoundaryNotice(controller.retryReason)
                      ? Colors.black.withValues(alpha: 0.45)
                      : Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(30),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isBoundaryNotice(controller.retryReason))
                        const Icon(CupertinoIcons.info_circle, color: Colors.white70, size: 16)
                      else
                        const CupertinoActivityIndicator(color: Colors.orange, radius: 8),
                      const SizedBox(width: 12),
                      Text(
                        _resolveRetryMessage(l10n, controller),
                        style: const TextStyle(
                          color: Colors.white, 
                          fontSize: 13, 
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _isBoundaryNotice(PlayerRetryReason reason) =>
      reason == PlayerRetryReason.noNextEpisode ||
      reason == PlayerRetryReason.noPreviousEpisode;

  String _resolveRetryMessage(AppLocalizations l10n, PlayerController controller) {
    switch (controller.retryReason) {
      case PlayerRetryReason.hwDecFallback:
        return l10n.hwDecFallbackMessage;
      case PlayerRetryReason.networkDisconnected:
        return l10n.networkDisconnectedWaiting;
      case PlayerRetryReason.networkSwitched:
        return l10n.networkSwitchedReloading(
          controller.retryAttempt,
          controller.maxRetryAttempts,
        );
      case PlayerRetryReason.connectionInterrupted:
        return l10n.connectionInterruptedRetrying(
          controller.retryAttempt,
          controller.maxRetryAttempts,
        );
      case PlayerRetryReason.loadingTimeout:
        return l10n.loadingTimeoutRetrying(
          controller.retryAttempt,
          controller.maxRetryAttempts,
        );
      case PlayerRetryReason.noNextEpisode:
        return l10n.noNextEpisode;
      case PlayerRetryReason.noPreviousEpisode:
        return l10n.noPreviousEpisode;
      case PlayerRetryReason.none:
        return controller.retryOSDMessage;
    }
  }
}
