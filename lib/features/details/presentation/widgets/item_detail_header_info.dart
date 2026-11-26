import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 详情页标题与元数据组件
/// 将标题、评分、年份及分类整合为一体，放置于海报下方的内容区域
class ItemDetailHeaderInfo extends StatelessWidget {
  const ItemDetailHeaderInfo({
    super.key,
    required this.item,
    required this.theme,
  });

  final EmbyItem item;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTitleGroup(),
          const SizedBox(height: 12),
          _buildMetadataRow(),
          const SizedBox(height: 8),
          if (item.genres != null && item.genres!.isNotEmpty)
            Text(
              item.genres!.join(' · '),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.onSurface.withValues(alpha: 0.6),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      );

  Widget _buildTitleGroup() => Column(
        children: [
          if (item.type == 'Episode' && item.seriesName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                item.seriesName!,
                style: TextStyle(
                  color: theme.onSurface.withValues(alpha: 0.4),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          Text(
            item.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.onSurface,
            fontSize: AppTheme.defaultLargeTitleFontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              height: 1.2,
            ),
          ),
        ],
      );

  Widget _buildMetadataRow() {
    final List<Widget> children = [];

    // 评分
    if (item.communityRating != null) {
      children.add(const Icon(Icons.star_rounded, color: Colors.amber, size: 18));
      children.add(const SizedBox(width: 4));
      children.add(Text(
        item.communityRating!.toStringAsFixed(1),
        style: TextStyle(
          color: theme.onSurface,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ));
    }

    // 分隔符
    void addSeparator() {
      if (children.isNotEmpty) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text('·', style: TextStyle(color: theme.onSurface.withValues(alpha: 0.2), fontSize: 16)),
        ));
      }
    }

    // 年份
    if (item.productionYear != null) {
      addSeparator();
      children.add(Text(
        item.productionYear.toString(),
        style: TextStyle(color: theme.onSurface.withValues(alpha: 0.7), fontSize: 14, fontWeight: FontWeight.w500),
      ));
    }

    // 时长
    if (item.runTimeTicks != null) {
      addSeparator();
      final minutes = (item.runTimeTicks! / 600000000).toInt();
      children.add(Text(
        '$minutes 分钟',
        style: TextStyle(color: theme.onSurface.withValues(alpha: 0.7), fontSize: 14, fontWeight: FontWeight.w500),
      ));
    }

    if (children.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}
