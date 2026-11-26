import 'dart:convert';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' as fd;
import 'package:xremby/features/player/data/models/dandan_model.dart';
import 'package:xremby/features/player/data/models/danmu_model.dart';
import 'package:xremby/features/player/data/services/danmu_api_client.dart';
import 'package:xremby/features/player/data/services/danmu_settings.dart';
import 'package:xremby/shared/utils/logger.dart';

class DanmuService {
  DanmuService() {
    _client = DanmuApiClient(baseUrl: '');
  }

  late final DanmuApiClient _client;

  /// 获取弹幕 API 基础地址
  String? get _baseUrl {
    if (!DanmuSettings.isInitialized) return null;
    final url = DanmuSettings.instance.fullApiUrl;
    if (url.isEmpty) return null;
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// 确保 Client 始终使用最新的 BaseUrl
  void _ensureBaseUrl() {
    final currentBaseUrl = _baseUrl;
    if (currentBaseUrl != null) {
      _client.updateBaseUrl(currentBaseUrl);
    }
  }

  /// 是否禁止请求 (拦截向 API 的请求)
  bool isBlocked = false;

  /// [danmu_api] 通过标题搜索并加载弹幕
  /// [seasonNumber] 季号 (1-based)
  /// [episodeNumber] 集号 (1-based)
  Future<List<DanmuItem>> fetchDanmu(
    String titleOrFileName, {
    int? seasonNumber,
    int? episodeNumber,
    void Function(MatchResult)? onMatch,
  }) async {
    if (isBlocked) {
      LogService().i('🚫 [DanmuService] 请求被拦截: 媒体库已禁用弹幕', tag: 'DanmuService');
      return [];
    }
    if (_baseUrl == null) return [];
    _ensureBaseUrl();

    try {
      // 1. 自动匹配 (Match API)
      final bool isLikelyFile = titleOrFileName.contains('.');
      if (!isLikelyFile && episodeNumber != null) {
        // 跳过 autoMatch
      } else {
        final matchResult = await autoMatch(titleOrFileName);
        if (matchResult?.isMatched == true &&
            matchResult!.allMatches.isNotEmpty) {
          // [策略] 从所有候选匹配中选出最优的
          // 1. 聚合源优先 (包含 &)
          // 2. 如果存在 episodeNumber 且集号一致的优先
          final bestMatch = matchResult.allMatches.firstWhere(
            (m) => m.isAggregated,
            orElse: () => matchResult.allMatches.first,
          );

          MatchResult finalResult = matchResult.copyWith(
            animeId: bestMatch.animeId,
            animeTitle: bestMatch.animeTitle,
            episodeId: bestMatch.episodeId,
            episodeTitle: bestMatch.episodeTitle,
            episodeNumber: bestMatch.episodeNumber,
            sources: bestMatch.sources,
          );

          if (finalResult.episodeNumber.isEmpty && episodeNumber != null) {
            finalResult = finalResult.copyWith(
              episodeNumber: episodeNumber.toString(),
            );
          }

          onMatch?.call(finalResult);
          return await getComments(finalResult.episodeId!);
        }
      }

      // 2. 构造归一搜索关键词
      final String normalizedKeyword = normalizeTitle(
        titleOrFileName,
        removeSpaces: true,
      );
      String searchKeyword = normalizeTitle(titleOrFileName);
      if (seasonNumber != null && seasonNumber > 1) {
        final existingNums = _extractNumbers(searchKeyword);
        if (!existingNums.contains(seasonNumber)) {
          final isChineseEnd = RegExp(
            r'[\u4e00-\u9fa5]$',
          ).hasMatch(searchKeyword);
          searchKeyword = isChineseEnd
              ? '$searchKeyword$seasonNumber'
              : '$searchKeyword $seasonNumber';
        }
      }

      final allAnimes = await searchAnime(searchKeyword);
      LogService().d(
        'Danmu search results for "$searchKeyword": ${allAnimes.length} animes',
        tag: 'DanmuService',
      );

      if (allAnimes.isNotEmpty) {
        final matchedAnimes = allAnimes.where((a) {
          final normA = normalizeTitle(a.animeTitle, removeSpaces: true);
          final bool basicMatch =
              normA == normalizedKeyword ||
              normA.contains(normalizedKeyword) ||
              normalizedKeyword.contains(normA);

          if (!basicMatch) return false;

          final keywordNums = _extractNumbers(normalizedKeyword);
          final targetNums = _extractNumbers(normA);
          if (seasonNumber != null) {
            keywordNums.add(seasonNumber);
          }

          final meaningfulKeywordNums = keywordNums
              .where((n) => n < 20)
              .toSet();
          final meaningfulTargetNums = targetNums.where((n) => n < 20).toSet();

          if (meaningfulKeywordNums.isNotEmpty &&
              meaningfulTargetNums.isNotEmpty) {
            final intersection = meaningfulKeywordNums.intersection(
              meaningfulTargetNums,
            );
            if (intersection.isEmpty) {
              LogService().d(
                'Conflict detected: "$normalizedKeyword" ($meaningfulKeywordNums) vs "${a.animeTitle}" ($meaningfulTargetNums)',
                tag: 'DanmuService',
              );
              return false;
            }
          }

          LogService().d(
            'Normalization: "${a.animeTitle}" -> "$normA" vs target "$normalizedKeyword"',
            tag: 'DanmuService',
          );
          return true;
        }).toList();

        // 这样可以避免 "唐朝诡事录" 匹配到 "唐朝诡事录之西行"
        final exactMatches = matchedAnimes.where((a) {
          final normA = normalizeTitle(a.animeTitle, removeSpaces: true);
          if (normA == normalizedKeyword) return true;
          // [优化] 允许 "法证先锋" 匹配到 "法证先锋1" (第一季常带 1)
          if (normA == '${normalizedKeyword}1') return true;
          return false;
        }).toList();

        if (exactMatches.isNotEmpty) {
          matchedAnimes.retainWhere((a) {
            final normA = normalizeTitle(a.animeTitle, removeSpaces: true);
            if (normA == normalizedKeyword) return true;
            if (normA == '${normalizedKeyword}1') return true;

            // 只要它以关键词开头，且紧接着分隔符
            if (normA.startsWith(normalizedKeyword)) {
              final suffix = normA.substring(normalizedKeyword.length);
              if (suffix.startsWith('～') || suffix.startsWith('~')) {
                return true;
              }
            }
            return false;
          });
          LogService().i(
            '🎯 [DanmuService] 命中精确匹配 (含第一季/副标题): ${matchedAnimes.length} 个结果 (关键词: $normalizedKeyword)',
            tag: 'DanmuService',
          );
        }

        LogService().i(
          'Matched ${matchedAnimes.length} aggregate sources for "$normalizedKeyword"',
          tag: 'DanmuService',
        );

        if (matchedAnimes.isNotEmpty) {
          LogService().i(
            '🔍 [DanmuService] Found ${matchedAnimes.length} initial matches. Processing top 8 candidates...',
            tag: 'DanmuService',
          );

          // 仅检查相关性最高的前 8 个结果
          if (matchedAnimes.length > 8) {
            matchedAnimes.length = 8;
          }
        }

        final stopwatch = Stopwatch()..start();
        final List<int> targetEpisodeIds = [];
        String? finalAnimeTitle;

        await Future.wait(
          matchedAnimes.map((anime) async {
            final episodes = await getEpisodes(anime.animeId);
            if (episodes.isNotEmpty && episodeNumber != null) {
              final matchEp = episodes.firstWhere((e) {
                final epNum = double.tryParse(e.episodeNumber) ?? -1;
                final targetNum = episodeNumber.toDouble();
                return (epNum - targetNum).abs() < 0.1;
              }, orElse: () => episodes.first);
              targetEpisodeIds.add(matchEp.episodeId);
              finalAnimeTitle ??= anime.animeTitle;
            }
          }),
        );

        LogService().d(
          '⏱️ [DanmuService] Episode matching took ${stopwatch.elapsedMilliseconds}ms. Found ${targetEpisodeIds.length} episodes.',
          tag: 'DanmuService',
        );

        if (targetEpisodeIds.isNotEmpty) {
          stopwatch.reset();
          final allCommentsResults = await Future.wait(
            targetEpisodeIds.map(getComments),
          );
          LogService().d(
            '⏱️ [DanmuService] Comments fetching took ${stopwatch.elapsedMilliseconds}ms',
            tag: 'DanmuService',
          );

          final aggregatedList = _mergeAndAggregate(allCommentsResults);

          final sources = matchedAnimes
              .expand<String>((a) {
                final titleSources = extractSources(a.animeTitle);
                if (titleSources.length > 1 ||
                    (titleSources.isNotEmpty &&
                        titleSources.first != 'other')) {
                  return titleSources;
                }

                // 只有当标题提取失败时，才使用 source 字段
                if (a.source.isNotEmpty && a.source != 'other') {
                  return [a.source];
                }

                return ['other'];
              })
              .where((s) => s != 'other')
              .toSet()
              .toList();

          final sourceNames = sources.isEmpty
              ? '${targetEpisodeIds.length}个来源'
              : sources.join(', ');

          onMatch?.call(
            MatchResult(
              isMatched: true,
              animeId: matchedAnimes.first.animeId,
              animeTitle: finalAnimeTitle ?? matchedAnimes.first.animeTitle,
              episodeId: targetEpisodeIds.first,
              episodeTitle: '聚合源 ($sourceNames)',
              sources: sources,
              episodeNumber: episodeNumber?.toString() ?? '',
              count: aggregatedList.length,
            ),
          );

          return aggregatedList;
        }
      }
    } catch (e) {
      LogService().e('Danmu fetch error: $e', tag: 'DanmuService');
    }
    return [];
  }

  /// [danmu_api] 归一化标题
  String normalizeTitle(String title, {bool removeSpaces = false}) {
    String t = title.toLowerCase();

    const romanMap = {
      'ⅰ': '1',
      'ⅱ': '2',
      'ⅲ': '3',
      'ⅳ': '4',
      'ⅴ': '5',
      'ⅵ': '6',
      'ⅶ': '7',
      'ⅷ': '8',
      'ⅸ': '9',
      'ⅹ': '10',
      'Ⅰ': '1',
      'Ⅱ': '2',
      'Ⅲ': '3',
      'Ⅳ': '4',
      'Ⅴ': '5',
    };
    romanMap.forEach((key, value) {
      t = t.replaceAll(key.toLowerCase(), value);
    });

    // 处理带空格的罗马数字（如 "Title III"）
    t = t
        .replaceAll(' iii', '3')
        .replaceAll(' ii', '2')
        .replaceAll(' iv', '4')
        .replaceAll(' i', '1');

    // [修复] 处理中文后直接跟罗马数字的情况（如 "法证先锋I" -> "法证先锋1"）
    t = t.replaceAllMapped(
      RegExp(r'([\u4e00-\u9fa5])(vi(?!i)|iv|v(?!i)|iii|ii|i)(?![a-z])'),
      (m) {
        final chinese = m.group(1)!;
        final roman = m.group(2)!;
        const romanToNum = {
          'i': '1',
          'ii': '2',
          'iii': '3',
          'iv': '4',
          'v': '5',
          'vi': '6',
        };
        return '$chinese${romanToNum[roman] ?? roman}';
      },
    );

    // 标准季度处理
    t = t
        .replaceAll('第一季', '1')
        .replaceAll('第二季', '2')
        .replaceAll('第三季', '3')
        .replaceAll('第四季', '4')
        .replaceAll('第五季', '5')
        .replaceAll('第一部', '1')
        .replaceAll('第二部', '2')
        .replaceAll('第三部', '3')
        .replaceAll('第1季', '1')
        .replaceAll('第2季', '2')
        .replaceAll('第3季', '3');

    // [新增] 同步后端合并源优化正则
    t = t.replaceAll(
      RegExp(r'(the\s+)?final\s+season', caseSensitive: false),
      'final',
    );
    t = t.replaceAllMapped(
      RegExp(r'part\s*(\d+)', caseSensitive: false),
      (m) => 'p${m.group(1)}',
    );
    t = t.replaceAllMapped(RegExp(r'第(\d+)部分'), (m) => 'p${m.group(1)}');

    t = t.replaceAll(RegExp(r'\(20\d{2}\)'), '');
    t = t.replaceAll(RegExp(r'（20\d{2}）'), '');
    t = t.replaceAll(RegExp(r'\(n/a\)'), '');
    t = t.replaceAll('()', '');

    // [新增] 地区限制标签移除
    t = t.replaceAll(RegExp(r'(\(|（|\[)仅限.*?地区(\)|）|\])'), '');

    // [优化] 通用括号内容移除 (含自定义标签)
    t = t.replaceAll(RegExp(r'(\(|（|\[|【).*?(\)|）|\]|】)'), '');

    // [新增] 移除末尾的 from 来源标记 (如果没被括号包裹)
    t = t.replaceAll(RegExp(r'\s*from\s+[a-zA-Z0-9\u4e00-\u9fa5&]+$'), '');

    // 常用版本信息移除 (针对未被括号包裹的情况)
    t = t
        .replaceAll('完结', '')
        .replaceAll('国语版', '')
        .replaceAll('日语版', '')
        .replaceAll('粤语版', '')
        .replaceAll('中配版', '');

    t = t
        .replaceAll('×', 'x')
        .replaceAll('与', '和')
        .replaceAll('・', ' ')
        .replaceAll('·', ' ')
        .replaceAll(':', ' ')
        .replaceAll('：', ' ');

    if (removeSpaces) {
      t = t.replaceAll(RegExp(r'[\s\-_、，。,.]+'), '');
    } else {
      t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    return t;
  }

  /// [danmu_api] 从标题中提取来源
  /// 支持从 "from source1&source2" 提取多源
  static List<String> extractSources(String title) {
    final match = RegExp(
      r'from\s+([a-zA-Z0-9\u4e00-\u9fa5&]+)',
    ).firstMatch(title);
    final raw = match?.group(1);
    if (raw != null) {
      return raw.split('&').where((s) => s.isNotEmpty).toList();
    }
    return ['other'];
  }

  Future<bool> sendDanmu(String videoId, DanmuItem item) async {
    if (_baseUrl == null) return false;
    _ensureBaseUrl();

    try {
      final body = {
        'id': videoId,
        'author': item.author,
        'time': item.time,
        'text': item.content,
        'color': item.color.toARGB32() & 0xFFFFFF,
        'type': item.type,
      };

      final response = await _client.dio.post<dynamic>('/v3/', data: body);

      return response.statusCode == 200;
    } catch (e) {
      LogService().e('Danmu send error: $e', tag: 'DanmuService');
      return false;
    }
  }

  // --- Dandanplay v2 API Support ---

  Future<List<DandanAnime>> searchAnime(String keyword) async {
    if (isBlocked) return [];
    if (_baseUrl == null) return [];
    _ensureBaseUrl();

    try {
      final response = await _client.dio.get<dynamic>(
        '/api/v2/search/anime',
        queryParameters: {'keyword': keyword},
      );
      if (response.statusCode == 200) {
        final data = _parseResponse(response.data);
        if (data != null && data['animes'] != null) {
          return (data['animes'] as List)
              .map((e) => DandanAnime.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.connectionTimeout) {
        LogService().w('⚠️ [DanmuService] 弹幕搜索连接超时 (网络不稳定)', tag: 'DanmuService');
      } else {
        LogService().e('⛔ [DanmuService] Dandan search error: $e', tag: 'DanmuService');
      }
    }
    return [];
  }

  Future<List<DandanEpisode>> getEpisodes(int animeId) async {
    if (isBlocked) return [];
    if (_baseUrl == null) return [];
    _ensureBaseUrl();

    try {
      final response = await _client.dio.get<dynamic>(
        '/api/v2/bangumi/$animeId',
      );

      if (response.statusCode == 200) {
        final data = _parseResponse(response.data);
        if (data != null &&
            data['bangumi'] != null &&
            data['bangumi']['episodes'] != null) {
          return (data['bangumi']['episodes'] as List)
              .map((e) => DandanEpisode.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      LogService().e('Dandan episodes error: $e', tag: 'DanmuService');
    }
    return [];
  }

  Future<List<DanmuItem>> getComments(int episodeId) async {
    if (isBlocked) return [];
    if (_baseUrl == null) return [];
    _ensureBaseUrl();

    try {
      final response = await _client.dio.get<dynamic>(
        '/api/v2/comment/$episodeId',
        queryParameters: {'withRelated': 'true'},
      );
      if (response.statusCode == 200) {
        final data = _parseResponse(response.data);
        if (data != null) {
          // Use compute to offload parsing to background isolate
          return await fd.compute(parseDanmuComments, data);
        }
      }
    } catch (e) {
      LogService().e('Dandan comments fetch error: $e', tag: 'DanmuService');
    }
    return [];
  }

  Future<MatchResult?> autoMatch(String fileName) async {
    if (isBlocked) return null;
    if (_baseUrl == null) return null;
    _ensureBaseUrl();

    try {
      final response = await _client.dio.post<dynamic>(
        '/api/v2/match',
        data: {'fileName': fileName},
      );

      if (response.statusCode == 200) {
        final data = _parseResponse(response.data);
        if (data != null) {
          return MatchResult.fromJson(data);
        }
      }
    } catch (e) {
      LogService().e('Auto match error: $e', tag: 'DanmuService');
    }
    return null;
  }

  Future<List<DanmuItem>> getCommentsByUrl(String videoUrl) async {
    if (isBlocked) return [];
    if (_baseUrl == null) return [];
    _ensureBaseUrl();

    try {
      final response = await _client.dio.get<dynamic>(
        '/api/v2/comment',
        queryParameters: {'url': videoUrl, 'format': 'json'},
      );
      if (response.statusCode == 200) {
        final data = _parseResponse(response.data);
        if (data != null) {
          return await fd.compute(parseDanmuComments, data);
        }
      }
    } catch (e) {
      LogService().e('Get comments by URL error: $e', tag: 'DanmuService');
    }
    return [];
  }

  /// 提取字符串中的所有整数数字
  Set<int> _extractNumbers(String text) {
    final RegExp regExp = RegExp(r'\d+');
    return regExp
        .allMatches(text)
        .map((m) => int.tryParse(m.group(0)!) ?? -1)
        .toSet();
  }

  /// 辅助解析响应内容
  Map<String, dynamic>? _parseResponse(dynamic data) {
    if (data == null) return null;
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (e) {
        LogService().e('JSON 解析失败: $e', tag: 'DanmuService');
      }
    }
    return null;
  }
}

// Top-level function for compute
List<DanmuItem> parseDanmuComments(dynamic data) {
  if (data is! Map<String, dynamic>) return [];

  final dandanResponse = DandanCommentResponse.fromJson(data);
  LogService().i(
    '📦 [DanmuService] 解析到 ${dandanResponse.count} 条原始弹幕(API报告)',
    tag: 'DanmuService',
  );
  final List<DanmuItem> items = dandanResponse.comments.map((e) {
    final pParts = e.p.split(',');
    final time = double.tryParse(pParts.isNotEmpty ? pParts[0] : '0') ?? 0.0;
    final mode = int.tryParse(pParts.length > 1 ? pParts[1] : '1') ?? 1;
    final colorInt =
        int.tryParse(pParts.length > 2 ? pParts[2] : '16777215') ?? 16777215;
    final color = Color(colorInt | 0xFF000000);

    final cleanContent = e.m.replaceAll(RegExp(r'\s+x\s*\d+$'), '').trim();

    return DanmuItem(
      time: time,
      type: mode,
      color: color,
      author: '',
      content: cleanContent,
    );
  }).toList();

  return aggregateDanmus(items);
}

/// 弹幕合并去重算法 (xN)
List<DanmuItem> aggregateDanmus(List<DanmuItem> list) {
  if (list.isEmpty) return [];

  list.sort(
    (a, b) => (a.time * 1000).toInt().compareTo((b.time * 1000).toInt()),
  );

  final List<DanmuItem> result = [];

  for (final item in list) {
    bool merged = false;
    int checkCount = 0;
    for (int i = result.length - 1; i >= 0 && checkCount < 30; i--) {
      final prev = result[i];
      checkCount++;

      if (prev.content == item.content && (item.time - prev.time).abs() < 0.8) {
        prev.count++;
        merged = true;
        break;
      }
    }

    if (!merged) {
      result.add(item);
    }
  }

  return result;
}

/// [Optimized] Standard N-way merge with on-the-fly aggregation
List<DanmuItem> _mergeAndAggregate(List<List<DanmuItem>> sourceLists) {
  if (sourceLists.isEmpty) return [];

  // Filter out empty lists and create iterators
  final iterators = sourceLists
      .where((l) => l.isNotEmpty)
      .map((l) => l.iterator)
      .where((it) => it.moveNext()) // Pre-load first element
      .toList();

  if (iterators.isEmpty) return [];

  // Priority queue to efficiently find the item with the smallest timestamp
  final queue = PriorityQueue<Iterator<DanmuItem>>(
    (a, b) => a.current.time.compareTo(b.current.time),
  );

  queue.addAll(iterators);

  final List<DanmuItem> result = [];

  while (queue.isNotEmpty) {
    final bestIt = queue.removeFirst();
    final item = bestIt.current;

    // Aggregation logic (deduplication against tail of result)
    bool merged = false;
    int checkCount = 0;
    // Check only the last few items for overlap
    for (int i = result.length - 1; i >= 0 && checkCount < 30; i--) {
      final prev = result[i];
      checkCount++;

      if (prev.content == item.content && (item.time - prev.time).abs() < 0.8) {
        prev.count++;
        merged = true;
        break;
      }
    }

    if (!merged) {
      result.add(item);
    }

    // Advance iterator and re-add to queue if more items exist
    if (bestIt.moveNext()) {
      queue.add(bestIt);
    }
  }

  return result;
}
