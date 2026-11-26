/// 应用常量
class AppConstants {
  AppConstants._(); // 私有构造函数，防止实例化

  // TMDB 相关
  static const String tmdbImageBaseUrl = 'https://image.tmdb.org/t/p';
  static const String tmdbPosterW185 = '$tmdbImageBaseUrl/w185';
  static const String tmdbPosterW342 = '$tmdbImageBaseUrl/w342';
  static const String tmdbPosterW780 = '$tmdbImageBaseUrl/w780';
  static const String tmdbBackdropW1280 = '$tmdbImageBaseUrl/w1280';

  // 分页
  static const int defaultPageSize = 20;

  // 超时设置
  static const Duration defaultTimeout = Duration(seconds: 30);
  static const Duration searchDebounce = Duration(milliseconds: 500);
}
