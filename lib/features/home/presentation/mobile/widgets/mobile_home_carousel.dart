import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class MobileHomeCarousel extends StatefulWidget {
  const MobileHomeCarousel({
    super.key,
    required this.items,
    required this.onItemTap,
    this.horizontalPadding = 16.0,
  });

  final List<EmbyItem> items;
  final void Function(EmbyItem, {String? heroTag}) onItemTap;
  final double horizontalPadding;

  @override
  State<MobileHomeCarousel> createState() => _MobileHomeCarouselState();
}

class _MobileHomeCarouselState extends State<MobileHomeCarousel> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _isPressed = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final theme = locator<ThemeManager>().current;
    final screenWidth = MediaQuery.of(context).size.width;
    final carouselHeight = screenWidth * 0.5625; // 16:9 比例

    return BlocBuilder<SettingsCubit, SettingsState>(
      bloc: locator<SettingsCubit>(),
      buildWhen: (prev, curr) => prev.isRatingHidden != curr.isRatingHidden,
      builder: (context, settingsState) => Column(
      children: [
        SizedBox(
          height: carouselHeight,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              return AnimatedBuilder(
                animation: _pageController,
                builder: (context, child) {
                  double value = 1.0;
                  if (_pageController.position.haveDimensions) {
                    value = (_pageController.page! - index).abs();
                    value = (1 - (value * 0.1)).clamp(0.9, 1.0);
                  }
                  return Transform.scale(
                    scale: value,
                    child: child,
                  );
                },
                child: Builder(
                  builder: (context) {
                    final isMobile = Platform.isIOS || Platform.isAndroid;
                    
                    final Widget content = Container(
                      margin: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // 背景图 (优先 Backdrop，如果没有则用 Primary 垫底)
                          EmbyImage(
                            itemId: item.id,
                            imageTag: item.backdropImageTag ?? item.primaryImageTag,
                            imageType: item.backdropImageTag != null ? 'Backdrop' : 'Primary',
                            enableHero: true,
                            heroTag: 'carousel_${item.id}',
                          ),
                          
                          // 渐变蒙层
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.6),
                                  ],
                                  stops: const [0.6, 1.0],
                                ),
                              ),
                            ),
                          ),
                          
                          // 文字信息层
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (item.productionYear != null || (item.communityRating != null && !settingsState.isRatingHidden))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      children: [
                                        if (item.productionYear != null)
                                          Text(
                                            '${item.productionYear}',
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.8),
                                              fontSize: 12,
                                            ),
                                          ),
                                        if (item.productionYear != null && item.communityRating != null && !settingsState.isRatingHidden)
                                          Container(
                                            margin: const EdgeInsets.symmetric(horizontal: 8),
                                            width: 3,
                                            height: 3,
                                            decoration: const BoxDecoration(
                                              color: Colors.white54,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        if (item.communityRating != null && !settingsState.isRatingHidden)
                                          Row(
                                            children: [
                                              const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                                              const SizedBox(width: 2),
                                              Text(
                                                item.communityRating!.toStringAsFixed(1),
                                                style: const TextStyle(
                                                  color: Colors.amber,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );

                    return GestureDetector(
                      onTapDown: isMobile ? (_) => setState(() => _isPressed = true) : null,
                      onTapUp: isMobile ? (_) => setState(() => _isPressed = false) : null,
                      onTapCancel: isMobile ? () => setState(() => _isPressed = false) : null,
                      onTap: () {
                        final tag = 'carousel_${item.id}';
                        widget.onItemTap(item, heroTag: tag);
                      },
                      child: isMobile 
                        ? AnimatedScale(
                            scale: _isPressed ? 0.98 : 1.0,
                            duration: const Duration(milliseconds: 100),
                            curve: Curves.easeOutCubic,
                            child: AnimatedOpacity(
                              opacity: _isPressed ? 0.85 : 1.0,
                              duration: const Duration(milliseconds: 100),
                              child: content,
                            ),
                          )
                        : content,
                    );
                  },
                ),
              );
            },
          ),
        ),
        
        // 指示器 (iOS 风格)
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.items.length, (index) {
            final isCurrent = _currentIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isCurrent ? 12 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isCurrent 
                    ? theme.primary 
                    : theme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    ),
  );
}
}
