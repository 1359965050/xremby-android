import 'dart:math';
import 'package:logging/logging.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/data/sources/remote/tmdb_api_client.dart';

/// 匹配结果模型
class MatchResult {
  MatchResult({
    required this.embyItem,
    required this.score,
    required this.matchDetails,
    this.reasons = const [],
  });

  final EmbyItem embyItem;
  final double score; // 0.0 - 1.0
  final Map<String, double> matchDetails; // 各项评分细节
  final List<String> reasons; // 匹配原因重点 (如: "年份完全匹配")

  /// 获取百分比得分
  int get scorePercent => (score * 100).round();

  /// 获取匹配等级
  MatchLevel get level {
    if (score >= 0.85) return MatchLevel.high;
    if (score >= 0.6) return MatchLevel.medium;
    return MatchLevel.low;
  }
}

/// 匹配等级
enum MatchLevel { high, medium, low }

/// 参考信息模型（用于匹配）
class ReferenceInfo {
  ReferenceInfo({
    required this.id,
    required this.name,
    this.nameCn,
    this.year,
    this.episodeCount,
    this.posterUrl,
    this.type,
  });

  final String id;
  final String name;
  final String? nameCn;
  final int? year;
  final int? episodeCount;
  final String? posterUrl;
  final String? type;

  /// 获取显示名称（优先中文）
  String get displayName => (nameCn?.isNotEmpty == true) ? nameCn! : name;

  /// 获取所有名称变体
  List<String> get allNames {
    final names = <String>{name};
    if (nameCn?.isNotEmpty == true) {
      names.add(nameCn!);
    }
    return names.toList();
  }
}

/// 媒体匹配服务
/// 提供智能匹配和评分功能
class MediaMatcherService {
  MediaMatcherService({
    required EmbyRepository embyRepository,
    required TmdbApiClient tmdbApiClient,
  })  : _embyRepository = embyRepository,
        _tmdbApiClient = tmdbApiClient;

  final EmbyRepository _embyRepository;
  final TmdbApiClient _tmdbApiClient;
  final Logger _logger = Logger('MediaMatcherService');

  // 简单的相似度缓存
  final Map<String, double> _similarityCache = {};

  /// 搜索并评分匹配结果
  /// [reference] 参考信息
  /// [query] 搜索关键词（可选，默认使用参考信息的显示名称）
  /// [typeFilter] 类型过滤器（Series/Movie/null）
  Future<List<MatchResult>> searchAndScore({
    required ReferenceInfo reference,
    String? query,
    String? typeFilter,
  }) async {
    // 候选列表去重 Map (embyId -> item)
    final Map<String, EmbyItem> candidates = {};

    try {
      // 1. 确定搜索词列表
      final queries = <String>{};
      if (query != null && query.trim().isNotEmpty) {
        queries.add(query.trim());
      } else {
        queries.addAll(reference.allNames);
        // 如果有中文名，也尝试搜索归一化后的中文名 (去除 (2022) 等后缀)
        if (reference.nameCn != null) {
          final normalizedCn = normalizeTitle(reference.nameCn!);
          if (normalizedCn.isNotEmpty) queries.add(normalizedCn);
        }
      }

      _logger.info('开始并行搜索匹配, 关键词: $queries');

      // 2. 并行执行搜索
      final searchTasks = queries.map(_embyRepository.searchItems);
      final resultsLists = await Future.wait(searchTasks);

      // 3. 合并并去重候选资源
      for (final list in resultsLists) {
        for (final item in list) {
          if (typeFilter != null && item.type != typeFilter) continue;
          candidates[item.id] = item;
        }
      }

      if (candidates.isEmpty) {
        _logger.info('所有查询通过后均未找到匹配结果');
        return [];
      }

      // 4. 计算每个候选者的得分
      final results = candidates.values
          .map((item) => _calculateMatchScore(reference, item))
          .toList();

      // 按得分降序排序
      results.sort((a, b) => b.score.compareTo(a.score));

      _logger.info('计算完成，共找到 ${results.length} 个评分候选');
      return results;
    } catch (e) {
      _logger.severe('搜索或匹配评分失败: $e');
      rethrow;
    }
  }

  /// 归一化标题：移除年份、季号信息及特殊噪声
  String normalizeTitle(String title) {
    if (title.isEmpty) return '';
    
    return title.toLowerCase()
        .replaceAll(RegExp(r'\((19|20)\d{2}\)'), '') // 移除 (2022)
        .replaceAll(RegExp(r'\[(19|20)\d{2}\]'), '') // 移除 [2022]
        .replaceAll(RegExp(r'\b(season|s)\s?\d+\b', caseSensitive: false), '') // 移除 Season 1, S2
        .replaceAll(RegExp(r'第.?季'), '') // 移除 第x季
        .replaceAll(RegExp(r'\.|\-|\_|\[|\]|\(|\)'), ' ') // 特殊符号转空格
        .replaceAll(RegExp(r'\s+'), ' ') // 压缩空格
        .trim();
  }

