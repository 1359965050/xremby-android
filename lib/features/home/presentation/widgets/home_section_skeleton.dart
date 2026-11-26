import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/home_component.dart';
import 'package:xremby/features/home/presentation/widgets/home_section_wrapper.dart';
import 'package:xremby/shared/components/liquid_glass.dart';

/// 首页版块骨架屏 - 提供精确的高度占位和基础视觉结构
class HomeSectionSkeleton extends StatelessWidget {
  const HomeSectionSkeleton({
    super.key,
    required this.component,
    required this.isMobile,
    this.horizontalPadding = 16.0,
  });

  final HomeComponent component;
  final bool isMobile;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final double contentHeight;
    final double aspectRatio;

    // 根据组件类型和平台预估高度
    switch (component.type) {
      case HomeComponentType.library:
        contentHeight = isMobile ? 101.0 : 110.0;
        aspectRatio = 16 / 9.0;
        break;
      case HomeComponentType.resume:
        contentHeight = isMobile ? 101.0 : 110.0;
        aspectRatio = 16 / 9.0;
        break;
      case HomeComponentType.latest:
        contentHeight = isMobile ? 184.0 : 224.0;
        aspectRatio = 2 / 3.0;
        break;
      case HomeComponentType.carousel:
        contentHeight = isMobile ? 200.0 : 250.0; // 轮播图桌面端暂不显示，这里仅作对齐
        aspectRatio = 16 / 9.0;
        break;
    }

    return HomeSectionWrapper(
      title: component.title,
      isMobile: isMobile,
      horizontalPadding: horizontalPadding,
      child: SizedBox(
        height: contentHeight,
        child: ListView.separated(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (ctx, index) => const SizedBox(width: 16),
          itemBuilder: (context, index) {
            final skeletonColor = theme.colorScheme.onSurface.withValues(alpha: 0.05);

            return ValueListenableBuilder<bool>(
              valueListenable: locator.performance.isAnyScrolling,
              builder: (context, isScrolling, _) {
                if (component.type == HomeComponentType.latest) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: isScrolling
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  color: skeletonColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const SizedBox.expand(),
                              )
                            : LiquidGlassContainer(
                                width: contentHeight / 1.5,
                                borderRadius: BorderRadius.circular(12),
                                child: const SizedBox.expand(),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: contentHeight / 1.5 * 0.6,
                        height: 12,
                        decoration: BoxDecoration(
                          color: skeletonColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  );
                } else {
                  return isScrolling
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: skeletonColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SizedBox(
                            width: contentHeight * aspectRatio,
                            child: const SizedBox.expand(),
                          ),
                        )
                      : LiquidGlassContainer(
                          width: contentHeight * aspectRatio,
                          borderRadius: BorderRadius.circular(12),
                          child: const SizedBox.expand(),
                        );
                }
              },
            );
          },
        ),
      ),
    );
  }
}
