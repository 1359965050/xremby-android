import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:provider/provider.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/core/services/window_manager_service.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/cast/cast_controller.dart';
import 'package:xremby/features/player/logic/player_background_handler.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/player/presentation/mobile/mobile_player_ui_delegate.dart';
import 'package:xremby/features/player/presentation/mobile/mobile_player_view.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_cast_device_picker.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_danmu_search_dialog.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_playback_rate_picker.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_audio_menu.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_danmu_panel.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_danmu_settings_panel.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_fit_menu.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_playlist_panel.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_subtitle_menu.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_version_menu.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';

class MobilePlayerPage extends StatefulWidget {
  const MobilePlayerPage(
    this.item, {
    super.key,
    this.episodes,
    this.mediaSourceId,
    this.audioStreamIndex,
    this.subtitleStreamIndex,
    this.mediaUrl,
    this.targetServerId,
    this.initialImageId,
    this.initialImageTag,
    this.initialImageType,
    this.heroTag,
  });

  final EmbyItem item;
  final List<EmbyItem>? episodes;
  final String? mediaSourceId;
  final int? audioStreamIndex;
  final int? subtitleStreamIndex;
  final String? mediaUrl;
  final String? targetServerId;
  final String? initialImageId;
  final String? initialImageTag;
  final String? initialImageType;
  final String? heroTag;

  @override
  State<MobilePlayerPage> createState() => _MobilePlayerPageState();
}

class _MobilePlayerPageState extends State<MobilePlayerPage> {
  late final PlayerController _playerController;

  @override
  void initState() {
    super.initState();
    _playerController = locator<PlayerController>();
  }

  @override
  void dispose() {
    _playerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: _playerController),
          ChangeNotifierProvider.value(value: locator<CastController>()),
          ChangeNotifierProvider.value(value: locator<WindowManagerService>()),
        ],
        child: _MobilePlayerPageContent(
          widget: widget,
          playerController: _playerController,
        ),
      );
}

class _MobilePlayerPageContent extends StatefulWidget {
  const _MobilePlayerPageContent({
    required this.widget,
    required this.playerController,
  });

  final MobilePlayerPage widget;
  final PlayerController playerController;

  @override
  State<_MobilePlayerPageContent> createState() => _MobilePlayerPageContentState();
}

