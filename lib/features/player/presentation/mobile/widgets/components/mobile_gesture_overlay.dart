import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_hud.dart';

/// 手势覆盖层组件
///
/// 显示音量、亮度、快进等手势操作的UI反馈
/// 现已统一调用 MobilePlayerHud 以实现极致的 iOS 视觉效果
class MobileGestureOverlay extends StatelessWidget {
  const MobileGestureOverlay({
    super.key,
    required this.isAdjustingVolume,
    required this.isAdjustingBrightness,
    required this.isSeekingByGesture,
    required this.volume,
    required this.brightness,
    required this.seekTarget,
    required this.currentPosition,
    required this.totalDuration,
    this.volumeListenable,
    this.brightnessListenable,
    this.seekTargetListenable,
    this.isDraggingBarListenable,
    this.dragBarValueListenable,
  });

  final bool isAdjustingVolume;
  final bool isAdjustingBrightness;
  final bool isSeekingByGesture;
  final double volume; // 0-100
  final double brightness; // 0-1
  final Duration seekTarget;
  final Duration currentPosition;
  final Duration totalDuration;
  final ValueListenable<double>? volumeListenable;
  final ValueListenable<double>? brightnessListenable;
  final ValueListenable<Duration>? seekTargetListenable;
  final ValueListenable<bool>? isDraggingBarListenable;
  final ValueListenable<Duration>? dragBarValueListenable;

  @override
  Widget build(BuildContext context) {
    final mergedListenable = Listenable.merge([
      ?volumeListenable,
      ?brightnessListenable,
      ?seekTargetListenable,
      ?isDraggingBarListenable,
      ?dragBarValueListenable,
    ]);

    return ListenableBuilder(
      listenable: mergedListenable,
      builder: (context, _) {
        final effectiveVolume =
            volumeListenable != null ? volumeListenable!.value * 100 : volume;
        final effectiveBrightness = brightnessListenable?.value ?? brightness;
        final isDraggingBar = isDraggingBarListenable?.value ?? false;
        final effectiveSeekTarget = isDraggingBar
            ? (dragBarValueListenable?.value ?? seekTarget)
            : (seekTargetListenable?.value ?? seekTarget);

        if (isAdjustingVolume) {
          return MobilePlayerHud(
            type: HudType.volume,
            brightness: effectiveBrightness,
            volume: effectiveVolume,
            seekPos: Duration.zero,
            totalDuration: Duration.zero,
            currentPosition: currentPosition,
          );
        }

        if (isAdjustingBrightness) {
          return MobilePlayerHud(
            type: HudType.brightness,
            brightness: effectiveBrightness,
            volume: effectiveVolume,
            seekPos: Duration.zero,
            totalDuration: Duration.zero,
            currentPosition: currentPosition,
          );
        }

        if (isSeekingByGesture || isDraggingBar) {
          return MobilePlayerHud(
            type: HudType.seek,
            brightness: effectiveBrightness,
            volume: effectiveVolume,
            seekPos: effectiveSeekTarget,
            totalDuration: totalDuration,
            currentPosition: currentPosition,
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}
