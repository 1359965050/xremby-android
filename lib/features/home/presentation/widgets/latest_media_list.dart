import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class LatestMediaList extends StatelessWidget {
  const LatestMediaList({
    super.key,
    required this.viewsStream,
    required this.shouldLoadLatest,
    required this.latestItemsNotifiers,
    required this.libraryTotalCountNotifiers,
    required this.theme,
    required this.isMobile,
    required this.onLoadLatest,
    required this.onItemTap,
    this.onItemPlay,
    this.horizontalPadding = 24.0,
  });

  final Stream<List<EmbyItem>> viewsStream;
  final bool shouldLoadLatest;
  final Map<String, ValueNotifier<List<EmbyItem>?>> latestItemsNotifiers;
  final Map<String, ValueNotifier<int>> libraryTotalCountNotifiers;
  final AppTheme theme;
  final bool isMobile;
  final void Function(EmbyItem) onLoadLatest;
  final void Function(EmbyItem) onItemTap;
  final void Function(EmbyItem)? onItemPlay;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<EmbyItem>>(
        stream: viewsStream,
        builder: (context, snapshot) {
          if (!shouldLoadLatest || !snapshot.hasData || snapshot.data!.isEmpty) {
            return const SliverToBoxAdapter(child: SizedBox.shrink());
          }

          final libraries = snapshot.data!;

          return SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final library = libraries[index];

                // 检查并触发加载（局部刷新模式下由组件自身按需请求）
                final notifier = latestItemsNotifiers[library.id];
                if (notifier == null || notifier.value == null) {
                  onLoadLatest(library);
                }

                return _buildLatestSectionWithNotifier(context, library);
              },
              childCount: libraries.length,
            ),
          );
        },
      );

  Widget _buildLatestSectionWithNotifier(BuildContext context, EmbyItem library) {
    final itemsNotifier = latestItemsNotifiers[library.id] ?? ValueNotifier(null);
    final countNotifier = libraryTotalCountNotifiers[library.id] ?? ValueNotifier(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. 标题头：监听数量变化
        ValueListenableBuilder<int>(
          valueListenable: countNotifier,
          builder: (context, count, _) => _buildHeader(context, library, '最新${library.name}', count),
        ),
        // 2. 内容区：监听数据列表变化
        ValueListenableBuilder<List<EmbyItem>?>(
          valueListenable: itemsNotifier,
          builder: (context, items, _) {
            final height = isMobile ? 184.0 : 224.0;

            if (items == null) {
              return SizedBox(
                height: height,
                child: const Center(
                  child: AppLoadingIndicator(radius: 10),
                ),
              );
            }

            if (items.isEmpty) return const SizedBox.shrink();

            return RepaintBoundary(
              child: SizedBox(
                height: height,
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  cacheExtent: 500.0, // 预加载 1.5 倍宽度的可见项
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  itemCount: items.length,
                  separatorBuilder: (ctx, index) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    const double estimatedTextHeight = 36.0;
                    final double posterWidth = (height - estimatedTextHeight) / 1.5;

                    return SizedBox(
                      width: posterWidth,
                      child: PosterCard(
                        item: item,
                        contextPrefix: 'latest_${library.id}_',
                        showDetails: true,
                        showRating: true,
                        onTap: () => onItemTap(item),
                        onPlay: onItemPlay != null ? () => onItemPlay!(item) : null,
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, EmbyItem library, String title, int count) => Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 24, horizontalPadding, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          GestureDetector(
            onTap: () => onItemTap(library),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (count > 0) ...[
                    Text(
                      '$count',
                      style: TextStyle(
                        color: theme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.onSurface.withValues(alpha: 0.7),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
}
