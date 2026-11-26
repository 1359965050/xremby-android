import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/media_helper.dart';

/// 智能预加载调度器 (Image Preload Scheduler)
///
/// 用于接管列表滑动时的预加载任务：
/// - 在低速滑动时将需要曝光的图片加入队列进行静默下载
/// - 在高速 Fling 时挂起队列，防止瞬间发出巨量请求堵塞宽带
/// - 控制并发数量，防止解码线程被挤占
class ImagePreloadScheduler {
  ImagePreloadScheduler._();
  static final ImagePreloadScheduler instance = ImagePreloadScheduler._();

  bool _isPaused = false;
  final List<String> _urlQueue = [];
  int _activeCount = 0;
  static const int _maxConcurrent = 3;

  /// 添加预加载请求
  void addImage(String url) {
    if (url.isEmpty || _urlQueue.contains(url)) return;
    _urlQueue.add(url);
    _processQueue();
  }

  /// 挂起预加载 (如高速滑动时调用)
  void pause() {
    _isPaused = true;
  }

  /// 恢复预加载 (如停止滑动时调用)
  void resume() {
    _isPaused = false;
    _processQueue();
  }

  /// 清空尚未执行的预加载队列
  void clear() {
    _urlQueue.clear();
  }

  Future<void> _processQueue() async {
    if (_isPaused || _urlQueue.isEmpty || _activeCount >= _maxConcurrent) {
      return;
    }

    _activeCount++;
    final url = _urlQueue.removeAt(0);

    try {
      final provider = CachedNetworkImageProvider(
        url,
        cacheManager: locator.cacheManager.cacheManager,
      );
      // 利用 CachedNetworkImageProvider 的 resolve 机制触发底层下载与缓存
      // 这里的流监听不依赖 BuildContext，属于纯网络与磁盘 I/O 动作
      final stream = provider.resolve(ImageConfiguration.empty);
      stream.addListener(ImageStreamListener((_, _) {
        // 完成后直接调度下一张
        _activeCount--;
        _processQueue();
      }, onError: (error, stackTrace) {
        debugPrint('⚠️ Preload error: $error');
        _activeCount--;
        _processQueue();
      }));
    } catch (e) {
      _activeCount--;
      _processQueue();
    }
  }

  /// 预加载一组 EmbyItem (向后兼容 API)
  static void preloadItems(List<EmbyItem> items, {bool isWide = false}) {
    final mediaHelper = locator<MediaHelper>();

    for (final item in items) {
      String? imageUrl;
      final int targetWidth;

      if (isWide) {
        targetWidth = 400;
        String targetId = item.id;
        String? targetTag = item.backdropImageTag;

        if (targetTag == null &&
            item.parentBackdropImageTags != null &&
            item.parentBackdropImageTags!.isNotEmpty) {
          targetTag = item.parentBackdropImageTags!.first as String?;
          if (item.seriesId != null) {
            targetId = item.seriesId!;
          } else if (item.parentId != null) {
            targetId = item.parentId!;
          }
        }

        if (targetTag != null) {
          imageUrl = mediaHelper.getBackdropUrl(targetId, tag: targetTag);
        }
      } else {
        targetWidth = 200;
        if (item.primaryImageTag != null) {
          imageUrl = mediaHelper.getImageUrl(
            item.id,
            tag: item.primaryImageTag,
            width: targetWidth, // 需与 UI 真实加载的缩放匹配以吻合缓存 key
          );
        }
      }

      if (imageUrl != null && imageUrl.isNotEmpty) {
        instance.addImage(imageUrl);
      }
    }
  }
}