  /// 计算匹配得分
  MatchResult _calculateMatchScore(ReferenceInfo reference, EmbyItem item) {
    final details = <String, double>{};
    final reasons = <String>[];
    double totalScore = 0.0;
    double totalWeight = 0.0;

    // 1. 名称匹配 (权重 0.6) - 核心
    const nameWeight = 0.6;
    double maxNameSimilarity = 0.0;
    
    final normalizedRefNames = reference.allNames.map(normalizeTitle).toList();
    final normalizedItemName = normalizeTitle(item.name);

    for (int i = 0; i < reference.allNames.length; i++) {
      // A. 原始相似度
      final rawSimilarity = _calculateStringSimilarity(reference.allNames[i], item.name);
      // B. 归一化相似度 (更准确)
      final normSimilarity = _calculateStringSimilarity(normalizedRefNames[i], normalizedItemName);
      
      final bestForThisName = max(rawSimilarity, normSimilarity);
      if (bestForThisName > maxNameSimilarity) {
        maxNameSimilarity = bestForThisName;
      }
    }

    // [逻辑强化]：如果归一化后完全一致，直接标记为高质量匹配
    if (maxNameSimilarity > 0.98) {
      reasons.add('名称精确匹配');
      maxNameSimilarity = 1.0;
    } else if (maxNameSimilarity > 0.8) {
      reasons.add('名称高度相似');
    }

    details['名称关联度'] = maxNameSimilarity;
    totalScore += maxNameSimilarity * nameWeight;
    totalWeight += nameWeight;

    // 2. 年份匹配 (权重 0.2)
    if (reference.year != null && item.productionYear != null) {
      const yearWeight = 0.2;
      double yearScore = 0.0;

      final yearDiff = (reference.year! - item.productionYear!).abs();
      if (yearDiff == 0) {
        yearScore = 1.0;
        reasons.add('年份完全匹配');
      } else if (yearDiff == 1) {
        yearScore = 0.6;
        reasons.add('年份相近 (±1年)');
      }
      
      details['年份契合度'] = yearScore;
      totalScore += yearScore * yearWeight;
      totalWeight += yearWeight;
    }

    // 3. 类型匹配 (权重 0.1)
    const typeWeight = 0.1;
    double typeScore = 0.0;
    if (reference.type?.toLowerCase() == item.type.toLowerCase()) {
      typeScore = 1.0;
    } else if (item.type == 'Series' || item.type == 'Movie') {
      typeScore = 0.5; // 基础类型匹配
    }
    details['媒资类型匹配'] = typeScore;
    totalScore += typeScore * typeWeight;
    totalWeight += typeWeight;

    // 4. 集数指纹匹配 (权重 0.1 - 针对剧集的强力佐证)
    if (item.type == 'Series' && reference.episodeCount != null && reference.episodeCount! > 0) {
      const epWeight = 0.1;
      double epScore = 0.0;
      
      // 注意：Emby 的 RecursiveItemCount 表示该剧集下的所有项
      // 我们给予一定的浮动范围 (±2), 因为可能有预告或SP
      final count = item.recursiveItemCount ?? 0;
      if (count > 0) {
        final diff = (reference.episodeCount! - count).abs();
        if (diff == 0) {
          epScore = 1.0;
          reasons.add('剧集总量完全一致');
        } else if (diff <= 2) {
          epScore = 0.8;
          reasons.add('剧集总量高度接近');
        } else if (diff <= 5) {
          epScore = 0.3;
        }
      }

      details['集数特征指纹'] = epScore;
      totalScore += epScore * epWeight;
      totalWeight += epWeight;
    }

    // 5. 额外奖励/惩罚
    // 如果名称匹配度极低 (< 0.3)，年份再准也没用
    if (maxNameSimilarity < 0.3) {
      totalScore *= 0.1;
    }

    final finalScore = totalWeight > 0 ? (totalScore / totalWeight).clamp(0.0, 1.0) : 0.0;

    return MatchResult(
      embyItem: item,
      score: finalScore,
      matchDetails: details,
      reasons: reasons,
    );
  }

