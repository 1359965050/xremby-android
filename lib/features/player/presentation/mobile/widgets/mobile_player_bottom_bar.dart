import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:xremby/shared/theme/app_theme.dart';

/// 移动端专属播放器底部控制栏
class MobilePlayerBottomBar extends StatefulWidget {
  const MobilePlayerBottomBar({
    super.key,
    required this.theme,
    required this.volume,
    required this.totalDuration,
    required this.currentPosition,
    required this.positionStream,
    required this.isDraggingBar,
    required this.dragBarValue,
    required this.isPlaying,
    required this.isMuted,
    required this.playbackRate,
    required this.onDragStart,
    required this.onDragChanged,
    required this.onDragEnd,
    required this.onMuteToggle,
    required this.onPlayToggle,
    required this.onPreviousPressed,
    required this.onNextPressed,
    required this.onRateMenuShow,
    required this.onPlaylistPressed,
    required this.onVersionPressed,
    required this.onSubtitlePressed,
    required this.onAudioPressed,
    this.hasPrevious = true,
    this.hasNext = true,
    this.isDraggingBarListenable,
    this.dragBarValueListenable,
    this.volumeListenable,
    this.onInteraction,
    this.seriesName,
    this.episodeName,
  });

  final AppTheme theme;
  final double volume;
  final Duration totalDuration;
  final Duration currentPosition;
  final Stream<Duration> positionStream;
  final bool isDraggingBar;
  final Duration dragBarValue;
  final bool isPlaying;
  final bool isMuted;
  final double playbackRate;
  final void Function(double) onDragStart;
  final void Function(double) onDragChanged;
  final void Function(double) onDragEnd;
  final VoidCallback onMuteToggle;
  final VoidCallback onPlayToggle;
  final VoidCallback onPreviousPressed;
  final VoidCallback onNextPressed;
  final Future<void> Function() onRateMenuShow;
  final VoidCallback onPlaylistPressed;
  final VoidCallback onVersionPressed;
  final VoidCallback onSubtitlePressed;
  final VoidCallback onAudioPressed;
  final bool hasPrevious;
  final bool hasNext;
  final ValueListenable<bool>? isDraggingBarListenable;
  final ValueListenable<Duration>? dragBarValueListenable;
  final ValueListenable<double>? volumeListenable;
  final VoidCallback? onInteraction;
  final String? seriesName;
  final String? episodeName;

  @override
  State<MobilePlayerBottomBar> createState() => _MobilePlayerBottomBarState();
}

class _MobilePlayerBottomBarState extends State<MobilePlayerBottomBar> {
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final String minutes = twoDigits(duration.inMinutes.remainder(60));
    final String seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return '${twoDigits(duration.inHours)}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final double maxDuration = widget.totalDuration.inMilliseconds.toDouble();
    final Listenable seekListenable = Listenable.merge([
      ?widget.isDraggingBarListenable,
      ?widget.dragBarValueListenable,
    ]);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => widget.onInteraction?.call(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onInteraction ?? () {},
        onDoubleTapDown: (_) {},
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.6),
                Colors.transparent,
              ],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. 信息与功能
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.seriesName != null)
                          Text(
                            widget.seriesName!,
                            style: const TextStyle(color: Colors.white60, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (widget.episodeName != null)
                          Text(
                            widget.episodeName!,
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  _buildIconButton(CupertinoIcons.timer, widget.onRateMenuShow, label: widget.playbackRate != 1.0 ? '${widget.playbackRate}x' : null),
                  const SizedBox(width: 8),
                  _buildIconButton(Icons.layers_outlined, widget.onVersionPressed),
                  const SizedBox(width: 8),
                  _buildIconButton(Icons.subtitles_outlined, widget.onSubtitlePressed),
                  const SizedBox(width: 8),
                  _buildIconButton(Icons.volume_up_outlined, widget.onAudioPressed),
                  const SizedBox(width: 8),
                  _buildIconButton(CupertinoIcons.list_bullet, widget.onPlaylistPressed),
                ],
              ),
              const SizedBox(height: 4),

              // 2 & 3. 时间与拖拽条 (仅此处订阅 positionStream 与拖拽状态，避免整栏高频重建)
              StreamBuilder<Duration>(
                stream: widget.positionStream,
                initialData: widget.currentPosition,
                builder: (context, snapshot) {
                  final streamPosition = snapshot.data ?? widget.currentPosition;
                  return ListenableBuilder(
                    listenable: seekListenable,
                    builder: (context, _) {
                      final isDragging =
                          widget.isDraggingBarListenable?.value ?? widget.isDraggingBar;
                      final dragValue =
                          widget.dragBarValueListenable?.value ?? widget.dragBarValue;
                      final effectivePosition =
                          isDragging ? dragValue : streamPosition;
                      final double sliderValue = effectivePosition.inMilliseconds
                          .toDouble()
                          .clamp(0.0, maxDuration > 0 ? maxDuration : 0.0);

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(effectivePosition),
                                style: const TextStyle(color: Colors.white70, fontSize: 10),
                              ),
                              Text(
                                _formatDuration(widget.totalDuration),
                                style: const TextStyle(color: Colors.white70, fontSize: 10),
                              ),
                            ],
                          ),
                          Transform.translate(
                            offset: const Offset(0, -2),
                            child: SliderTheme(
                              data: SliderThemeData(
                                trackHeight: 6,
                                activeTrackColor: Colors.white,
                                inactiveTrackColor: Colors.white24,
                                thumbColor: Colors.white,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                overlayShape: SliderComponentShape.noOverlay,
                              ),
                              child: Slider(
                                value: sliderValue,
                                max: maxDuration,
                                onChangeStart: widget.onDragStart,
                                onChanged: widget.onDragChanged,
                                onChangeEnd: widget.onDragEnd,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),

                  const SizedBox(height: 4),

                  // 4. 核心控制
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildIconButton(
                        Icons.skip_previous_rounded,
                        widget.onPreviousPressed,
                        size: 32,
                        color: widget.hasPrevious ? Colors.white : Colors.white.withValues(alpha: 0.35),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minSize: const Size(44, 44),
                      ),
                      const SizedBox(width: 24),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: const Size(48, 48),
                        onPressed: widget.onPlayToggle,
                        child: Icon(
                          widget.isPlaying ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                      const SizedBox(width: 24),
                      _buildIconButton(
                        Icons.skip_next_rounded,
                        widget.onNextPressed,
                        size: 32,
                        color: widget.hasNext ? Colors.white : Colors.white.withValues(alpha: 0.35),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minSize: const Size(44, 44),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
  }

  Widget _buildIconButton(
    IconData icon,
    VoidCallback? onTap, {
    double size = 24,
    String? label,
    LayerLink? link,
    Color color = Colors.white,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 4),
    Size minSize = Size.zero,
  }) {
    final widget = CupertinoButton(
      padding: padding,
      minimumSize: minSize,
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: size),
          if (label != null) ...[
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ],
      ),
    );
    if (link != null) {
      return CompositedTransformTarget(link: link, child: widget);
    }
    return widget;
  }
}
