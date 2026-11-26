/// 媒体库筛选/排序配置模型
library;

/// 排序方式枚举
enum LibrarySortBy {
  name('名称', 'SortName'),
  dateAdded('添加时间', 'DateCreated'),
  lastUpdated('更新日期', 'DateLastContentAdded'),
  productionYear('发行年份', 'ProductionYear'),
  communityRating('评分', 'CommunityRating'),
  random('随机', 'Random');

  const LibrarySortBy(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

/// 排序方向枚举
enum SortOrder {
  ascending('升序', 'Ascending'),
  descending('降序', 'Descending');

  const SortOrder(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

/// 媒体库筛选状态
class LibraryFilterState {
  const LibraryFilterState({
    this.sortBy = LibrarySortBy.name,
    this.sortOrder = SortOrder.ascending,
    this.years = const [],
    this.genres = const [],
    this.minRating,
  });

  final LibrarySortBy sortBy;
  final SortOrder sortOrder;
  final List<int> years; // 选中的年份
  final List<String> genres; // 选中的类型/标签
  final double? minRating; // 最低评分

  /// 是否有任何筛选条件
  bool get hasFilters =>
      years.isNotEmpty || genres.isNotEmpty || minRating != null;

  /// 复制并修改
  LibraryFilterState copyWith({
    LibrarySortBy? sortBy,
    SortOrder? sortOrder,
    List<int>? years,
    List<String>? genres,
    double? minRating,
    bool clearMinRating = false,
  }) => LibraryFilterState(
    sortBy: sortBy ?? this.sortBy,
    sortOrder: sortOrder ?? this.sortOrder,
    years: years ?? this.years,
    genres: genres ?? this.genres,
    minRating: clearMinRating ? null : (minRating ?? this.minRating),
  );

  /// 转换为 API 参数
  Map<String, String> toApiParams() {
    final params = <String, String>{
      'SortBy': sortBy.apiValue,
      'SortOrder': sortOrder.apiValue,
    };

    if (years.isNotEmpty) {
      params['Years'] = years.join(',');
    }

    if (genres.isNotEmpty) {
      params['Genres'] = genres.join('|'); // Emby 使用 | 分隔多个类型
    }

    if (minRating != null) {
      params['MinCommunityRating'] = minRating.toString();
    }

    return params;
  }
}
