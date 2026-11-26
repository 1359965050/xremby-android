import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/cache_manager_service.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';
import 'package:xremby/shared/modules/app_image_placeholder.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 优化的缓存网络图片组件
///
/// 特性：
/// - 渐进式加载
/// - 自适应占位符
/// - 错误处理
/// - 内存优化
/// - 淡入动画
class OptimizedCachedImage extends StatelessWidget {
  const OptimizedCachedImage({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.fadeInDuration = const Duration(milliseconds: 300),
    this.fadeOutDuration = const Duration(milliseconds: 300),
    this.fadeInCurve = Curves.easeIn,
    this.color,
    this.colorBlendMode,
    this.cacheManager,
    this.useOldImageOnUrlChange = false,
    this.httpHeaders,
    this.borderRadius,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  final Curve fadeInCurve;
  final Color? color;
  final BlendMode? colorBlendMode;
  final BaseCacheManager? cacheManager;
  final bool useOldImageOnUrlChange;
  final Map<String, String>? httpHeaders;
  final BorderRadius? borderRadius;

  static const int _kMaxMemCacheSize = 2560; // 2K Resolution Cap

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return errorWidget ?? _buildDefaultErrorWidget();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // 1. 计算目标渲染尺寸 (Target Render Size)
        double? targetWidth = (width != null && width!.isFinite) ? width : null;
        if (targetWidth == null && constraints.maxWidth.isFinite) {
          targetWidth = constraints.maxWidth;
        }

        double? targetHeight = (height != null && height!.isFinite) ? height : null;
        if (targetHeight == null && constraints.maxHeight.isFinite) {
          targetHeight = constraints.maxHeight;
        }

        // 2. 计算内存缓存尺寸 (MemCache Size)
        final double dpr = MediaQuery.devicePixelRatioOf(context);
        int? finalCacheWidth;
        int? finalCacheHeight;

        if (targetWidth != null && targetWidth > 0) {
          finalCacheWidth = (targetWidth * dpr).round();
          if (finalCacheWidth > _kMaxMemCacheSize) {
            finalCacheWidth = _kMaxMemCacheSize;
          }
        }

        if (targetHeight != null && targetHeight > 0) {
          finalCacheHeight = (targetHeight * dpr).round();
          if (finalCacheHeight > _kMaxMemCacheSize) {
            finalCacheHeight = _kMaxMemCacheSize;
          }
        }

        // 3. 极端保底防溢出策略 (避免双空导致加载原图撑爆堆内存)
        if (finalCacheWidth == null && finalCacheHeight == null) {
          // 如果没有任何约束，最大限制在 800px 以防溢出
          finalCacheWidth = 800;
        }

        // 常态：渲染带网络缓存的真实图片
        final image = CachedNetworkImage(
          imageUrl: imageUrl!,
          width: width,
          height: height,
          fit: fit,
          placeholder: (context, url) => placeholder ?? _buildDefaultPlaceholder(),
          errorWidget: (context, url, error) {
            debugPrint(
              '❌ OptimizedCachedImage Error: ${LogService.redactUrl(url, maskHost: true)} - ${LogService.sanitize(error.toString())}',
            );
            return errorWidget ?? _buildDefaultErrorWidget();
          },
          fadeInDuration: fadeInDuration,
          fadeOutDuration: fadeOutDuration,
          fadeInCurve: fadeInCurve,
          color: color,
          colorBlendMode: colorBlendMode,
          cacheManager: cacheManager ?? locator<EmbyCacheManager>().cacheManager,
          memCacheWidth: finalCacheWidth,
          memCacheHeight: finalCacheHeight,
          useOldImageOnUrlChange: useOldImageOnUrlChange,
          httpHeaders: httpHeaders,
        );

        if (borderRadius != null) {
          return ClipRRect(
            borderRadius: borderRadius!,
            child: image,
          );
        }

        return image;
      },
    );
  }

  Widget _buildDefaultPlaceholder() => Stack(
        alignment: Alignment.center,
        children: [
          AppImagePlaceholder(
            width: width,
            height: height,
            borderRadius: borderRadius,
          ),
          const AppLoadingIndicator(radius: 10),
        ],
      );

  Widget _buildDefaultErrorWidget() => AppImagePlaceholder(
        width: width,
        height: height,
        isError: true,
        borderRadius: borderRadius,
      );
}

/// 圆形头像优化组件
class OptimizedAvatar extends StatelessWidget {
  const OptimizedAvatar({
    super.key,
    required this.imageUrl,
    this.radius = 20,
    this.placeholder,
    this.errorWidget,
  });
  final String imageUrl;
  final double radius;
  final Widget? placeholder;
  final Widget? errorWidget;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: Colors.transparent,
        child: ClipOval(
          child: OptimizedCachedImage(
            imageUrl: imageUrl,
            width: radius * 2,
            height: radius * 2,
            placeholder: placeholder,
            errorWidget: errorWidget,
          ),
        ),
      );
}

/// 背景图片优化组件
class OptimizedBackgroundImage extends StatelessWidget {
  const OptimizedBackgroundImage({
    super.key,
    required this.imageUrl,
    required this.child,
    this.fit = BoxFit.cover,
    this.overlayColor,
    this.overlayOpacity = 0.3,
  });
  final String imageUrl;
  final Widget child;
  final BoxFit fit;
  final Color? overlayColor;
  final double? overlayOpacity;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned.fill(
            child: OptimizedCachedImage(imageUrl: imageUrl, fit: fit),
          ),
          if (overlayColor != null)
            Positioned.fill(
              child: Container(
                color: overlayColor!.withValues(alpha: overlayOpacity ?? 0.3),
              ),
            ),
          child,
        ],
      );
}
