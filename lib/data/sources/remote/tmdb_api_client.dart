import 'package:dio/dio.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/utils/logger.dart';

/// TMDB API 客户端
/// 作为辅助数据源，主要提供名称和别名信息以提高 Emby 资源匹配成功率
class TmdbApiClient {
  TmdbApiClient({Dio? dio, String? apiKey})
      : _apiKey = apiKey ?? const String.fromEnvironment('TMDB_API_KEY'),
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: _baseUrl,
                connectTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 30),
                headers: {'Accept': 'application/json'},
                validateStatus: (status) => status != null && status < 600,
              ),
            );

  final Dio _dio;
  final LogService _log =
      locator.isRegistered<LogService>() ? locator<LogService>() : LogService();

  static const String _baseUrl = 'https://api.themoviedb.org/3';
  final String _apiKey;

  /// 检查 API 密钥是否配置（通过 `--dart-define=TMDB_API_KEY=...` 或构造注入提供）
  bool get isConfigured => _apiKey.trim().isNotEmpty;

  /// 搜索 TV 节目（动漫）
  /// [query] 搜索关键词
  /// [language] 语言代码，默认 zh-CN
  /// Returns: 搜索结果列表
  Future<List<Map<String, dynamic>>> searchTV({
    required String query,
    String language = 'zh-CN',
  }) async {
    if (!isConfigured) {
      _log.w('⚠️ [TMDB] API 密钥未配置，跳过搜索');
      return [];
    }

    try {
      _log.v('🔍 [TMDB] 搜索 TV 节目: $query');
      final response = await _dio.get<Map<String, dynamic>>(
        '/search/tv',
        queryParameters: {
          'api_key': _apiKey,
          'query': query,
          'language': language,
          'include_adult': false,
        },
      );

      final results = response.data?['results'] as List<dynamic>? ?? [];
      _log.v('✅ [TMDB] 搜索到 ${results.length} 个结果');
      return results.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      _log.w('⚠️ [TMDB] 搜索失败: ${e.message}');
      return [];
    } catch (e) {
      _log.w('⚠️ [TMDB] 搜索异常: $e');
      return [];
    }
  }

  /// 搜索电影和电视节目（多类型搜索）
  /// [query] 搜索关键词
  /// [language] 语言代码，默认 zh-CN
  /// Returns: 搜索结果列表（包含电影和电视剧）
  Future<List<Map<String, dynamic>>> searchMulti({
    required String query,
    String language = 'zh-CN',
  }) async {
    if (!isConfigured) {
      _log.w('⚠️ [TMDB] API 密钥未配置，跳过搜索');
      return [];
    }

    try {
      _log.v('🔍 [TMDB] 多类型搜索: $query');
      final response = await _dio.get<Map<String, dynamic>>(
        '/search/multi',
        queryParameters: {
          'api_key': _apiKey,
          'query': query,
          'language': language,
          'include_adult': false,
        },
      );

      final results = response.data?['results'] as List<dynamic>? ?? [];
      // 过滤只保留电影和电视剧，排除人物等
      final filtered = results
          .where((item) {
            final mediaType = item['media_type'] as String?;
            return mediaType == 'movie' || mediaType == 'tv';
          })
          .cast<Map<String, dynamic>>()
          .toList();

      _log.v('✅ [TMDB] 搜索到 ${filtered.length} 个影视结果');
      return filtered;
    } on DioException catch (e) {
      _log.w('⚠️ [TMDB] 搜索失败: ${e.message}');
      return [];
    } catch (e) {
      _log.w('⚠️ [TMDB] 搜索异常: $e');
      return [];
    }
  }

  /// 获取 TV 节目详情
  /// [tvId] TMDB TV 节目 ID
  Future<Map<String, dynamic>?> getTVDetails(int tvId) async {
    if (!isConfigured) {
      _log.w('⚠️ [TMDB] API 密钥未配置，跳过获取详情');
      return null;
    }

    try {
      _log.v('ℹ️ [TMDB] 获取详情: TV ID $tvId');
      final response = await _dio.get<Map<String, dynamic>>(
        '/tv/$tvId',
        queryParameters: {
          'api_key': _apiKey,
          'language': 'zh-CN',
        },
      );

      return response.data;
    } on DioException catch (e) {
      _log.w('⚠️ [TMDB] 获取详情失败: ${e.message}');
      return null;
    } catch (e) {
      _log.w('⚠️ [TMDB] 获取详情异常: $e');
      return null;
    }
  }

  /// 获取 TV 节目的备用标题（别名）
  /// [tvId] TMDB TV 节目 ID
  /// Returns: 别名列表，包含多语言名称
  Future<List<String>> getAlternativeTitles(int tvId) async {
    if (!isConfigured) {
      _log.w('⚠️ [TMDB] API 密钥未配置，跳过获取别名');
      return [];
    }

    try {
      _log.v('ℹ️ [TMDB] 获取别名: TV ID $tvId');
      final response = await _dio.get<Map<String, dynamic>>(
        '/tv/$tvId/alternative_titles',
        queryParameters: {'api_key': _apiKey},
      );

      final results = response.data?['results'] as List<dynamic>? ?? [];
      final titles = <String>[];

      for (final item in results) {
        if (item is Map<String, dynamic>) {
          final title = item['title'] as String?;
          if (title != null && title.isNotEmpty) {
            titles.add(title);
          }
        }
      }

      _log.v('✅ [TMDB] 获取到 ${titles.length} 个别名');
      return titles;
    } on DioException catch (e) {
      _log.w('⚠️ [TMDB] 获取别名失败: ${e.message}');
      return [];
    } catch (e) {
      _log.w('⚠️ [TMDB] 获取别名异常: $e');
      return [];
    }
  }

  /// 从搜索结果中提取所有可能的名称
  /// [result] TMDB 搜索结果项
  /// Returns: 名称列表（包含原名、翻译名等）
  List<String> extractNamesFromSearchResult(Map<String, dynamic> result) {
    final names = <String>[];

    // 原始名称
    final originalName = result['original_name'] as String?;
    if (originalName != null && originalName.isNotEmpty) {
      names.add(originalName);
    }

    // 当前语言名称
    final name = result['name'] as String?;
    if (name != null && name.isNotEmpty && name != originalName) {
      names.add(name);
    }

    return names;
  }

  /// 综合搜索：搜索并获取所有可能的名称变体
  /// [query] 搜索关键词
  /// Returns: 所有可能的名称列表
  Future<List<String>> getAllNames(String query) async {
    if (!isConfigured) {
      return [];
    }

    try {
      final allNames = <String>{};

      // 1. 先搜索
      final searchResults = await searchTV(query: query);

      if (searchResults.isEmpty) {
        return [];
      }

      // 2. 从第一个结果（最相关）提取名称
      final topResult = searchResults.first;
      allNames.addAll(extractNamesFromSearchResult(topResult));

      // 3. 获取该结果的别名
      final tvId = topResult['id'] as int?;
      if (tvId != null) {
        final alternativeTitles = await getAlternativeTitles(tvId);
        allNames.addAll(alternativeTitles);
      }

      _log.v('✅ [TMDB] 为 "$query" 找到 ${allNames.length} 个名称变体');
      return allNames.toList();
    } catch (e) {
      _log.w('⚠️ [TMDB] 获取名称失败: $e');
      return [];
    }
  }

  /// 关闭客户端
  void dispose() {
    _dio.close();
  }
}
