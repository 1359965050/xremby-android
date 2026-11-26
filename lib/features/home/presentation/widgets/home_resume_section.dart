import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/features/home/presentation/widgets/home_section_wrapper.dart';
import 'package:xremby/features/home/presentation/widgets/horizontal_list_item.dart';
import 'package:xremby/shared/components/liquid_glass.dart';

class HomeResumeSection extends StatelessWidget {
  const HomeResumeSection({
    super.key,
    required this.items,
    required this.isMobile,
    required this.onItemTap,
    this.onItemPlay,
    this.horizontalPadding = 16.0,
  });

  final List<EmbyItem>? items;
  final bool isMobile;
  final void Function(EmbyItem, {String? heroTag}) onItemTap;
  final void Function(EmbyItem, {String? heroTag})? onItemPlay;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    const aspectRatio = 16 / 9.0;
    final height = isMobile ? 101.0 : 110.0;

    if (items == null) {
      return HomeSectionWrapper(
        title: '继续观看',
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
            itemBuilder: (context, _) => LiquidGlassContainer(
              width: height * aspectRatio,
              height: height,
              borderRadius: BorderRadius.circular(12),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
    }

    if (items!.isEmpty) {
      if (isMobile) return const SizedBox.shrink(); 
      
      final authService = locator<AuthService>();
      final userId = authService.userId ?? 'N/A';
      final displayId = userId.length > 8 ? userId.substring(0, 8) : userId;

      return HomeSectionWrapper(
        title: '继续观看',
        isMobile: isMobile,
        horizontalPadding: horizontalPadding,
        child: SizedBox(
          height: height,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '没有需要继续播放的内容',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ID: $displayId | Count: 0',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return HomeSectionWrapper(
      title: '继续观看',
      isMobile: isMobile,
      horizontalPadding: horizontalPadding,
      child: RepaintBoundary(
        child: SizedBox(
          height: height,
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            cacheExtent: 500.0,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            itemCount: items!.length,
            separatorBuilder: (ctx, index) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final item = items![index];
              return HorizontalListItem(
                item: item,
                aspectRatio: aspectRatio,
                contextPrefix: 'home_resume_',
                isWide: true,
                showRating: true,
                onTap: onItemTap,
                onPlay: onItemPlay,
              );
            },
          ),
        ),
      ),
    );
  }
}
