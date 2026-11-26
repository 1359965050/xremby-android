import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/home/presentation/widgets/home_section_wrapper.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';

class HomeLatestSection extends StatelessWidget {
  const HomeLatestSection({
    super.key,
    required this.library,
    required this.items,
    this.totalCount,
    required this.isMobile,
    required this.onLoadLatest,
    required this.onItemTap,
    this.onItemPlay,
    this.horizontalPadding = 16.0,
  });

  final EmbyItem library;
  final List<EmbyItem>? items;
  final int? totalCount;
  final bool isMobile;
   final void Function(EmbyItem) onLoadLatest;
  final void Function(EmbyItem, {String? heroTag}) onItemTap;
  final void Function(EmbyItem, {String? heroTag})? onItemPlay;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    // 如果数据已加载且为空，直接不渲染整个板块
    if (items != null && items!.isEmpty) return const SizedBox.shrink();

    // 依然保留按需加载触发（兜底机制）
    if (items == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onLoadLatest(library);
      });
    }

    final height = isMobile ? 184.0 : 224.0;
    final theme = Theme.of(context);

    // 内部构建逻辑：骨架屏 vs 实际内容
    final Widget content = items == null
        ? SizedBox(
            height: height,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              separatorBuilder: (ctx, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: (height - 36) / 1.5,
                    height: height - 36,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                        width: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: (height - 36) / 1.5 * 0.7,
                    height: 12,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          )
        : RepaintBoundary(
            child: SizedBox(
              height: height,
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                cacheExtent: 600.0,
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                itemCount: items!.length,
                separatorBuilder: (ctx, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = items![index];
                  const double estimatedTextHeight = 36.0;
                  final double posterWidth = (height - estimatedTextHeight) / 1.5;

                  return SizedBox(
                    width: posterWidth,
                    child: PosterCard(
                      item: item,
                      contextPrefix: 'latest_${library.id}_',
                      showDetails: true,
                      showRating: true,
                      onTap: () {
                        final tag = 'latest_${library.id}_${item.id}';
                        onItemTap(item, heroTag: tag);
                      },
                      onPlay: onItemPlay != null ? () {
                        final tag = 'latest_${library.id}_${item.id}';
                        onItemPlay!(item, heroTag: tag);
                      } : null,
                    ),
                  );
                },
              ),
            ),
          );

    return Column(
      children: [
        HomeSectionWrapper(
          title: '最新${library.name}',
          isMobile: isMobile,
          horizontalPadding: horizontalPadding,
          onActionTap: () => onItemTap(library),
          actionLabel: (totalCount ?? 0) > 0 ? '$totalCount' : null,
          child: content,
        ),
      ],
    );
  }
}
