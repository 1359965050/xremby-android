import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/details/logic/details_cubit.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';

/// 详情页顶部背景组件
/// 负责模糊封面与渐变遮罩渲染
class DetailAppBarBackground extends StatelessWidget {
  const DetailAppBarBackground({
    super.key,
    required this.item,
    this.isScrolling = false,
    this.heroTag,
    this.backgroundColor,
  });

  final EmbyItem item;
  final bool isScrolling;
  final String? heroTag;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final headerInfo = item.id.isNotEmpty ? DetailsCubit.calculateHeaderInfo(item) : null;
    if (headerInfo == null) return const SizedBox.shrink();

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 底层大图
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 240,
            child: EmbyImage(
              itemId: headerInfo.imageUrl,
              imageTag: headerInfo.imageTag,
              imageType: headerInfo.imageType,
              enableHero: true,
              heroTag: heroTag ?? '${item.id}_header',
              maxWidth: 1280,
              maxHeight: 720,
            ),
          ),

          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.65),
                  Colors.black.withValues(alpha: 0.3),
                  Colors.black.withValues(alpha: 0.3),
                  (backgroundColor ?? Theme.of(context).scaffoldBackgroundColor).withValues(alpha: 0.8),
                  (backgroundColor ?? Theme.of(context).scaffoldBackgroundColor),
                ],
                stops: const [0, 0.3, 0.7, 0.9, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
