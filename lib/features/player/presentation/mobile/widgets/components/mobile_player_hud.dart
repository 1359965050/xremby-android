import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';

enum HudType { volume, brightness, seek }

/// [设计] iOS 风格播放器 HUD (移动端专用)
/// 用于展示音量、亮度、进度调整反馈
class MobilePlayerHud extends StatelessWidget {
  const MobilePlayerHud({
    super.key,
    required this.type,
    required this.volume,
    required this.brightness,
    required this.seekPos,
    required this.totalDuration,
    required this.currentPosition,
    this.themeColor = Colors.white,
  });

  final HudType type;
  final double volume;
  final double brightness;
  final Duration seekPos;
  final Duration totalDuration;
  final Duration currentPosition;
  final Color themeColor;

  @override
  Widget build(BuildContext context) => Center(
        child: MobileIOSBlurContainer(
          padding: const EdgeInsets.all(20),
          backgroundColor: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
          child: _buildContent(),
        ),
      );

  Widget _buildContent() {
    switch (type) {
      case HudType.volume:
        return _buildBarHud(
          icon: volume == 0 ? CupertinoIcons.speaker_slash_fill : CupertinoIcons.speaker_2_fill,
          label: '音量',
          percent: volume / 100,
        );
      case HudType.brightness:
        return _buildBarHud(
          icon: CupertinoIcons.sun_max_fill,
          label: '亮度',
          percent: brightness,
        );
      case HudType.seek:
        final isForward = seekPos >= currentPosition;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isForward ? CupertinoIcons.forward_fill : CupertinoIcons.backward_fill,
              color: themeColor,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              _formatDuration(seekPos),
              style: TextStyle(
                color: themeColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ' / ${_formatDuration(totalDuration)}',
              style: TextStyle(
                color: themeColor.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ],
        );
    }
  }

  Widget _buildBarHud({required IconData icon, required String label, required double percent}) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: themeColor, size: 40),
          const SizedBox(height: 16),
          Container(
            width: 120,
            height: 4,
            decoration: BoxDecoration(
              color: themeColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percent.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: themeColor,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(color: themeColor.withValues(alpha: 0.4), blurRadius: 4),
                  ],
                ),
              ),
            ),
          ),
        ],
      );

  String _formatDuration(Duration d) {
    final hh = d.inHours;
    final mm = d.inMinutes.remainder(60);
    final ss = d.inSeconds.remainder(60);
    if (hh > 0) {
      return '$hh:${mm.toString().padLeft(2, '0')}:${ss.toString().padLeft(2, '0')}';
    }
    return '${mm.toString().padLeft(2, '0')}:${ss.toString().padLeft(2, '0')}';
  }
}
