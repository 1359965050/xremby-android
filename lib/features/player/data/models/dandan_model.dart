class DandanAnime {
  DandanAnime({
    required this.animeId,
    required this.animeTitle,
    required this.type,
    required this.typeDescription,
    required this.imageUrl,
    required this.source,
    this.danmakuCount,
  });

  factory DandanAnime.fromJson(Map<String, dynamic> json) => DandanAnime(
    animeId: json['animeId'] as int,
    animeTitle: json['animeTitle'] as String,
    type: json['type'] as String,
    typeDescription: json['typeDescription'] as String,
    imageUrl: json['imageUrl'] as String,
    source: json['source'] as String? ?? 'other',
    danmakuCount:
        json['danmakuCount'] as int? ??
        json['count'] as int? ??
        json['comments'] as int? ??
        json['danmu'] as int? ??
        json['total'] as int? ??
        json['comment_count'] as int?,
  );

  final int animeId;
  final String animeTitle;
  final String type;
  final String typeDescription;
  final String imageUrl;
  final String source;
  final int? danmakuCount;
}

class DandanEpisode {
  DandanEpisode({
    required this.episodeId,
    required this.episodeTitle,
    required this.episodeNumber,
    this.danmakuCount,
  });

  factory DandanEpisode.fromJson(Map<String, dynamic> json) => DandanEpisode(
    episodeId: json['episodeId'] as int,
    episodeTitle: json['episodeTitle'] as String,
    episodeNumber: json['episodeNumber'] as String,
    danmakuCount:
        json['danmakuCount'] as int? ??
        json['count'] as int? ??
        json['comments'] as int? ??
        json['danmu'] as int? ??
        json['total'] as int? ??
        json['comment_count'] as int?,
  );

  final int episodeId;
  final String episodeTitle;
  final String episodeNumber;
  final int? danmakuCount;
}

class DandanComment {
  // Dandan v2 comment structure usually:
  // { "cid": 123, "p": "1.5,1,16777215,..." , "m": "hello" }
  // p: time,mode,color,unix_timestamp

  DandanComment({required this.cid, required this.p, required this.m});

  factory DandanComment.fromJson(Map<String, dynamic> json) => DandanComment(
    cid: json['cid'] as int? ?? 0,
    p: json['p'] as String? ?? '',
    m: json['m'] as String? ?? '',
  );

  final String p; // time, type, color, author combined string
  final String m; // message
  final int cid;
}

class DandanCommentResponse {
  DandanCommentResponse({required this.count, required this.comments});

  factory DandanCommentResponse.fromJson(Map<String, dynamic> json) =>
      DandanCommentResponse(
        count: json['count'] as int? ?? 0,
        comments:
            (json['comments'] as List<dynamic>?)
                ?.map((e) => DandanComment.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  final int count;
  final List<DandanComment> comments;
}

/// 自动匹配结果 (danmu_api /api/v2/match)
class MatchResult {
  MatchResult({
    required this.isMatched,
    this.animeId,
    this.animeTitle,
    this.episodeId,
    this.episodeTitle,
    this.sources = const [],
    this.episodeNumber = '',
    this.count = 0,
    this.allMatches = const [],
  });

  factory MatchResult.fromJson(Map<String, dynamic> json) {
    final isMatched = json['isMatched'] as bool? ?? false;
    final matches = json['matches'] as List<dynamic>? ?? [];

    if (!isMatched || matches.isEmpty) {
      return MatchResult(isMatched: false);
    }

    final parsedMatches = matches
        .map((e) => MatchResultItem.fromJson(e as Map<String, dynamic>))
        .toList();

    // 默认选取第一个作为主要匹配
    final first = parsedMatches[0];

    return MatchResult(
      isMatched: true,
      animeId: first.animeId,
      animeTitle: first.animeTitle,
      episodeId: first.episodeId,
      episodeTitle: first.episodeTitle,
      episodeNumber: first.episodeNumber,
      sources: first.sources,
      allMatches: parsedMatches,
    );
  }

  final bool isMatched;
  final int? animeId;
  final String? animeTitle;
  final int? episodeId;
  final String? episodeTitle;
  final List<String> sources;
  final String episodeNumber;
  final int count;

  /// 所有潜在匹配项
  final List<MatchResultItem> allMatches;

  /// 是否是合并源 (包含 & 字符)
  bool get isAggregated => sources.any((s) => s.contains('&'));

  MatchResult copyWith({
    bool? isMatched,
    int? animeId,
    String? animeTitle,
    int? episodeId,
    String? episodeTitle,
    List<String>? sources,
    String? episodeNumber,
    int? count,
    List<MatchResultItem>? allMatches,
  }) => MatchResult(
    isMatched: isMatched ?? this.isMatched,
    animeId: animeId ?? this.animeId,
    animeTitle: animeTitle ?? this.animeTitle,
    episodeId: episodeId ?? this.episodeId,
    episodeTitle: episodeTitle ?? this.episodeTitle,
    sources: sources ?? this.sources,
    episodeNumber: episodeNumber ?? this.episodeNumber,
    count: count ?? this.count,
    allMatches: allMatches ?? this.allMatches,
  );
}

/// 具体的匹配项
class MatchResultItem {
  MatchResultItem({
    required this.animeId,
    required this.animeTitle,
    required this.episodeId,
    required this.episodeTitle,
    required this.episodeNumber,
    required this.type,
    required this.sources,
  });

  factory MatchResultItem.fromJson(Map<String, dynamic> json) =>
      MatchResultItem(
        animeId: json['animeId'] as int? ?? 0,
        animeTitle: json['animeTitle'] as String? ?? '',
        episodeId: json['episodeId'] as int? ?? 0,
        episodeTitle: json['episodeTitle'] as String? ?? '',
        episodeNumber: json['episodeNumber']?.toString() ?? '',
        type: json['type'] as String? ?? '',
        sources:
            (json['sources'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
      );

  final int animeId;
  final String animeTitle;
  final int episodeId;
  final String episodeTitle;
  final String episodeNumber;
  final String type;
  final List<String> sources;

  bool get isAggregated => sources.any((s) => s.contains('&'));
}
