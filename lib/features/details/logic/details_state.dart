import 'package:flutter/painting.dart';
import 'package:xremby/data/models/emby_item.dart';

enum DetailsStatus { initial, loading, success, failure }
enum EpisodeViewMode { thumbnail, number }

/// 详情页头部预计算参数，用于极致性能渲染与 Hero 对齐
class DetailHeaderInfo {
  const DetailHeaderInfo({
    required this.imageUrl,
    required this.imageTag,
    required this.imageType,
    required this.title,
    this.subtitle,
    this.mainColor,
  });

  final String imageUrl;
  final String? imageTag;
  final String imageType;
  final String title;
  final String? subtitle;
  final Color? mainColor;
}

class DetailsState {
  const DetailsState({
    this.status = DetailsStatus.initial,
    required this.rootItem,
    this.headerInfo,
    this.fullItem,
    this.activeItem,
    this.episodes = const [],
    this.seasonsMap = const {},
    this.similarItems = const [],
    this.otherServerResources = const [],
    this.errorMessage,
    this.selectedSeason,
    this.selectedSourceId,
    this.selectedAudioIndex,
    this.selectedSubtitleIndex,
    this.episodeViewMode = EpisodeViewMode.thumbnail,
    this.episodeSortAscending = true,
  });

  final DetailsStatus status;

  /// 详情页核心主体 (由外部传入的初始快照)
  final EmbyItem rootItem;

  /// 预计算的头部渲染信息
  final DetailHeaderInfo? headerInfo;

  /// 完整详细信息 (从 API 获取)
  final EmbyItem? fullItem;

  /// 当前活跃的操作目标 (当前播放/选中的集)
  final EmbyItem? activeItem;

  /// 剧集列表 (已聚合)
  final List<EmbyItem> episodes;

  /// 季度映射
  final Map<int, EmbyItem> seasonsMap;

  /// 相似推荐
  final List<EmbyItem> similarItems;

  /// 跨服资源
  final List<Map<String, dynamic>> otherServerResources;

  /// 错误信息
  final String? errorMessage;

  /// 当前选中的季度
  final int? selectedSeason;

  /// 当前选中的媒体源 ID
  final String? selectedSourceId;

  /// 当前选中的音轨索引
  final int? selectedAudioIndex;

  /// 当前选中的字幕索引
  final int? selectedSubtitleIndex;

  /// 剧集视图模式
  final EpisodeViewMode episodeViewMode;

  /// 剧集排序顺序
  final bool episodeSortAscending;

  DetailsState copyWith({
    DetailsStatus? status,
    EmbyItem? rootItem,
    DetailHeaderInfo? headerInfo,
    EmbyItem? fullItem,
    EmbyItem? activeItem,
    List<EmbyItem>? episodes,
    Map<int, EmbyItem>? seasonsMap,
    List<EmbyItem>? similarItems,
    List<Map<String, dynamic>>? otherServerResources,
    String? errorMessage,
    int? selectedSeason,
    String? selectedSourceId,
    int? selectedAudioIndex,
    int? selectedSubtitleIndex,
    EpisodeViewMode? episodeViewMode,
    bool? episodeSortAscending,
  }) =>
      DetailsState(
        status: status ?? this.status,
        rootItem: rootItem ?? this.rootItem,
        headerInfo: headerInfo ?? this.headerInfo,
        fullItem: fullItem ?? this.fullItem,
        activeItem: activeItem ?? this.activeItem,
        episodes: episodes ?? this.episodes,
        seasonsMap: seasonsMap ?? this.seasonsMap,
        similarItems: similarItems ?? this.similarItems,
        otherServerResources: otherServerResources ?? this.otherServerResources,
        errorMessage: errorMessage ?? this.errorMessage,
        selectedSeason: selectedSeason ?? this.selectedSeason,
        selectedSourceId: selectedSourceId ?? this.selectedSourceId,
        selectedAudioIndex: selectedAudioIndex ?? this.selectedAudioIndex,
        selectedSubtitleIndex: selectedSubtitleIndex ?? this.selectedSubtitleIndex,
        episodeViewMode: episodeViewMode ?? this.episodeViewMode,
        episodeSortAscending: episodeSortAscending ?? this.episodeSortAscending,
      );
}
