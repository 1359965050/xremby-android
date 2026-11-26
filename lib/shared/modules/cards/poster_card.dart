import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class PosterCard extends StatefulWidget {
  const PosterCard({
    super.key,
    required this.item,
    this.aspectRatio = 2 / 3,
    this.imageType = 'Primary',
    this.onTap,
    this.onPlay,
    this.contextPrefix,
    this.showDetails = false,
    this.showRating = false,
    this.showEpisodeCount = true,
    this.centerTitle = false,
    this.titleOverride,
    this.subtitleOverride,
    this.useOverlayDetails = false,
  });
  final EmbyItem item;
  final double aspectRatio;
  final String imageType;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final String? contextPrefix;
  final bool showDetails;
  final bool showRating;
  final bool showEpisodeCount;
  final bool centerTitle;
  final String? titleOverride;
  final String? subtitleOverride;
  final bool useOverlayDetails;

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  // [极限优化] 统全端建议禁用标签 BackdropFilter。在大量卡片场景下，模糊运算开销极大，透明度 (0.5) 足以保证视觉效果。
  // 在低端设备或移动端（iOS/Android），必须强制禁用该昂贵组件以维持 120FPS。
  bool get _shouldShowBlur => false;

  // 使用 ValueNotifier 独立管理悬停状态，不触发组件整体重绘
  final ValueNotifier<bool> _isHoveredNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _isPressedNotifier = ValueNotifier(false);

  @override
  void dispose() {
    _isHoveredNotifier.dispose();
    _isPressedNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SettingsCubit, SettingsState>(
      bloc: locator<SettingsCubit>(),
      buildWhen: (prev, curr) => 
          prev.isEpisodeCountHidden != curr.isEpisodeCountHidden ||
          prev.isRatingHidden != curr.isRatingHidden,
      builder: (context, settingsState) {
        final theme = locator<ThemeManager>().current;
        final l10n = AppLocalizations.of(context)!;
        final imageInfo = _getSmartImageInfo();
        final showEpisodeCount = widget.showEpisodeCount && !settingsState.isEpisodeCountHidden;

        return MouseRegion(
          onEnter: (_) => _isHoveredNotifier.value = true,
          onExit: (_) => _isHoveredNotifier.value = false,
          cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: GestureDetector(
            onTapDown: widget.onTap != null ? (_) => _isPressedNotifier.value = true : null,
            onTapUp: widget.onTap != null ? (_) => _isPressedNotifier.value = false : null,
            onTapCancel: widget.onTap != null ? () => _isPressedNotifier.value = false : null,
            onTap: widget.onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final Widget content = DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.onSurface.withValues(alpha: 0.1), width: 0.5),
                        ),
                        child: RepaintBoundary(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                LayoutBuilder(
                                  builder: (context, constraints) => EmbyImage(
                                    itemId: imageInfo.itemId,
                                    imageTag: imageInfo.tag,
                                    imageType: imageInfo.type,
                                    maxWidth: constraints.maxWidth.isFinite 
                                        ? constraints.maxWidth.toInt() : null,
                                    maxHeight: constraints.maxHeight.isFinite 
                                        ? constraints.maxHeight.toInt() : null,
                                    enableHero: true,
                                    heroTag: widget.contextPrefix != null
                                        ? '${widget.contextPrefix}_${widget.item.id}'
                                        : null,
                                  ),
                                ),
                                // 评分标签 (左上角)
                                if (widget.showRating && !settingsState.isRatingHidden && 
                                    widget.item.communityRating != null && widget.item.communityRating! > 0)
                                  Positioned(
                                    top: 9,
                                    left: 9,
                                    child: _buildLabel(
                                      icon: Icons.star_rounded,
                                      iconColor: Colors.amber,
                                      text: widget.item.communityRating!.toStringAsFixed(1),
                                    ),
                                  ),
                                // 集数标签
                                if (showEpisodeCount && 
                                    (widget.item.type == 'Series' || widget.item.isFolder || widget.item.recursiveItemCount != null || widget.item.childCount != null))
                                  Positioned(
                                    bottom: 9,
                                    right: 9,
                                    child: Builder(
                                      builder: (context) {
                                        final count = widget.item.recursiveItemCount ?? widget.item.childCount;
                                        if (count == null || count <= 0) {
                                          return const SizedBox.shrink();
                                        }
                                        return _buildLabel(
                                          icon: Icons.tv_rounded,
                                          iconColor: Colors.lightBlue,
                                          text: l10n.episodesCount(count),
                                        );
                                      },
                                    ),
                                  ),
                                // 剩余时间标签
                                if (widget.item.type != 'Series' && widget.item.remainingMinutes != null && !widget.useOverlayDetails)
                                  Positioned(
                                    bottom: 9,
                                    right: 9,
                                    child: _buildLabel(
                                      icon: Icons.access_time_filled_rounded,
                                      iconColor: Colors.orangeAccent,
                                      text: l10n.remainingMinutes(widget.item.remainingMinutes!),
                                    ),
                                  ),
                                // 叠加详情 (标题和副标题)
                                if (widget.showDetails && widget.useOverlayDetails)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(10, 20, 10, 10),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            theme.background.withValues(alpha: 0.5),
                                            theme.background.withValues(alpha: 0.8),
                                          ],
                                          stops: const [0.0, 0.4, 1.0],
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            widget.titleOverride ?? widget.item.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: theme.onBackground,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            widget.subtitleOverride ?? 
                                              (widget.item.productionYear?.toString() ?? ''),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: theme.onBackground.withValues(alpha: 0.7),
                                              fontSize: 10,
                                            ),
                                          ),
                                          if (widget.item.remainingMinutes != null) ...[
                                            const SizedBox(height: 4),
                                            _buildLabel(
                                              icon: Icons.access_time_filled_rounded,
                                              iconColor: Colors.orangeAccent,
                                              text: l10n.remainingMinutes(widget.item.remainingMinutes!),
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

                      // [春式触感反馈] 移动端点击动效: Scale 0.98, Opacity 0.85
                      return ValueListenableBuilder<bool>(
                        valueListenable: _isPressedNotifier,
                        builder: (context, isPressed, _) => AnimatedScale(
                          scale: isPressed ? 0.98 : 1.0,
                          duration: const Duration(milliseconds: 100),
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            opacity: isPressed ? 0.85 : 1.0,
                            duration: const Duration(milliseconds: 100),
                            child: content,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (widget.showDetails && !widget.useOverlayDetails) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      crossAxisAlignment: widget.centerTitle
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.titleOverride ?? widget.item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: widget.centerTitle ? TextAlign.center : TextAlign.left,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        () {
                          final year = widget.item.productionYear?.toString();
                          if (year == null || year.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          
                          final displaySubtitle = [
                            year,
                          ].join(' · ');

                          return Text(
                            widget.subtitleOverride ?? displaySubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: widget.centerTitle ? TextAlign.center : TextAlign.left,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.2,
                            ),
                          );
                        }(),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );

  Widget _buildLabel({
    required IconData icon,
    required Color iconColor,
    required String text,
  }) {
    final theme = locator<ThemeManager>().current;
    final labelContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: theme.background.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: theme.onBackground.withValues(alpha: 0.12),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: iconColor),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              color: theme.onBackground,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    // [性能优化] 如果平台本身不支持模糊 (如移动端)，直接返回基础标签，跳过交互式监听器构建
    if (!_shouldShowBlur) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: labelContent,
      );
    }

    return ValueListenableBuilder<bool>(
      valueListenable: locator.performance.isScrollingFast,
      builder: (context, isScrolling, _) {
        // [极限优化] 如果正在滚动，则降级为无模糊内容的标签
        if (isScrolling) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: labelContent,
          );
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: labelContent,
          ),
        );
      },
    );
  }

  /// 智能图片选择逻辑
  ({String itemId, String? tag, String type}) _getSmartImageInfo() {
    String targetItemId = widget.item.id;
    String? finalTag;
    String finalType = widget.imageType;

    if (widget.imageType == 'Backdrop') {
      if (widget.item.backdropImageTag != null) {
        finalTag = widget.item.backdropImageTag;
      } else if (widget.item.imageTags != null && widget.item.imageTags!.containsKey('Backdrop')) {
        finalTag = widget.item.imageTags!['Backdrop'] as String?;
      } else if (widget.item.type == 'Episode' && widget.item.primaryImageTag != null) {
        finalTag = widget.item.primaryImageTag;
        finalType = 'Primary';
      } else if (widget.item.parentBackdropImageTags != null && widget.item.parentBackdropImageTags!.isNotEmpty) {
        finalTag = widget.item.parentBackdropImageTags!.first as String?;
        if (widget.item.seriesId != null) {
          targetItemId = widget.item.seriesId!;
        } else if (widget.item.parentId != null) {
          targetItemId = widget.item.parentId!;
        }
      } else if (widget.item.imageTags != null && widget.item.imageTags!.containsKey('Thumb')) {
        finalTag = widget.item.imageTags!['Thumb'] as String?;
        finalType = 'Thumb';
      } else if (widget.item.seriesPrimaryImageTag != null) {
        finalTag = widget.item.seriesPrimaryImageTag;
        finalType = 'Primary';
        if (widget.item.seriesId != null) {
          targetItemId = widget.item.seriesId!;
        }
      } else if (widget.item.primaryImageTag != null) {
        finalTag = widget.item.primaryImageTag;
        finalType = 'Primary';
      }
    } else {
      if (widget.item.type == 'Episode') {
        if (widget.aspectRatio > 1.0) {
          if (widget.item.primaryImageTag != null) {
            finalTag = widget.item.primaryImageTag;
            finalType = 'Primary';
          } else if (widget.item.imageTags != null && widget.item.imageTags!.containsKey('Thumb')) {
            finalTag = widget.item.imageTags!['Thumb'] as String?;
            finalType = 'Thumb';
          } else if (widget.item.backdropImageTag != null) {
            finalTag = widget.item.backdropImageTag;
            finalType = 'Backdrop';
          } else if (widget.item.parentBackdropImageTags != null && widget.item.parentBackdropImageTags!.isNotEmpty) {
            finalTag = widget.item.parentBackdropImageTags!.first as String?;
            finalType = 'Backdrop';
            if (widget.item.seriesId != null) {
              targetItemId = widget.item.seriesId!;
            } else if (widget.item.parentId != null) {
              targetItemId = widget.item.parentId!;
            }
          }
        } else {
          if (widget.item.seriesPrimaryImageTag != null) {
            finalTag = widget.item.seriesPrimaryImageTag;
            finalType = 'Primary';
            if (widget.item.seriesId != null) {
              targetItemId = widget.item.seriesId!;
            }
          } else if (widget.item.primaryImageTag != null) {
            finalTag = widget.item.primaryImageTag;
            finalType = 'Primary';
          }
        }
      }

      if (finalTag == null) {
        if (widget.item.primaryImageTag != null) {
          finalTag = widget.item.primaryImageTag;
        } else if (widget.item.seriesPrimaryImageTag != null) {
          finalTag = widget.item.seriesPrimaryImageTag;
          if (widget.item.seriesId != null) {
            targetItemId = widget.item.seriesId!;
          }
        }
      }
    }

    return (itemId: targetItemId, tag: finalTag, type: finalType);
  }
}
