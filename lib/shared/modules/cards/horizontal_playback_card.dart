import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class HorizontalPlaybackCard extends StatefulWidget {
  const HorizontalPlaybackCard({
    super.key,
    required this.item,
    required this.onTap,
    this.showProgress = true,
  });

  final EmbyItem item;
  final VoidCallback onTap;
  final bool showProgress;

  @override
  State<HorizontalPlaybackCard> createState() => _HorizontalPlaybackCardState();
}

class _HorizontalPlaybackCardState extends State<HorizontalPlaybackCard> {
  final ValueNotifier<bool> _isHoveredNotifier = ValueNotifier(false);

  String _formatDuration(int ticks) {
    if (ticks <= 0) return '00:00';
    final seconds = ticks ~/ 10000000;
    final duration = Duration(seconds: seconds);
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    final String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return '${duration.inHours}:$twoDigitMinutes:$twoDigitSeconds';
    }
    return '$twoDigitMinutes:$twoDigitSeconds';
  }

  String _formatTimeAgo(DateTime? date, AppLocalizations l10n) {
    if (date == null) return '';
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return l10n.timeJustNow;
    if (diff.inHours < 1) return l10n.timeMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l10n.timeHoursAgo(diff.inHours);
    if (diff.inDays < 30) return l10n.timeDaysAgo(diff.inDays);
    return l10n.timeFormatMD(date.month, date.day);
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final l10n = AppLocalizations.of(context)!;
    final themeData = Theme.of(context);
    
    // image resolution
    String targetItemId = widget.item.id;
    String? finalTag;
    String finalType = 'Primary'; // poster default

    // smart image picking for poster (vertical)
    if (widget.item.type == 'Episode') {
      if (widget.item.seriesPrimaryImageTag != null) {
        finalTag = widget.item.seriesPrimaryImageTag;
        finalType = 'Primary';
        if (widget.item.seriesId != null) targetItemId = widget.item.seriesId!;
      } else if (widget.item.primaryImageTag != null) {
        finalTag = widget.item.primaryImageTag;
        finalType = 'Primary';
      }
    } else {
      if (widget.item.primaryImageTag != null) {
        finalTag = widget.item.primaryImageTag;
        finalType = 'Primary';
      } else if (widget.item.backdropImageTag != null) {
        finalTag = widget.item.backdropImageTag;
        finalType = 'Backdrop';
      }
    }
    
    // title
    final title = widget.item.type == 'Episode' 
        ? (widget.item.seriesName ?? widget.item.name) 
        : widget.item.name;
    
    // subtitle
    final List<String> subtitleParts = [];
    if (widget.item.type == 'Episode') {
      final s = widget.item.parentIndexNumber != null ? 'S${widget.item.parentIndexNumber}' : '';
      final e = widget.item.indexNumber != null ? 'E${widget.item.indexNumber}' : '';
      final se = [s, e].where((e) => e.isNotEmpty).join(':');
      if (se.isNotEmpty) {
         subtitleParts.add('$se - ${widget.item.name}');
      } else {
         subtitleParts.add(widget.item.name);
      }
    } else {
      if (widget.item.productionYear != null) {
        subtitleParts.add('${widget.item.productionYear}');
      }
    }
    final timeAgo = _formatTimeAgo(widget.item.userData?.lastPlayedDate, l10n);
    if (timeAgo.isNotEmpty) {
      subtitleParts.add(timeAgo);
    }
    final subtitle = subtitleParts.join(' · ');

    // progress (for movies/episodes)
    final ticks = widget.item.userData?.playbackPositionTicks.toInt() ?? 0;
    final runTime = widget.item.runTimeTicks ?? 0;
    final progress = runTime > 0 ? (ticks / runTime).clamp(0.0, 1.0) : 0.0;
    final remainingTicks = runTime > ticks ? runTime - ticks : 0;

    // Series specific progress info
    final unplayedCount = widget.item.userData?.unplayedItemCount ?? 0;
    final totalEpisodes = widget.item.recursiveItemCount ?? 0;
    final hasEpisodeInfo = widget.item.isSeries && totalEpisodes > 0;
    final seriesProgress = hasEpisodeInfo ? ((totalEpisodes - unplayedCount) / totalEpisodes).clamp(0.0, 1.0) : 0.0;
    
    // Ensure played count is not negative
    final playedCount = (totalEpisodes - unplayedCount).clamp(0, totalEpisodes);
    
    final content = MouseRegion(
      onEnter: (_) => _isHoveredNotifier.value = true,
      onExit: (_) => _isHoveredNotifier.value = false,
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
         onTap: () {
           // iOS spring feedback (100ms scale down, but since we animate hover in desktop, mobile can skip or implement simple)
           widget.onTap();
         },
         child: Container(
           height: 104,
           decoration: BoxDecoration(
             color: theme.surface.withValues(alpha: 0.6), // Glassy card background
             borderRadius: BorderRadius.circular(16),
             border: Border.all(color: theme.onSurface.withValues(alpha: 0.06), width: 0.5),
           ),
           child: Row(
             children: [
                // Left Image
                Container(
                  width: 74, // 74 - 8 (padding) = 66. Height = 104 - 16 = 88. 66/88 = 3/4 poster ratio
                  padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: EmbyImage(
                      itemId: targetItemId,
                      imageTag: finalTag,
                      imageType: finalType,
                      enableHero: true,
                      heroTag: 'history_${widget.item.id}',
                    ),
                  )
                ),
                const SizedBox(width: 12),
                // Right Infos
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 12, right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: themeData.colorScheme.onSurface,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        // Subtitle
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.showProgress) ...[
                          const Spacer(),
                          // Bottom row
                          Row(
                            children: [
                              if (widget.item.isSeries) ...[
                                // Series episode info
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.primary.withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    l10n.typeSeries,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: theme.onPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  flex: 2,
                                  child: LayoutBuilder(
                                    builder: (context, constraints) => Container(
                                      height: 4,
                                      alignment: Alignment.centerLeft,
                                      decoration: BoxDecoration(
                                        color: theme.onSurfaceVariant.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                      child: Container(
                                        width: constraints.maxWidth * seriesProgress,
                                        decoration: BoxDecoration(
                                          color: theme.primary.withValues(alpha: 0.8),
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  flex: 3,
                                  child: Text(
                                    l10n.playedEpisodes(playedCount, totalEpisodes),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: theme.onSurfaceVariant.withValues(alpha: 0.7),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ] else ...[
                                // Current time pill
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.background.withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    _formatDuration(ticks),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: theme.onBackground,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // Progress bar
                                Expanded(
                                  flex: 2,
                                  child: LayoutBuilder(
                                    builder: (context, constraints) => Container(
                                      height: 4,
                                      alignment: Alignment.centerLeft,
                                      decoration: BoxDecoration(
                                        color: theme.onSurfaceVariant.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                      child: Container(
                                        width: constraints.maxWidth * progress,
                                        decoration: BoxDecoration(
                                          color: themeData.colorScheme.onSurface.withValues(alpha: 0.8),
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  flex: 3,
                                  child: Text(
                                    l10n.remainingWithTotal(
                                      _formatDuration(remainingTicks),
                                      _formatDuration(runTime),
                                    ),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: theme.onSurfaceVariant.withValues(alpha: 0.7),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
             ],
           ),
         ),
      ),
    );

    return RepaintBoundary(child: content);
  }
}
