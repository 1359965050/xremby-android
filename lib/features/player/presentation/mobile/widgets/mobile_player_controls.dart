import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_gesture_overlay.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_quantum_loader.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/mobile_player_bottom_bar.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/mobile_player_top_bar.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 移动端专属播放器控制面板 (适配手势交互与锁定功能)
class MobilePlayerControls extends StatefulWidget {
  const MobilePlayerControls({
    super.key,
    required this.playerController,
    required this.title,
    required this.brightness,
    required this.onBack,
    required this.onPlaylistPressed,
    required this.onDanmuToggle,
    required this.onDanmuSettings,
    required this.onDanmuSearch,
    required this.onRateMenuShow,
    required this.onAudioMenuShow,
    required this.onSubtitleMenuShow,
    required this.onVersionMenuShow,
    required this.onFitMenuShow,
    required this.onPipPressed,
    required this.onCastPressed,
    required this.onBrightnessChanged,
    required this.systemVolume,
    required this.onSystemVolumeChanged,
    this.brightnessListenable,
    this.systemVolumeListenable,
    this.onStatsPressed,
    this.autoHideSeconds = 5,
    this.longPressRate = 2.0,
    this.fastForwardSeconds = 10,
    this.fastBackwardSeconds = 10,
    this.onVisibilityChanged,
  });

  final PlayerController playerController;
  final String title;
  final double brightness;
  final VoidCallback onBack;
  final VoidCallback onPlaylistPressed;
  final Future<void> Function({LayerLink? danmuBtnLink}) onDanmuToggle;
  final VoidCallback onDanmuSettings;
  final Future<void> Function(BuildContext, String)? onDanmuSearch;
  final Future<void> Function() onRateMenuShow;
  final Future<void> Function() onAudioMenuShow;
  final Future<void> Function() onSubtitleMenuShow;
  final Future<void> Function() onVersionMenuShow;
  final Future<void> Function({LayerLink? link}) onFitMenuShow;
  final VoidCallback onPipPressed;
  final Future<void> Function(BuildContext) onCastPressed;
  final ValueChanged<double> onBrightnessChanged;
  final double systemVolume;
  final ValueChanged<double> onSystemVolumeChanged;
  final ValueListenable<double>? brightnessListenable;
  final ValueListenable<double>? systemVolumeListenable;
  final VoidCallback? onStatsPressed;
  final int autoHideSeconds;
  final double longPressRate;
  final int fastForwardSeconds;
  final int fastBackwardSeconds;
  final ValueChanged<bool>? onVisibilityChanged;

  @override
  State<MobilePlayerControls> createState() => _MobilePlayerControlsState();
}

class _MobilePlayerControlsState extends State<MobilePlayerControls> {
  bool _visible = true;
  Timer? _hideTimer;
  Timer? _lockHintTimer;
  bool _lockStatus = false;
  bool _showLockedBubble = false;
  bool _isLongPressing = false;
  double _rateBeforeLongPress = 1.0;
  bool _isDialogShowing = false; // 追踪弹窗状态
  
  // 手势状态 (位置目标与进度条拖拽通过 ValueNotifier 局部刷新，避免滑动期全树 setState)
  bool _isSeekingByGesture = false;
  bool _isAdjustingVolume = false;
  bool _isAdjustingBrightness = false;
  Duration _startSeekPosition = Duration.zero;
  double _totalPanXDelta = 0.0;

  final ValueNotifier<Duration> _seekTargetNotifier =
      ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<bool> _isDraggingBarNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<Duration> _dragBarValueNotifier =
      ValueNotifier<Duration>(Duration.zero);

  final LayerLink _danmuBtnLink = LayerLink();
  final LayerLink _fitBtnLink = LayerLink(); // 新增适配按钮的 LayerLink

  @override
  void initState() {
    super.initState();
    _resetHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _lockHintTimer?.cancel();
    _seekTargetNotifier.dispose();
    _isDraggingBarNotifier.dispose();
    _dragBarValueNotifier.dispose();
    super.dispose();
  }

