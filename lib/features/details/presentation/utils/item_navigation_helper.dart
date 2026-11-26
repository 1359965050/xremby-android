import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/features/details/presentation/pages/item_detail_page.dart';

/// 详情页导航助手 (移动端专用)
/// 处理 Episode 重定向至 Series 的业务逻辑
class ItemNavigationHelper {
  /// 跳转到详情页
  static Future<void> pushItemDetail(
    BuildContext context,
    EmbyItem item, {
    String? heroTag,
    bool replace = false,
  }) {
    // [性能优化] 预热背景图，实现“无感”加载
    locator<MediaHelper>().precacheBackdrop(context, item.id, tag: item.backdropImageTag);

    Widget buildPage(EmbyItem targetItem, String? episodeId) => ItemDetailPage(
          item: targetItem,
          initialEpisodeId: episodeId,
          heroTag: heroTag ?? 'item-detail',
        );

    // 核心重定向逻辑：如果点击的是单集，且能找到系列 ID，则重定向至系列详情页
    if (item.isEpisode && item.seriesId != null && item.seriesId!.isNotEmpty) {
      // 构造一个系列存根 (Series Stub)
      final seriesStub = EmbyItem(
        id: item.seriesId!,
        name: item.seriesName ?? item.name,
        type: 'Series',
        imageTags: item.seriesPrimaryImageTag != null
            ? {'Primary': item.seriesPrimaryImageTag}
            : item.imageTags,
        seriesPrimaryImageTag: item.seriesPrimaryImageTag,
        parentPrimaryImageTag: item.parentPrimaryImageTag,
        backdropImageTags: item.parentBackdropImageTags,
      );

      final route = MaterialPageRoute<void>(
        builder: (_) => buildPage(seriesStub, item.id),
      );

      if (replace) {
        return Navigator.pushReplacement(context, route);
      } else {
        return Navigator.push(context, route);
      }
    } else {
      // 正常跳转 (电影、系列本身、季等)
      final route = MaterialPageRoute<void>(
        builder: (_) => buildPage(item, null),
      );

      if (replace) {
        return Navigator.pushReplacement(context, route);
      } else {
        return Navigator.push(context, route);
      }
    }
  }
}
