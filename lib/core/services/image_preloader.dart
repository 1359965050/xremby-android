import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart'; // [新增]
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 图片预加载器
///
/// 智能预加载图片，提升用户体验
class ImagePreloader {
  static const int _maxConcurrent = 3;

  /// 预加载图片列表
  ///
  /// [urls] 图片 URL 列表
  /// [context] BuildContext
  /// [maxConcurrent] 最大并发数
  static Future<void> preloadImages(
    List<String> urls,
    BuildContext context, {
    int maxConcurrent = _maxConcurrent,
  }) async {
    if (urls.isEmpty) return;

    final futures = <Future<void>>[];

    // 限制并发数
    for (var i = 0; i < urls.length && i < maxConcurrent; i++) {
      if (context.mounted) {
        futures.add(
          precacheImage(CachedNetworkImageProvider(urls[i]), context),
        );
      }
    }

    try {
      await Future.wait(futures);
    } catch (e) {
      // 批量加载失败不一定需要报警，使用Debug log
      if (kDebugMode) {
        locator<LogService>().d('图片预加载失败: $e', tag: 'ImagePreloader');
      }
    }
  }

  /// 根据滚动预加载
  ///
  /// 监听滚动位置，智能预加载即将出现的图片
  static void preloadOnScroll({
    required ScrollController controller,
    required List<String> urls,
    required BuildContext context,
    double threshold = 0.7,
  }) {
    int lastPreloadedIndex = 0;

    controller.addListener(() {
      if (!controller.hasClients) return;

      final position = controller.position;
      final scrollRatio = position.pixels / position.maxScrollExtent;

      // 接近底部时预加载
      if (scrollRatio > threshold) {
        final startIndex = lastPreloadedIndex;
        final endIndex = (startIndex + _maxConcurrent).clamp(0, urls.length);

        if (startIndex < urls.length) {
          final urlsToPreload = urls.sublist(startIndex, endIndex);
          preloadImages(urlsToPreload, context);
          lastPreloadedIndex = endIndex;
        }
      }
    });
  }

  /// 预加载单个图片
  static Future<void> preloadImage(String url, BuildContext context) async {
    try {
      await precacheImage(CachedNetworkImageProvider(url), context);
    } catch (e) {
      // 失败降级为 debug 级别日志，避免刷屏
      locator<LogService>().d('预加载图片失败: $url, 错误: $e', tag: 'ImagePreloader');
    }
  }

  /// 批量预加载（分批）
  ///
  /// 将大量图片分批预加载，避免内存压力
  static Future<void> batchPreload(
    List<String> urls,
    BuildContext context, {
    int batchSize = 5,
    Duration delayBetweenBatches = const Duration(milliseconds: 500),
  }) async {
    for (var i = 0; i < urls.length; i += batchSize) {
      if (!context.mounted) return;
      final end = (i + batchSize).clamp(0, urls.length);
      final batch = urls.sublist(i, end);

      await preloadImages(batch, context);

      // 批次间延迟
      if (end < urls.length) {
        await Future<void>.delayed(delayBetweenBatches);
      }
    }
  }
}

/// 图片预加载 Mixin
///
/// 为 Widget 提供图片预加载能力
mixin ImagePreloadMixin<T extends StatefulWidget> on State<T> {
  final List<String> _preloadedUrls = [];

  /// 预加载图片
  Future<void> preloadImage(String url) async {
    if (_preloadedUrls.contains(url)) return;

    await ImagePreloader.preloadImage(url, context);
    _preloadedUrls.add(url);
  }

  /// 预加载多个图片
  Future<void> preloadImages(List<String> urls) async {
    final newUrls = urls.where((url) => !_preloadedUrls.contains(url)).toList();
    if (newUrls.isEmpty) return;

    await ImagePreloader.preloadImages(newUrls, context);
    _preloadedUrls.addAll(newUrls);
  }

  /// 清除预加载记录
  void clearPreloadedUrls() {
    _preloadedUrls.clear();
  }
}
