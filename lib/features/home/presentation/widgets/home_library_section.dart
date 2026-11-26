import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/home/presentation/widgets/home_section_wrapper.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class HomeLibrarySection extends StatelessWidget {
  const HomeLibrarySection({
    super.key,
    required this.items,
    required this.theme,
    required this.isMobile,
    required this.onItemTap,
    this.onItemPlay,
    required this.onRetry,
    this.horizontalPadding = 16.0,
  });

  final List<EmbyItem>? items;
  final AppTheme theme;
  final bool isMobile;
  final void Function(EmbyItem, {String? heroTag}) onItemTap;
  final void Function(EmbyItem, {String? heroTag})? onItemPlay;
  final VoidCallback onRetry;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    if (items == null) {
      final height = isMobile ? 101.0 : 110.0;
      return HomeSectionWrapper(
        title: '我的媒体库',
        isMobile: isMobile,
        horizontalPadding: horizontalPadding,
        child: SizedBox(
          height: height,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            separatorBuilder: (ctx, index) => const SizedBox(width: 16),
            itemBuilder: (context, index) => AspectRatio(
              aspectRatio: 16 / 9.0,
              child: LiquidGlassContainer(
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
    }

    if (items!.isEmpty) return const SizedBox.shrink();

    return HomeSectionWrapper(
      title: '我的媒体库',
      isMobile: isMobile,
      horizontalPadding: horizontalPadding,
      child: RepaintBoundary(
        child: SizedBox(
          height: isMobile ? 101.0 : 110.0,
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            // [性能优化] 增加预取范围，确保滑动平稳
            cacheExtent: 600.0,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            itemCount: items!.length,
            separatorBuilder: (ctx, index) => const SizedBox(width: 16),
            itemBuilder: (context, index) => AspectRatio(
              aspectRatio: 16 / 9.0,
              child: PosterCard(
                item: items![index],
                contextPrefix: 'home_lib',
                imageType: 'Backdrop',
                showEpisodeCount: false,
                onTap: () => onItemTap(items![index], heroTag: 'home_lib_${items![index].id}'),
                onPlay: onItemPlay != null ? () => onItemPlay!(items![index], heroTag: 'home_lib_${items![index].id}') : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
