import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';
import 'package:xremby/shared/components/fallback_error_widget.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class LibraryGrid extends StatelessWidget {
  const LibraryGrid({
    super.key,
    required this.viewsStream,
    required this.theme,
    required this.isMobile,
    required this.onItemTap,
    this.onItemPlay,
    required this.onRetry,
    this.horizontalPadding = 24.0,
  });

  final Stream<List<EmbyItem>> viewsStream;
  final AppTheme theme;
  final bool isMobile;
  final void Function(EmbyItem) onItemTap;
  final void Function(EmbyItem)? onItemPlay;
  final VoidCallback onRetry;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<EmbyItem>>(
        stream: viewsStream,
        builder: (context, snapshot) {
          // 错误处理
          if (snapshot.hasError) {
            return SliverToBoxAdapter(
              child: FallbackErrorWidget(
                error: snapshot.error,
                onRetry: onRetry,
              ),
            );
          }

          // 加载中
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SliverToBoxAdapter(
              child: SizedBox(
                height: isMobile ? 88.0 : 120.0,
                child: const Center(
                  child: AppLoadingIndicator(radius: 12),
                ),
              ),
            );
          }

          final items = snapshot.data ?? [];

          // 空数据
          if (items.isEmpty) {
            return SliverToBoxAdapter(
              child: Container(
                height: 120,
                alignment: Alignment.center,
                child: Text(
                  '暂无内容',
                  style: TextStyle(color: theme.onSurface.withValues(alpha: 0.38)),
                ),
              ),
            );
          }

          return SliverToBoxAdapter(
            child: RepaintBoundary(
              child: SizedBox(
                height: isMobile ? 101.0 : 110.0, // 调整媒体库高度以匹配继续观看的宽度
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  itemCount: items.length,
                  separatorBuilder: (ctx, index) => const SizedBox(width: 16),
                  itemBuilder: (context, index) => AspectRatio(
                    aspectRatio: 16 / 9.0,
                    child: PosterCard(
                      item: items[index],
                      contextPrefix: 'home',
                      imageType: 'Backdrop', // 使用backdrop作为媒体库封面更美观
                      onTap: () => onItemTap(items[index]),
                      onPlay: onItemPlay != null ? () => onItemPlay!(items[index]) : null,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