class _MobilePlayerPageContentState extends State<_MobilePlayerPageContent>
    with WidgetsBindingObserver {
  final FocusNode _focusNode = FocusNode();
  late final PlayerBackgroundHandler _backgroundHandler;
  bool _showPlaylist = false;
  bool _isVideoReady = false;
  bool _videoReadyListenerAttached = false;
  bool _pausedByLifecycle = false;

  // 系统音量与亮度 (由手势驱动，通过 ValueNotifier 局部刷新避免全页重建)
  final ValueNotifier<double> _systemVolumeNotifier = ValueNotifier<double>(0.5);
  final ValueNotifier<double> _systemBrightnessNotifier = ValueNotifier<double>(1.0);
  double _lastNativeVolume = 0.5;
  double _lastNativeBrightness = 1.0;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _backgroundHandler = PlayerBackgroundHandler(widget.playerController);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _initSystemControls();
    _startPlayback();
  }

  Future<void> _initSystemControls() async {
    // 隐藏系统音量 UI，由自定义 HUD 替代
    unawaited(FlutterVolumeController.updateShowSystemUI(false));
    try {
      final volume = await FlutterVolumeController.getVolume() ?? 0.5;
      _lastNativeVolume = volume;
      _systemVolumeNotifier.value = volume;
    } catch (_) {}
    try {
      final brightness = await ScreenBrightness().application;
      _lastNativeBrightness = brightness;
      _systemBrightnessNotifier.value = brightness;
    } catch (_) {
      _lastNativeBrightness = 1.0;
      _systemBrightnessNotifier.value = 1.0;
    }
  }

  Future<void> _startPlayback() async {
    await widget.playerController.loadAndPlay(
      widget.widget.item,
      mediaSourceId: widget.widget.mediaSourceId,
      audioStreamIndex: widget.widget.audioStreamIndex,
      subtitleStreamIndex: widget.widget.subtitleStreamIndex,
      mediaUrl: widget.widget.mediaUrl,
      episodes: widget.widget.episodes,
    );
    if (mounted) {
      _backgroundHandler.start();
      _focusNode.requestFocus();
      _waitForVideoReady();
    }
  }

  void _waitForVideoReady() {
    final engine = widget.playerController.videoEngine;
    if (engine.isInitialized) {
      _removeVideoReadyListener();
      if (mounted && !_isVideoReady) {
        setState(() => _isVideoReady = true);
      }
      return;
    }
    if (!_videoReadyListenerAttached) {
      _videoReadyListenerAttached = true;
      engine.addListener(_onVideoEngineChanged);
    }
  }

  void _onVideoEngineChanged() {
    if (widget.playerController.videoEngine.isInitialized) {
      _removeVideoReadyListener();
      if (mounted && !_isVideoReady) {
        setState(() => _isVideoReady = true);
      }
    }
  }

  void _removeVideoReadyListener() {
    if (_videoReadyListenerAttached) {
      _videoReadyListenerAttached = false;
      widget.playerController.videoEngine.removeListener(_onVideoEngineChanged);
    }
  }

  Future<void> _safeExit() async {
    if (_isExiting) return;
    _isExiting = true;

    // 1. 立即停止后台同步与播放器，防止退出时声音还在播放或有内存泄漏
    _backgroundHandler.stop();
    await widget.playerController.stop();

    // 2. 恢复系统栏与全屏状态
    if (mounted) {
      final wm = context.read<WindowManagerService>();
      if (wm.isFullScreen) {
        await wm.setFullScreen(false);
      }
    }

    // 3. 恢复屏幕亮度和音量 UI
    await ScreenBrightness().resetApplicationScreenBrightness();
    await FlutterVolumeController.updateShowSystemUI(true);

    // 4. 先恢复竖屏方向以防返回的页面在横屏下出现排版错乱或闪烁
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final allowBackground = context.read<SettingsCubit>().state.isBackgroundPlaybackEnabled;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (!allowBackground) {
        if (widget.playerController.status == PlayerStatus.playing) {
          _pausedByLifecycle = true;
          unawaited(widget.playerController.pause());
        }
      } else {
        _backgroundHandler.start();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedByLifecycle) {
        _pausedByLifecycle = false;
        unawaited(widget.playerController.play());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _removeVideoReadyListener();
    _backgroundHandler.stop();
    _focusNode.dispose();
    _systemVolumeNotifier.dispose();
    _systemBrightnessNotifier.dispose();
    // 退出播放器时恢复系统亮度
    ScreenBrightness().resetApplicationScreenBrightness();
    FlutterVolumeController.updateShowSystemUI(true);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlayerController>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _safeExit();
      },
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.space): PlayPauseIntent(),
          SingleActivator(LogicalKeyboardKey.escape): BackIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            PlayPauseIntent: CallbackAction<PlayPauseIntent>(onInvoke: (_) => widget.playerController.togglePlayPause()),
            BackIntent: CallbackAction<BackIntent>(onInvoke: (_) {
              _safeExit();
              return null;
            }),
          },
          child: Focus(
            focusNode: _focusNode,
            autofocus: true,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              removeLeft: true,
              removeRight: true,
              child: Material(
                color: Colors.black,
                child: BlocConsumer<SettingsCubit, SettingsState>(
                  listenWhen: (p, c) =>
                      p.isBackgroundPlaybackEnabled != c.isBackgroundPlaybackEnabled,
                  listener: (context, settings) {
                    if (settings.isBackgroundPlaybackEnabled) {
                      _backgroundHandler.start();
                    } else {
                      _backgroundHandler.stop();
                    }
                  },
                  builder: (context, settings) => Stack(
                    children: [
                      Positioned.fill(
                        child: MobilePlayerView(delegate: _createDelegate(context, settings)),
                      ),

                      if (!_isVideoReady)
                        Positioned.fill(
                          child: AnimatedOpacity(
                            opacity: _isVideoReady ? 0.0 : 1.0,
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOut,
                            child: _buildCoverPreview(),
                          ),
                        ),

                      if (_showPlaylist)
                        Positioned.fill(
                          child: Stack(
                            children: [
                              GestureDetector(
                                onTap: () => setState(() => _showPlaylist = false),
                                child: Container(color: Colors.transparent),
                              ),
                              MobilePlayerPlaylistPanel(
                                controller: controller,
                                onEpisodeSelected: (i) {
                                  controller.jumpToEpisode(i);
                                  setState(() => _showPlaylist = false);
                                },
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCoverPreview() {
    final imageId = widget.widget.initialImageId ?? widget.widget.item.id;
    final imageTag = widget.widget.initialImageTag ?? widget.widget.item.backdropImageTag ?? widget.widget.item.primaryImageTag;
    final imageType = widget.widget.initialImageType ?? (widget.widget.item.backdropImageTag != null ? 'Backdrop' : 'Primary');

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          EmbyImage(itemId: imageId, imageTag: imageTag, imageType: imageType),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black.withValues(alpha: 0.3), Colors.black.withValues(alpha: 0.7)],
              ),
            ),
          ),
          const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
        ],
      ),
    );
  }

  MobilePlayerUIDelegate _createDelegate(BuildContext context, SettingsState settings) {
    final controller = context.read<PlayerController>();
    return MobilePlayerUIDelegate(
      controller: controller,
      onBack: () async {
        await _safeExit();
      },
      showEpisodesList: _showPlaylist,
      brightness: _systemBrightnessNotifier.value,
      brightnessListenable: _systemBrightnessNotifier,
      selectedSeason: null,
      onBrightnessChanged: (v) {
        _systemBrightnessNotifier.value = v;
        if ((v - _lastNativeBrightness).abs() >= 0.015 || v == 0.0 || v == 1.0) {
          _lastNativeBrightness = v;
          unawaited(ScreenBrightness().setApplicationScreenBrightness(v));
        }
      },
      systemVolume: _systemVolumeNotifier.value,
      systemVolumeListenable: _systemVolumeNotifier,
      onSystemVolumeChanged: (v) {
        _systemVolumeNotifier.value = v;
        if ((v - _lastNativeVolume).abs() >= 0.015 || v == 0.0 || v == 1.0) {
          _lastNativeVolume = v;
          unawaited(FlutterVolumeController.setVolume(v));
        }
      },
      onSeasonSelected: (v) {},
      showSettings: () async {},
      showDanmuPanel: (ctx, {danmuBtnLink}) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'DanmuPanel',
          child: ChangeNotifierProvider.value(
            value: controller.danmuManager,
            child: MobilePlayerDanmuPanel(
              danmuBtnLink: danmuBtnLink,
              onDanmuSettings: () => _createDelegate(ctx, settings).showDanmuSettings(ctx),
              onDanmuSearch: () => _createDelegate(ctx, settings).showDanmuSearchDialog(
                ctx, 
                controller.currentItem?.seriesName ?? controller.currentItem?.name ?? ''
              ),
            ),
          ),
        );
      },
      showCastPicker: (ctx) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'CastPicker',
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: locator<CastController>()),
              ChangeNotifierProvider.value(value: controller),
            ],
            child: const MobileCastDevicePicker(),
          ),
        );
      },
      showDanmuSearchDialog: (ctx, initialQuery) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'DanmuSearch',
          child: ChangeNotifierProvider.value(
            value: controller.danmuManager,
            child: MobileDanmuSearchDialog(
              initialQuery: initialQuery,
              onEpisodeBound: controller.onDanmuEpisodeManuallySelected,
            ),
          ),
        );
      },
      showDanmuSettings: (ctx) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'DanmuSettings',
          child: ChangeNotifierProvider.value(
            value: controller.danmuManager,
            child: const MobilePlayerDanmuSettingsPanel(),
          ),
        );
      },
      toggleEpisodesList: () async => setState(() => _showPlaylist = !_showPlaylist),
      showRateMenu: (ctx) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'RateMenu',
          child: ChangeNotifierProvider.value(
            value: controller,
            child: Consumer<PlayerController>(
              builder: (ctx, controller, _) => MobilePlaybackRatePicker(
                currentRate: controller.playbackRate,
                onRateSelected: controller.setPlaybackRate,
              ),
            ),
          ),
        );
      },
      showAudioMenu: (ctx) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'AudioMenu',
          child: ChangeNotifierProvider.value(
            value: controller,
            child: Consumer<PlayerController>(
              builder: (ctx, controller, _) => MobilePlayerAudioMenu(
                tracks: controller.audioTracks,
                currentTrack: controller.currentAudioTrack,
                onTrackSelected: (t) => controller.setAudioTrack(t),
              ),
            ),
          ),
        );
      },
      showSubtitleMenu: (ctx) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'SubtitleMenu',
          child: ChangeNotifierProvider.value(
            value: controller,
            child: Consumer<PlayerController>(
              builder: (ctx, controller, _) => MobilePlayerSubtitleMenu(
                tracks: controller.subtitleTracks,
                currentTrack: controller.currentSubtitleTrack,
                onTrackSelected: (t) => controller.setSubtitleTrack(t),
                externalStreams: controller.embyExternalSubtitles,
                onExternalStreamSelected: controller.loadEmbyExternalSubtitle,
                onLoadLocalFile: controller.loadExternalSubtitleFile,
              ),
            ),
          ),
        );
      },
      showVersionMenu: (ctx) async {
        if (controller.currentItem == null) return;
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'VersionMenu',
          child: ChangeNotifierProvider.value(
            value: controller,
            child: Consumer<PlayerController>(
              builder: (ctx, controller, _) => MobilePlayerVersionMenu(
                item: controller.currentItem!,
                currentSourceId: controller.mediaSourceId,
                onSourceSelected: (s) => controller.switchMediaSource(s.id),
              ),
            ),
          ),
        );
      },
      onPipPressed: controller.enterPictureInPicture,
      showFitMenu: (ctx, {link}) async {
        await AppRouter.showPlayerDialog<void>(
          context: ctx,
          barrierLabel: 'FitMenu',
          child: MobilePlayerFitMenu(
            currentMode: controller.aspectMode,
            onModeSelected: (mode) {
              controller.setAspectMode(mode);
              Navigator.pop(ctx);
            },
            layerLink: link,
          ),
        );
      },
      onVisibilityChanged: (visible) {
        if (!visible && _showPlaylist) {
          setState(() => _showPlaylist = false);
        }
      },
      autoHideSeconds: settings.autoHideSeconds,
      fastForwardSeconds: settings.fastForwardSeconds,
      fastBackwardSeconds: settings.fastBackwardSeconds,
      longPressRate: settings.longPressRate,
      initialImageId: widget.widget.initialImageId,
      initialImageTag: widget.widget.initialImageTag,
      initialImageType: widget.widget.initialImageType,
      heroTag: widget.widget.heroTag,
    );
  }
}

class PlayPauseIntent extends Intent { const PlayPauseIntent(); }
class BackIntent extends Intent { const BackIntent(); }
