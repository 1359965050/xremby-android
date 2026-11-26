import 'package:xremby/data/models/emby_item.dart';

/// 聚合参数类 (用于 compute)
class AggregationParams {
  AggregationParams(this.items, this.limit);

  final List<EmbyItem> items;
  final int limit;
}

class MergeParams {
  MergeParams(this.resumeItems, this.nextUpItems);

  final List<EmbyItem> resumeItems;
  final List<EmbyItem> nextUpItems;
}

/// 负责处理 EmbyItem 的各种转换、聚合和合并逻辑
/// 
/// 将这些逻辑从 Repository 提取出来，有利于降低单个文件的复杂度，并方便测试。
class EmbyItemTransformer {
  /// 顶级解析函数 (用于 compute)
  static List<EmbyItem> parseItemList(dynamic responseData) {
    if (responseData == null) return [];

    List<dynamic> items;
    if (responseData is List) {
      items = responseData;
    } else if (responseData is Map<String, dynamic> &&
        responseData['Items'] != null) {
      items = responseData['Items'] as List<dynamic>;
    } else {
      return [];
    }

    return items
        .map((e) => EmbyItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static EmbyItem parseSingleItem(dynamic responseData) =>
      EmbyItem.fromJson(responseData as Map<String, dynamic>);

  /// 通用的单集聚合成剧集逻辑 (用于 compute)
  static List<EmbyItem> aggregateEpisodesToSeries(AggregationParams params) {
    final List<EmbyItem> groupedItems = [];
    final Set<String> processedSeriesIds = {};

    for (final item in params.items) {
      if (groupedItems.length >= params.limit) break;

      // 如果是单集，且包含剧集ID
      if (item.type == 'Episode' && item.seriesId != null) {
        if (!processedSeriesIds.contains(item.seriesId!)) {
          // 按照用户需求：剧集类的播放时间采用观看的播放顺序最后面的一集为基准，并显示该集的信息。
          // 因为 items 已经按照 DatePlayed 倒序排列，第一个遇到的就是最近观看的单集。
          // 直接保留该单集对象，UI 层 (HorizontalPlaybackCard) 天然兼容 Episode 并能正确提取进度和海报。
          groupedItems.add(item);
          // [修复] 补全遗漏的去重标记，防止同一剧集的多集被重复添加（进度可能为0的旧集混入）
          processedSeriesIds.add(item.seriesId!);
        }
      } else {
        // 电影或其他类型直接保留
        if (!processedSeriesIds.contains(item.id)) {
          processedSeriesIds.add(item.id);
          groupedItems.add(item);
        }
      }
    }

    return groupedItems;
  }

  /// 处理继续观看列表：去重 + 应用剧集封面
  static List<EmbyItem> processResumeItems(List<EmbyItem> items) {
    final List<EmbyItem> processed = [];
    final Set<String> seenIds = {}; // 用于 SeriesId 或 ItemId 去重

    for (final item in items) {
      // 兼容性：某些环境下 type 可能是小写
      final bool isEpisode = item.type.toLowerCase() == 'episode';
      final seriesId = item.seriesId;

      if (isEpisode && seriesId != null) {
        // 如果是单集，按 SeriesId 去重 (只显示该剧集最近看的一集)
        if (!seenIds.contains(seriesId)) {
          seenIds.add(seriesId);
          processed.add(item);
        }
      } else {
        // 电影或其他类型，按项目 ID 去重
        if (!seenIds.contains(item.id)) {
          seenIds.add(item.id);
          processed.add(item);
        }
      }
    }
    return processed;
  }

  /// 合并继续观看和下集待看
  static List<EmbyItem> mergeResumeAndNextUp(MergeParams params) {
    final List<EmbyItem> result = [];
    final Set<String> processedSeriesIds = {}; // 用于剧集去重
    final Set<String> processedItemIds = {};   // 用于单个项目去重

    // 1. 首先添加 Resume 项目 (由服务器按播放时间倒序排列，优先级最高)
    for (final item in params.resumeItems) {
      if (item.seriesId != null) {
        if (!processedSeriesIds.contains(item.seriesId!)) {
          result.add(item);
          processedSeriesIds.add(item.seriesId!);
          processedItemIds.add(item.id);
        }
      } else {
        if (!processedItemIds.contains(item.id)) {
          result.add(item);
          processedItemIds.add(item.id);
        }
      }
    }

    // 2. 添加 NextUp 项目 (填充剩余位置)
    for (final item in params.nextUpItems) {
      if (item.seriesId != null) {
        if (!processedSeriesIds.contains(item.seriesId!)) {
          result.add(item);
          processedSeriesIds.add(item.seriesId!);
          processedItemIds.add(item.id);
        }
      } else {
        if (!processedItemIds.contains(item.id)) {
          result.add(item);
          processedItemIds.add(item.id);
        }
      }
    }

    // 限制返回数量，通常前 20 条足够
    return result.take(20).toList();
  }
}
