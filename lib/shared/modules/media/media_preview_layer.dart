import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class MediaPreviewLayer extends StatelessWidget {
  const MediaPreviewLayer({
    super.key,
    required this.item,
    this.heroTag,
    this.onPlay,
    this.onDetails,
  });

  final EmbyItem item;
  final String? heroTag;
  final VoidCallback? onPlay;
  final VoidCallback? onDetails;

  static void show(
    BuildContext context,
    EmbyItem item, {
    String? heroTag,
    VoidCallback? onPlay,
    VoidCallback? onDetails,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          MediaPreviewLayer(
            item: item,
            heroTag: heroTag,
            onPlay: onPlay,
            onDetails: onDetails,
          ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final scale = Tween<double>(begin: 0.9, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        final opacity = animation;

        return FadeTransition(
          opacity: opacity,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final double width = size.width * 0.85;
    const double maxWidth = 450;
    final actualWidth = width > maxWidth ? maxWidth : width;

    final contentBox = DecoratedBox(
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.primary.withValues(alpha: 0.2)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 海报/预览图
            AspectRatio(
              aspectRatio: 16 / 9,
              child: EmbyImage(
                itemId: item.id,
                imageTag: item.backdropImageTag ?? item.primaryImageTag,
                imageType: item.backdropImageTag != null
                    ? 'Backdrop'
                    : 'Primary',
                width: actualWidth,
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 标题和评分
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: theme.titleStyle.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (item.communityRating != null) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.star, color: theme.primary, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                item.communityRating!.toStringAsFixed(1),
                                style: TextStyle(
                                  color: theme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 8),

                  // 年份和类型
                  Row(
                    children: [
                      if (item.productionYear != null) ...[
                        Text(
                          item.productionYear.toString(),
                          style: TextStyle(
                            color: theme.onSurface.withValues(alpha: 0.6),
                            fontSize: 14,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '•',
                            style: TextStyle(
                              color: theme.onSurface.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                      ],
                      Text(
                        _translateType(item.type, l10n),
                        style: TextStyle(
                          color: theme.onSurface.withValues(alpha: 0.6),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // 简介
                  if (item.overview != null && item.overview!.isNotEmpty)
                    Text(
                      item.overview!,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.onSurface.withValues(alpha: 0.8),
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),

                  const SizedBox(height: 24),

                  // 操作按钮
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            onPlay?.call();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primary,
                            foregroundColor: theme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            l10n.playNow,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            onDetails?.call();
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: theme.primary.withValues(alpha: 0.5),
                            ),
                            foregroundColor: theme.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            l10n.viewDetail,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ), // end Column
      ), // end SingleChildScrollView
    ); // end DecoratedBox (contentBox)

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: actualWidth,
          constraints: BoxConstraints(maxHeight: size.height * 0.7),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: contentBox,
            ),
          ),
        ),
      ),
    );
  }

  String _translateType(String type, AppLocalizations l10n) {
    switch (type) {
      case 'Movie':
        return l10n.typeMovie;
      case 'Series':
        return l10n.typeSeries;
      case 'Episode':
        return l10n.typeEpisode;
      case 'MusicVideo':
        return l10n.typeMusicVideo;
      case 'Video':
        return l10n.typeVideo;
      default:
        return type;
    }
  }
}