  /// 计算字符串相似度 (增加快排逻辑和缓存)
  double _calculateStringSimilarity(String s1, String s2) {
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final str1 = s1.toLowerCase().trim();
    final str2 = s2.toLowerCase().trim();

    // 完全匹配
    if (str1 == str2) return 1.0;

    // 检查缓存
    final cacheKey = '${str1}_vs_$str2';
    if (_similarityCache.containsKey(cacheKey)) {
      return _similarityCache[cacheKey]!;
    }

    double result;

    // 1. 长度差异快排 (如果长度相差太多，相似度不可能高)
    final len1 = str1.length;
    final len2 = str2.length;
    final maxLen = max(len1, len2);
    final minLen = min(len1, len2);

    if (maxLen > 10 && minLen < maxLen * 0.3) {
      result = 0.1;
    } else if (str1.contains(str2) || str2.contains(str1)) {
      // 2. 包含关系 (快排)
      result = 0.7 + (0.3 * minLen / maxLen);
    } else {
      // 3. 计算公共子串比例
      final commonLength = _getLongestCommonSubstringLength(str1, str2);

      if (commonLength >= 6) {
        result = 0.5 + (0.3 * commonLength / maxLen);
      } else {
        // 4. 计算 Levenshtein 距离 (最昂贵的操作)
        final distance = _levenshteinDistance(str1, str2);
        result = max(0.0, 1.0 - (distance / maxLen));
      }
    }

    // 记录缓存 (限制缓存大小以防溢出)
    if (_similarityCache.length > 500) {
      _similarityCache.clear();
    }
    _similarityCache[cacheKey] = result;

    return result;
  }

  /// 计算最长公共子串长度
  int _getLongestCommonSubstringLength(String s1, String s2) {
    if (s1.isEmpty || s2.isEmpty) return 0;

    int maxLength = 0;
    final len1 = s1.length;
    final len2 = s2.length;

    for (int i = 0; i < len1; i++) {
      for (int j = 0; j < len2; j++) {
        int length = 0;
        while (i + length < len1 &&
            j + length < len2 &&
            s1[i + length] == s2[j + length]) {
          length++;
        }
        if (length > maxLength) {
          maxLength = length;
        }
      }
    }

    return maxLength;
  }

  /// 计算 Levenshtein 编辑距离
  int _levenshteinDistance(String s1, String s2) {
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> prev = List.generate(s2.length + 1, (i) => i);
    List<int> curr = List.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      curr[0] = i + 1;
      for (int j = 0; j < s2.length; j++) {
        final cost = s1[i] == s2[j] ? 0 : 1;
        curr[j + 1] = [
          prev[j + 1] + 1, // 删除
          curr[j] + 1, // 插入
          prev[j] + cost, // 替换
        ].reduce(min);
      }
      final temp = prev;
      prev = curr;
      curr = temp;
    }

    return prev[s2.length];
  }

  /// [核心新增] 使用 TMDB 进行校准匹配
  /// 流程：1. 搜索 TMDB 获取 ID 和别名 -> 2. 在 Emby 中优先按 ID 查找 -> 3. 兜底搜索评分
  Future<List<MatchResult>> matchWithCalibration({
    required String title,
    String? typeFilter = 'Series',
  }) async {
    _logger.info('🚀 开始 TMDB 校准匹配: $title');

    // 1. 标题归一化 (移除“第二季”等)
    final normalizedTitle = normalizeTitle(title);
    _logger.info('📝 归一化标题: $normalizedTitle');

    // 2. 搜索 TMDB
    final tmdbResults = await _tmdbApiClient.searchTV(query: normalizedTitle);
    
    if (tmdbResults.isNotEmpty) {
      final bestTmdb = tmdbResults.first;
      final tmdbId = bestTmdb['id']?.toString();
      final tmdbName = bestTmdb['name'] as String?;
      
      _logger.info('🎯 TMDB 命中: $tmdbName (ID: $tmdbId)');

      if (tmdbId != null) {
        // 3. 尝试在 Emby 中按 ProviderId 查找
        final idMatches = await _embyRepository.findItemsByProviderId(
          providerIds: {'tmdb': tmdbId},
          itemType: typeFilter ?? 'Series',
        );

        if (idMatches.isNotEmpty) {
          _logger.info('💎 通过 TMDB ID 在本地找到精确匹配: ${idMatches.first.name}');
          return idMatches.map((item) => MatchResult(
            embyItem: item,
            score: 1.0,
            matchDetails: {'TMDB_ID匹配': 1.0},
            reasons: ['通过 TMDB ID 精确匹配'],
          )).toList();
        }
      }
    }

    // 4. 兜底：使用 MediaMatcherService 的标准搜索评分逻辑
    // 构建一个临时的参考信息
    final reference = ReferenceInfo(
      id: 'temp_ref',
      name: title,
      nameCn: normalizedTitle,
      type: typeFilter,
    );

    return searchAndScore(
      reference: reference,
      typeFilter: typeFilter,
    );
  }
}
