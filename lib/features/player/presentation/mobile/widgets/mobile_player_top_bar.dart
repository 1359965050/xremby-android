import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';

/// 移动端专属播放器顶部工具栏 (适配 Safe Area 和 刘海屏)
class MobilePlayerTopBar extends StatelessWidget {
  const MobilePlayerTopBar({
    super.key,
    required this.title,
    required this.visible,
    required this.onBack,
    this.onDanmuToggle,
    this.onCastPressed,
    this.onPipPressed,
    this.onFitPressed,
    this.onStatsPressed,
    this.fitBtnLink,
    this.danmuBtnLink,
  });

  final String title;
  final bool visible;
  final VoidCallback onBack;
  final VoidCallback? onDanmuToggle;
  final VoidCallback? onCastPressed;
  final VoidCallback? onPipPressed;
  final VoidCallback? onFitPressed;
  final VoidCallback? onStatsPressed;
  final LayerLink? fitBtnLink;
  final LayerLink? danmuBtnLink;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isNarrow = screenWidth < 420;

    return Container(
      padding: const EdgeInsets.only(
        top: 12,
        bottom: 4,
        left: 12,
        right: 12,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.5),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          _buildIconButton(CupertinoIcons.multiply, onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          
          const _MobileNetworkSpeedIndicator(),
          const SizedBox(width: 10),

          if (context.select<SettingsCubit, bool>((c) => c.state.isPipEnabled))
            _buildIconButton(Icons.picture_in_picture_alt_rounded, onPipPressed),

          if (context.select<SettingsCubit, bool>((c) => c.state.isCastEnabled) && !isNarrow)...[
            const SizedBox(width: 8),
            _buildIconButton(CupertinoIcons.tv, onCastPressed),
          ],

          const SizedBox(width: 8),
          _buildDanmuButton(onDanmuToggle, link: danmuBtnLink),

          const SizedBox(width: 8),
          _buildIconButton(CupertinoIcons.arrow_left_right_square, onFitPressed, link: fitBtnLink),

          if (onStatsPressed != null) ...[
            const SizedBox(width: 4),
            _buildIconButton(CupertinoIcons.chart_bar_alt_fill, onStatsPressed),
          ],
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback? onTap, {LayerLink? link}) {
    final widget = CupertinoButton(
      padding: const EdgeInsets.all(8),
      minimumSize: Size.zero,
      onPressed: onTap,
      child: Icon(icon, color: Colors.white, size: 24),
    );
    if (link != null) {
      return CompositedTransformTarget(link: link, child: widget);
    }
    return widget;
  }

  Widget _buildDanmuButton(VoidCallback? onTap, {LayerLink? link}) {
    final widget = CupertinoButton(
      padding: const EdgeInsets.all(8),
      minimumSize: Size.zero,
      onPressed: onTap,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1.2),
        ),
        alignment: Alignment.center,
        child: const Text(
          '弹',
          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ),
    );
    if (link != null) {
      return CompositedTransformTarget(link: link, child: widget);
    }
    return widget;
  }
}

class _MobileNetworkSpeedIndicator extends StatelessWidget {
  const _MobileNetworkSpeedIndicator();

  @override
  Widget build(BuildContext context) {
    final playerController = context.read<PlayerController>();
    return ValueListenableBuilder<double>(
      valueListenable: playerController.networkSpeedNotifier,
      builder: (context, speed, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          _formatSpeed(speed),
          style: const TextStyle(color: Colors.white, fontSize: 9, fontFamily: 'monospace'),
        ),
      ),
    );
  }

  String _formatSpeed(double bytes) {
    if (bytes < 1024) return '${bytes.toInt()} B/s';
    final kbps = bytes / 1024;
    if (kbps < 1000) {
      return '${kbps.toStringAsFixed(1)} KB/s';
    }
    final mbps = kbps / 1024;
    return '${mbps.toStringAsFixed(1)} MB/s';
  }
}
