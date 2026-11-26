import 'package:xremby/data/models/emby_item.dart';

/// 首页聚合快照模型
class HomeViewSnapshot {
  const HomeViewSnapshot({
    this.libraries,
    this.resumeItems,
    this.latestItems = const {},
    this.totalCounts = const {},
    this.isLoading = false,
    this.version = 0,
    this.librariesMap = const {},
    this.carouselItems = const [],
  });

  /// 从各个 Subject 的当前值构建快照
  factory HomeViewSnapshot.fromSeeds({
    required List<EmbyItem>? libraries,
    required List<EmbyItem>? resumeItems,
    required Map<String, List<EmbyItem>?> latestItems,
    required Map<String, int?> totalCounts,
    List<EmbyItem> carouselItems = const [],
    bool isLoading = false,
  }) =>
      HomeViewSnapshot(
        libraries: libraries,
        librariesMap: <String, EmbyItem>{for (final item in (libraries ?? <EmbyItem>[])) item.id: item},
        resumeItems: resumeItems,
        latestItems: latestItems,
        totalCounts: totalCounts,
        carouselItems: carouselItems,
        isLoading: isLoading,
        version: 1, // 初始有数据的版本
      );

  /// 媒体库列表 (Libraries)
  final List<EmbyItem>? libraries;

  /// 媒体库映射库 (libraryId -> EmbyItem)，用于 O(1) 快速访问
  final Map<String, EmbyItem> librariesMap;

  /// 继续播放/待播剧集 (Resume/NextUp)
  final List<EmbyItem>? resumeItems;

  /// 各媒体库的最新项 (Latest Items map: libraryId -> items)
  final Map<String, List<EmbyItem>?> latestItems;

  /// 各媒体库的项目总数 (Library total counts: libraryId -> count)
  final Map<String, int?> totalCounts;
  
  /// 轮播图项目 (Carousel Items)
  final List<EmbyItem> carouselItems;

  /// 全局加载状态
  final bool isLoading;

  /// 状态版本号，用于快速检测变更
  final int version;

  HomeViewSnapshot copyWith({
    List<EmbyItem>? libraries,
    List<EmbyItem>? resumeItems,
    Map<String, List<EmbyItem>?>? latestItems,
    Map<String, int?>? totalCounts,
    List<EmbyItem>? carouselItems,
    bool? isLoading,
  }) {
    // 检查任何字段是否发生了变化
    final bool hasChanged = libraries != null ||
        resumeItems != null ||
        latestItems != null ||
        totalCounts != null ||
        carouselItems != null ||
        isLoading != null;

    final newLibraries = libraries ?? this.libraries;
    Map<String, EmbyItem>? newMap;
    if (libraries != null) {
      newMap = <String, EmbyItem>{for (final item in libraries) item.id: item};
    }

    return HomeViewSnapshot(
      libraries: newLibraries,
      librariesMap: newMap ?? librariesMap,
      resumeItems: resumeItems ?? this.resumeItems,
      latestItems: latestItems ?? this.latestItems,
      totalCounts: totalCounts ?? this.totalCounts,
      carouselItems: carouselItems ?? this.carouselItems,
      isLoading: isLoading ?? this.isLoading,
      version: hasChanged ? version + 1 : version,
    );
  }

  /// 初始为空的快照
  static const empty = HomeViewSnapshot();

  /// 加载中的快照
  static const loading = HomeViewSnapshot(isLoading: true, version: -1);
}
