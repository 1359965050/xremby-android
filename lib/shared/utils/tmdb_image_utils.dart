import 'package:flutter/widgets.dart';

/// TMDB 图片工具类
///
/// 统一管理 TMDB 图片 URL 生成，根据设备 DPI 动态选择最优尺寸
class TmdbImageUtils {
  TmdbImageUtils._();

  static String get _baseUrl => 'https://image.tmdb.org/t/p';

  /// 海报尺寸配置
  static const Map<TmdbPosterSize, String> _posterSizes = {
    TmdbPosterSize.small: 'w92',
    TmdbPosterSize.medium: 'w185',
    TmdbPosterSize.large: 'w342',
    TmdbPosterSize.extraLarge: 'w500',
    TmdbPosterSize.full: 'w780',
    TmdbPosterSize.original: 'original',
  };

  /// 背景图尺寸配置
  static const Map<TmdbBackdropSize, String> _backdropSizes = {
    TmdbBackdropSize.small: 'w300',
    TmdbBackdropSize.medium: 'w780',
    TmdbBackdropSize.large: 'w1280',
    TmdbBackdropSize.original: 'original',
  };

  /// 根据上下文自动选择海报尺寸
  ///
  /// 根据设备 DPI 自动选择最优尺寸：
  /// - DPI <= 1: w185 (节省流量)
  /// - DPI <= 2: w342 (标准)
  /// - DPI > 2: w500 (高清屏)
  static String getPosterUrl(String? posterPath, BuildContext context) {
    if (posterPath == null || posterPath.isEmpty) return '';

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final size = _selectPosterSizeByDpr(dpr);
    final path = posterPath.startsWith('/') ? posterPath : '/$posterPath';
    return '$_baseUrl/${_posterSizes[size]}$path';
  }

  /// 获取指定尺寸的海报 URL
  static String getPosterUrlWithSize(String? posterPath, TmdbPosterSize size) {
    if (posterPath == null || posterPath.isEmpty) return '';
    final path = posterPath.startsWith('/') ? posterPath : '/$posterPath';
    return '$_baseUrl/${_posterSizes[size]}$path';
  }

  /// 获取缩略图 URL (用于搜索结果等)
  static String getThumbnailUrl(String? posterPath) {
    if (posterPath == null || posterPath.isEmpty) return '';
    
    // [防御性检查] 宽松校准：如果长度是 32 位且没有路径斜杠和扩展名，则大概率是 Emby 内部标签而非协议路径
    if (!posterPath.contains('/') && !posterPath.contains('.') && posterPath.length == 32) {
      return '';
    }
    
    final path = posterPath.startsWith('/') ? posterPath : '/$posterPath';
    return '$_baseUrl/${_posterSizes[TmdbPosterSize.small]}$path';
  }

  /// 获取大图 URL (用于详情页等)
  static String getLargePosterUrl(String? posterPath) {
    if (posterPath == null || posterPath.isEmpty) return '';
    final path = posterPath.startsWith('/') ? posterPath : '/$posterPath';
    return '$_baseUrl/${_posterSizes[TmdbPosterSize.full]}$path';
  }

  /// 获取背景图 URL
  static String getBackdropUrl(String? backdropPath, BuildContext context) {
    if (backdropPath == null || backdropPath.isEmpty) return '';

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final size = _selectBackdropSizeByDpr(dpr);
    final path = backdropPath.startsWith('/') ? backdropPath : '/$backdropPath';
    return '$_baseUrl/${_backdropSizes[size]}$path';
  }

  /// 根据 DPI 选择海报尺寸
  static TmdbPosterSize _selectPosterSizeByDpr(double dpr) {
    if (dpr <= 1) return TmdbPosterSize.medium;
    if (dpr <= 2) return TmdbPosterSize.large;
    return TmdbPosterSize.extraLarge;
  }

  /// 根据 DPI 选择背景图尺寸
  static TmdbBackdropSize _selectBackdropSizeByDpr(double dpr) {
    if (dpr <= 1) return TmdbBackdropSize.small;
    if (dpr <= 2) return TmdbBackdropSize.medium;
    return TmdbBackdropSize.large;
  }
}

/// TMDB 海报尺寸枚举
enum TmdbPosterSize {
  small, // w92
  medium, // w185
  large, // w342
  extraLarge, // w500
  full, // w780
  original, // original
}

/// TMDB 背景图尺寸枚举
enum TmdbBackdropSize {
  small, // w300
  medium, // w780
  large, // w1280
  original, // original
}
