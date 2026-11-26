import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/features/player/core/base_video_engine.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/l10n/app_localizations.dart';

/// 实时播放诊断信息面板 (Stats for Nerds)
class MobilePlayerStatsOverlay extends StatelessWidget {
  const MobilePlayerStatsOverlay({
    super.key,
    required this.controller,
  });

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ValueListenableBuilder<PlaybackStats>(
      valueListenable: controller.statsNotifier,
      builder: (context, stats, _) {
        final hwLabel =
            (stats.hwdecCurrent == 'no' || stats.hwdecCurrent == '--')
                ? l10n.statsSwDec
                : stats.hwdecCurrent;

        return MobileIOSBlurContainer(
          width: 248,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          backgroundColor: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.chart_bar_alt_fill,
                        color: Colors.white70,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.statsForNerds,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => controller.setStatsEnabled(false),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(
                        CupertinoIcons.xmark,
                        color: Colors.white70,
                        size: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildRow(l10n.statsResolution, stats.resolutionLabel),
              _buildRow(l10n.statsVideoCodec, stats.videoCodec),
              _buildRow(l10n.statsAudioCodec, stats.audioCodec),
              _buildRow(l10n.statsHwDec, hwLabel),
              _buildRow(
                l10n.statsFps,
                stats.fps > 0 ? stats.fps.toStringAsFixed(2) : '--',
              ),
              _buildRow(
                l10n.statsBuffer,
                '${stats.demuxerCacheDuration.toStringAsFixed(1)}s',
              ),
              _buildRow(
                l10n.statsNetworkSpeed,
                _formatSpeed(stats.networkSpeedBytesPerSec),
              ),
              _buildRow(
                l10n.statsDroppedFrames,
                stats.droppedFrames.toString(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 11,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );

  String _formatSpeed(double bytes) {
    if (bytes < 1024) return '${bytes.toInt()} B/s';
    final kbps = bytes / 1024;
    if (kbps < 1024) return '${kbps.toStringAsFixed(1)} KB/s';
    final mbps = kbps / 1024;
    return '${mbps.toStringAsFixed(1)} MB/s';
  }
}