  void _resetHideTimer() {
    _hideTimer?.cancel();
    if (_lockStatus || _isDraggingBarNotifier.value) return;

    if (!_visible) {
      setState(() => _visible = true);
    }

    _hideTimer = Timer(Duration(seconds: widget.autoHideSeconds), () {
      if (mounted && !_lockStatus && widget.playerController.status == PlayerStatus.playing) {
        setState(() {
          _visible = false;
          // 缩回时如果弹窗还开着，强制关闭它
          if (_isDialogShowing) {
            Navigator.of(context).pop();
            _isDialogShowing = false;
          }
        });
        widget.onVisibilityChanged?.call(false);
      }
    });
  }

  void _triggerLockHint() {
    _lockHintTimer?.cancel();
    setState(() {
      _visible = true;
      _showLockedBubble = true;
    });
    _lockHintTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _lockStatus) {
        setState(() {
          _visible = false;
          _showLockedBubble = false;
        });
      }
    });
  }

  void _toggleControls() {
    if (_lockStatus) {
      if (_visible || _showLockedBubble) {
        _lockHintTimer?.cancel();
        setState(() {
          _visible = false;
          _showLockedBubble = false;
        });
      } else {
        _triggerLockHint();
      }
      return;
    }

    setState(() {
      _visible = !_visible;
      // 手动隐藏时，也要同步关闭所有弹窗浮层
      if (!_visible && _isDialogShowing) {
        Navigator.of(context).pop();
        _isDialogShowing = false;
      }
    });
    widget.onVisibilityChanged?.call(_visible);
    if (_visible) _resetHideTimer();
  }

  // --- 手势处理 ---

  void _onLongPressStart(LongPressStartDetails details) {
    if (_lockStatus) {
      _triggerLockHint();
      return;
    }
    _rateBeforeLongPress = widget.playerController.playbackRate;
    setState(() => _isLongPressing = true);
    unawaited(
      widget.playerController.setPlaybackRate(
        widget.longPressRate,
        persist: false,
      ),
    );
    HapticFeedback.mediumImpact();
  }

  void _onLongPressEnd(LongPressEndDetails details) {
    _restoreLongPressRate();
  }

  void _restoreLongPressRate() {
    if (!_isLongPressing) return;
    setState(() => _isLongPressing = false);
    unawaited(
      widget.playerController.setPlaybackRate(
        _rateBeforeLongPress,
        persist: false,
      ),
    );
  }

  void _onPanStart(DragStartDetails details) {
    if (_lockStatus) {
      _triggerLockHint();
      return;
    }
    if (!widget.playerController.videoEngine.isInitialized) return;
    final size = MediaQuery.sizeOf(context);
    
    _isSeekingByGesture = false;
    _isAdjustingVolume = false;
    _isAdjustingBrightness = false;

    if (details.globalPosition.dx < size.width * 0.2) {
      _isAdjustingBrightness = true;
    } else if (details.globalPosition.dx > size.width * 0.8) {
      _isAdjustingVolume = true;
    } else {
      _isSeekingByGesture = true;
      _totalPanXDelta = 0.0;
      _startSeekPosition = widget.playerController.position;
      _seekTargetNotifier.value = _startSeekPosition;
    }
    _hideTimer?.cancel();
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_lockStatus) return;
    final size = MediaQuery.sizeOf(context);

    if (_isAdjustingBrightness) {
      final delta = -details.delta.dy / size.height;
      final currentBrightness =
          widget.brightnessListenable?.value ?? widget.brightness;
      widget.onBrightnessChanged((currentBrightness + delta).clamp(0.0, 1.0));
    } else if (_isAdjustingVolume) {
      final delta = -details.delta.dy / size.height;
      final currentVolume =
          widget.systemVolumeListenable?.value ?? widget.systemVolume;
      final newVol = (currentVolume + delta).clamp(0.0, 1.0);
      widget.onSystemVolumeChanged(newVol);
    } else if (_isSeekingByGesture) {
      _totalPanXDelta += details.delta.dx;
      final ratio = _totalPanXDelta / size.width;
      final target = _startSeekPosition + Duration(seconds: (ratio * 90).toInt());
      _seekTargetNotifier.value = target.clamp(
        Duration.zero,
        widget.playerController.duration,
      );
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_lockStatus) return;
    if (_isSeekingByGesture) {
      unawaited(widget.playerController.seekTo(_seekTargetNotifier.value));
    }
    setState(() {
      _isSeekingByGesture = false;
      _isAdjustingVolume = false;
      _isAdjustingBrightness = false;
    });
    _resetHideTimer();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.playerController.isInPipMode) return const SizedBox.shrink();

    final theme = locator<ThemeManager>().current;

    return GestureDetector(
      onTap: _toggleControls,
      onDoubleTapDown: (details) {
         if (_lockStatus) {
           _triggerLockHint();
           return;
         }
         final size = MediaQuery.sizeOf(context);
         if (details.globalPosition.dx < size.width / 3) {
           unawaited(
             widget.playerController.seekRelative(
               Duration(seconds: -widget.fastBackwardSeconds),
             ),
           );
         } else if (details.globalPosition.dx > size.width * 2 / 3) {
           unawaited(
             widget.playerController.seekRelative(
               Duration(seconds: widget.fastForwardSeconds),
             ),
           );
         } else {
           unawaited(widget.playerController.togglePlayPause());
         }
      },
      onLongPressStart: _onLongPressStart,
      onLongPressEnd: _onLongPressEnd,
      onLongPressCancel: _restoreLongPressRate,
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        children: [
          // 1. 顶部栏
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutQuart,
            top: (_visible && !_lockStatus) ? 0 : -100,
            left: 0,
            right: 0,
            child: RepaintBoundary(
              child: MobilePlayerTopBar(
                title: widget.title,
                visible: _visible && !_lockStatus,
                onBack: widget.onBack,
                onDanmuToggle: () async {
                  _isDialogShowing = true;
                  await widget.onDanmuToggle(danmuBtnLink: _danmuBtnLink);
                  if (mounted) _isDialogShowing = false;
                },
                onFitPressed: () async {
                  _isDialogShowing = true;
                  await widget.onFitMenuShow(link: _fitBtnLink);
                  if (mounted) _isDialogShowing = false;
                },
                onCastPressed: () async {
                  _isDialogShowing = true;
                  await widget.onCastPressed(context);
                  if (mounted) _isDialogShowing = false;
                },
                onPipPressed: widget.onPipPressed,
                onStatsPressed: widget.onStatsPressed,
                danmuBtnLink: _danmuBtnLink,
                fitBtnLink: _fitBtnLink,
              ),
            ),
          ),

          if (_lockStatus && _showLockedBubble)
            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: Center(
                child: MobileIOSBlurContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  backgroundColor: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.lock_fill, color: Colors.white, size: 14),
                      const SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context)!.screenLockedHint,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 2. 交互状态 (Toast/Loader)
          RepaintBoundary(
            child: _buildCenterStatus(theme),
          ),

          // 3. 锁定按钮
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            left: _visible ? 24 : -80,
            top: 0, bottom: 0,
            child: Center(
              child: RepaintBoundary(
                child: _LockButton(
                  locked: _lockStatus,
                  onTap: () {
                    final nextLocked = !_lockStatus;
                    _lockHintTimer?.cancel();
                    setState(() {
                      _lockStatus = nextLocked;
                      _showLockedBubble = nextLocked;
                    });
                    if (nextLocked) {
                      _triggerLockHint();
                    } else {
                      _resetHideTimer();
                    }
                  },
                ),
              ),
            ),
          ),

          // 4. 底部控制栏
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            bottom: (_visible && !_lockStatus) ? 0 : -200, // 恢复正常位置
            left: 0, right: 0,
            child: RepaintBoundary(
              child: MobilePlayerBottomBar(
                theme: theme,
                volume: (widget.systemVolumeListenable?.value ?? widget.systemVolume) * 100,
                totalDuration: widget.playerController.duration,
                currentPosition: _isDraggingBarNotifier.value
                    ? _dragBarValueNotifier.value
                    : widget.playerController.position,
                positionStream: widget.playerController.positionStream,
                isDraggingBar: _isDraggingBarNotifier.value,
                dragBarValue: _dragBarValueNotifier.value,
                isDraggingBarListenable: _isDraggingBarNotifier,
                dragBarValueListenable: _dragBarValueNotifier,
                volumeListenable: widget.systemVolumeListenable,
                isPlaying: widget.playerController.status == PlayerStatus.playing,
                isMuted: (widget.systemVolumeListenable?.value ?? widget.systemVolume) == 0,
                playbackRate: widget.playerController.playbackRate,
                hasPrevious: widget.playerController.hasPrevious,
                hasNext: widget.playerController.hasNext,
                onInteraction: _resetHideTimer,
                onDragStart: (val) {
                  _dragBarValueNotifier.value = Duration(milliseconds: val.toInt());
                  _isDraggingBarNotifier.value = true;
                  _hideTimer?.cancel();
                },
                onDragChanged: (val) {
                  _dragBarValueNotifier.value = Duration(milliseconds: val.toInt());
                },
                onDragEnd: (val) {
                  unawaited(
                    widget.playerController.seekTo(
                      Duration(milliseconds: val.toInt()),
                    ),
                  );
                  _isDraggingBarNotifier.value = false;
                  _resetHideTimer();
                },
                onMuteToggle: () {
                  final currentVolume =
                      widget.systemVolumeListenable?.value ?? widget.systemVolume;
                  widget.onSystemVolumeChanged(currentVolume == 0 ? 0.5 : 0);
                },
                onPlayToggle: () {
                  _resetHideTimer();
                  unawaited(widget.playerController.togglePlayPause());
                },
                onPreviousPressed: () {
                  _resetHideTimer();
                  unawaited(widget.playerController.playPrevious());
                },
                onNextPressed: () {
                  _resetHideTimer();
                  unawaited(widget.playerController.playNext());
                },
                onRateMenuShow: () async {
                   _isDialogShowing = true;
                   await widget.onRateMenuShow();
                   if (mounted) _isDialogShowing = false;
                },
                onPlaylistPressed: widget.onPlaylistPressed,
                onVersionPressed: () async {
                   _isDialogShowing = true;
                   await widget.onVersionMenuShow();
                   if (mounted) _isDialogShowing = false;
                },
                onSubtitlePressed: () async {
                   _isDialogShowing = true;
                   await widget.onSubtitleMenuShow();
                   if (mounted) _isDialogShowing = false;
                },
                onAudioPressed: () async {
                   _isDialogShowing = true;
                   await widget.onAudioMenuShow();
                   if (mounted) _isDialogShowing = false;
                },
                seriesName: widget.playerController.currentItem?.seriesName,
                episodeName: widget.playerController.currentItem?.name,
              ),
            ),
          ),

          // 5. 手势反馈层
          RepaintBoundary(
            child: MobileGestureOverlay(
              isAdjustingVolume: _isAdjustingVolume,
              isAdjustingBrightness: _isAdjustingBrightness,
              isSeekingByGesture: _isSeekingByGesture,
              volume: (widget.systemVolumeListenable?.value ?? widget.systemVolume) * 100,
              brightness: widget.brightnessListenable?.value ?? widget.brightness,
              seekTarget: _seekTargetNotifier.value,
              currentPosition: _startSeekPosition,
              totalDuration: widget.playerController.duration,
              volumeListenable: widget.systemVolumeListenable,
              brightnessListenable: widget.brightnessListenable,
              seekTargetListenable: _seekTargetNotifier,
              isDraggingBarListenable: _isDraggingBarNotifier,
              dragBarValueListenable: _dragBarValueNotifier,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterStatus(AppTheme theme) {
     if (widget.playerController.status == PlayerStatus.buffering) {
       return const Center(child: MobileQuantumLoader(size: 44));
     }
     if (_isLongPressing) {
       return Center(
         child: MobileIOSBlurContainer(
           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
           backgroundColor: Colors.black26,
           borderRadius: BorderRadius.circular(20),
           child: Text(
             AppLocalizations.of(context)!
                 .longPressSpeedPlaying(widget.longPressRate.toString()),
             style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
           ),
         ),
       );
     }
     return const SizedBox();
  }
}

class _LockButton extends StatelessWidget {
  const _LockButton({required this.locked, required this.onTap});
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MobileIOSBlurContainer(
    backgroundColor: Colors.black26,
    shape: BoxShape.circle,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Icon(locked ? Icons.lock_rounded : Icons.lock_open_rounded, color: Colors.white, size: 26),
      ),
    ),
  );
}

extension on Duration {
  Duration clamp(Duration min, Duration max) {
    if (this < min) return min;
    if (this > max) return max;
    return this;
  }
}
