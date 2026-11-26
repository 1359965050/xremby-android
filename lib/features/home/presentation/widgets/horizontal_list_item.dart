import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';

class HorizontalListItem extends StatelessWidget {
  const HorizontalListItem({
    super.key,
    required this.item,
    required this.aspectRatio,
    required this.contextPrefix,
    required this.isWide,
    required this.onTap,
    this.onPlay,
    this.showRating = false,
  });

  final EmbyItem item;
  final double aspectRatio;
  final String contextPrefix;
  final bool isWide;
  final void Function(EmbyItem, {String? heroTag}) onTap;
  final void Function(EmbyItem, {String? heroTag})? onPlay;
  final bool showRating;

  @override
  Widget build(BuildContext context) {
    // [UI优化] 对于单集(Episode)，模仿 Emby 官方样式：
    // 标题显示系列名(SeriesName)，副标题显示集数信息(Sx:Ex - Name)
    String? titleOverride;
    String? subtitleOverride;

    if (item.type == 'Episode') {
      // 标题优先显示 SeriesName，如果没有则显示 Name
      titleOverride = item.seriesName ?? item.name;
      // 副标题构建: "S1:E4 - 标题"
      final season = item.parentIndexNumber ?? 1;
      final episode = item.indexNumber ?? 0;
      subtitleOverride = 'S$season:E$episode - ${item.name}';
    }

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: PosterCard(
        item: item,
        contextPrefix: contextPrefix,
        // 这样更像 Emby 官方的"继续观看"样式
        imageType: isWide ? 'Backdrop' : 'Primary',
        showDetails: true, // 开启详情显示
        showRating: showRating,
        titleOverride: titleOverride,
        subtitleOverride: subtitleOverride,
        useOverlayDetails: true, // 开启叠加详情模式，防止内容被挤压
        onTap: () {
          final tag = '${contextPrefix}_${item.id}';
          onTap(item, heroTag: tag);
        },
        onPlay: onPlay != null ? () {
          final tag = '${contextPrefix}_${item.id}';
          onPlay!(item, heroTag: tag);
        } : null,
      ),
    );
  }
}
