import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/shared/components/optimized_cached_image.dart';
import 'package:xremby/shared/modules/app_image_placeholder.dart';

enum EmbyImageType { primary, backdrop, thumb, banner, disc, logo }

class EmbyImage extends StatefulWidget {
  const EmbyImage({
    super.key,
    required this.itemId,
    this.tag,
    this.imageTag, // 兼容旧版命名
    this.type = EmbyImageType.primary,
    this.imageType, // 兼容旧版命名 (String)
    this.width = double.infinity,
    this.height = double.infinity,
    this.fit = BoxFit.cover,
    this.showPlaceholder = true,
    this.errorWidget,
    this.borderRadius,
    this.maxWidth,
    this.maxHeight,
    this.quality = 80,
    this.blurHash,
    this.useBlur = false,
    this.enableHero = false,
    this.heroTag,
    this.aspectRatio,
  });

  final String itemId;
  final String? tag;
  final String? imageTag;
  final EmbyImageType type;
  final String? imageType;
  final double width;
  final double height;
  final BoxFit fit;
  final bool showPlaceholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;
  final int? maxWidth;
  final int? maxHeight;
  final int quality;
  final String? blurHash;
  final bool useBlur;
  final bool enableHero;
  final String? heroTag;
  final double? aspectRatio;

  @override
  State<EmbyImage> createState() => _EmbyImageState();
}

class _EmbyImageState extends State<EmbyImage> {
  final _mediaHelper = locator<MediaHelper>();

  @override
  Widget build(BuildContext context) {
    if (widget.itemId.isEmpty) return _defaultErrorWidget();

    final imageUrl = _buildUrl();
    final effectiveTag = widget.tag ?? widget.imageTag;

    // 如果没有图片标签且没有远程URL，直接显示占位图
    if ((effectiveTag == null || effectiveTag.isEmpty) && (imageUrl == null || imageUrl.isEmpty)) {
      return _defaultPlaceholder();
    }

    Widget image = OptimizedCachedImage(
      imageUrl: imageUrl!,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      placeholder: widget.showPlaceholder ? _defaultPlaceholder() : null,
      errorWidget: widget.errorWidget ?? _defaultErrorWidget(),
    );

    if (widget.useBlur) {
      image = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: image,
      );
    }

    if (widget.enableHero && widget.heroTag != null) {
      image = Hero(tag: widget.heroTag!, child: image);
    }

    if (widget.borderRadius != null) {
      image = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: image,
      );
    }

    // 重点优化：强制比例以防止 Layout Shift
    final effectiveAspectRatio = widget.aspectRatio ?? _getDefaultAspectRatio();
    if (effectiveAspectRatio != null) {
      image = AspectRatio(
        aspectRatio: effectiveAspectRatio,
        child: image,
      );
    }

    return image;
  }

  double? _getDefaultAspectRatio() {
    switch (widget.type) {
      case EmbyImageType.primary:
        return 2 / 3;
      case EmbyImageType.backdrop:
      case EmbyImageType.thumb:
        return 16 / 9;
      case EmbyImageType.banner:
        return 1000 / 185;
      case EmbyImageType.disc:
      case EmbyImageType.logo:
        return null;
    }
  }

  String? _buildUrl() {
    final effectiveTag = widget.tag ?? widget.imageTag;
    if (baseUrl.isEmpty) return null;

    final String typeStr;
    if (widget.imageType != null) {
      typeStr = widget.imageType!;
    } else {
      switch (widget.type) {
        case EmbyImageType.backdrop:
          typeStr = 'Backdrop';
          break;
        case EmbyImageType.thumb:
          typeStr = 'Thumb';
          break;
        case EmbyImageType.banner:
          typeStr = 'Banner';
          break;
        case EmbyImageType.disc:
          typeStr = 'Disc';
          break;
        case EmbyImageType.logo:
          typeStr = 'Logo';
          break;
        case EmbyImageType.primary:
          typeStr = 'Primary';
          break;
      }
    }

    // --- 锐化优化逻辑 ---
    // 1. 计算目标逻辑宽度
    final double logicalWidth = widget.maxWidth?.toDouble() ??
        (widget.width.isFinite ? widget.width : 0);

    // 2. 转换为物理像素宽度 (根据设备像素比 DPR)
    int physicalWidth = 0;
    if (logicalWidth > 0 && logicalWidth.isFinite) {
      // 获取当前设备的像素比 (如 Retina 为 2.0, 部分安卓为 3.0)
      final double dpr = MediaQuery.devicePixelRatioOf(context);
      physicalWidth = (logicalWidth * dpr).ceil();
    }

    // 使用 MediaHelper 的通用方法向服务器请求对应尺寸的图片
    return _mediaHelper.getImageUrl(
      widget.itemId,
      tag: effectiveTag,
      type: typeStr,
      width: physicalWidth,
    );
  }

  String get baseUrl => locator.authService.baseUrl ?? '';

  Widget _defaultPlaceholder() => AppImagePlaceholder(
        width: widget.width,
        height: widget.height,
        borderRadius: widget.borderRadius,
      );

  Widget _defaultErrorWidget() => AppImagePlaceholder(
        width: widget.width,
        height: widget.height,
        isError: true,
        borderRadius: widget.borderRadius,
      );
}
