import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/notifications/ui_notifications.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/home_component.dart';
import 'package:xremby/features/home/models/home_view_snapshot.dart';
import 'package:xremby/features/home/presentation/home_ui_delegate.dart';
import 'package:xremby/features/home/presentation/mobile/widgets/mobile_home_carousel.dart';
import 'package:xremby/features/home/presentation/widgets/home_latest_library_section.dart';
import 'package:xremby/features/home/presentation/widgets/home_library_section.dart';
import 'package:xremby/features/home/presentation/widgets/home_reactive_wrapper.dart';
import 'package:xremby/features/home/presentation/widgets/home_resume_section.dart';
import 'package:xremby/features/home/presentation/widgets/home_section_skeleton.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/pages/home_layout_page.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class HomeMobileView extends StatefulWidget {
  const HomeMobileView({super.key, required this.delegate});
  final HomeUIDelegate delegate;

  @override
  State<HomeMobileView> createState() => _HomeMobileViewState();
}

class _HomeMobileViewState extends State<HomeMobileView> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _isNavVisibleNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<bool> _isEditButtonVisibleNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _isNavVisibleNotifier.dispose();
    _isEditButtonVisibleNotifier.dispose();
    super.dispose();
  }

  void _onScroll() {
    final direction = _scrollController.position.userScrollDirection;
    if (direction == ScrollDirection.reverse) {
      if (_isNavVisibleNotifier.value) {
        _isNavVisibleNotifier.value = false;
        _isEditButtonVisibleNotifier.value = true;
        const ToggleNavigationNotification(false).dispatch(context);
      }
    } else if (direction == ScrollDirection.forward) {
      if (!_isNavVisibleNotifier.value) {
        _isNavVisibleNotifier.value = true;
        _isEditButtonVisibleNotifier.value = false;
        const ToggleNavigationNotification(true).dispatch(context);
      }
    }
    
    if (_scrollController.offset <= 0 && !_isNavVisibleNotifier.value) {
      _isNavVisibleNotifier.value = true;
      _isEditButtonVisibleNotifier.value = false;
      const ToggleNavigationNotification(true).dispatch(context);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;
          final themeData = theme.themeData;
          final topPadding = MediaQuery.paddingOf(context).top;
          final safeTop = topPadding > 0 ? topPadding : 24.0;
          const topMargin = 8.0;
          const horizontalPadding = 16.0;

          return Stack(
            children: [
              RefreshIndicator(
                color: themeData.colorScheme.primary,
                backgroundColor:
                    themeData.colorScheme.surface.withValues(alpha: 0.98),
                edgeOffset: safeTop,
                onRefresh: () async {
                  HapticFeedback.mediumImpact();
                  await widget.delegate.onRefresh(forceRefresh: true);
                },
                child: ListenableBuilder(
                  listenable: locator.homeLayoutService,
                  builder: (context, _) {
                    final components = locator.homeLayoutService.components;

                    return CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      cacheExtent: 200.0,
                      slivers: [
                        SliverToBoxAdapter(child: SizedBox(height: safeTop + topMargin)),

                        // 动态组件映射
                        ...components
                            .where((c) => c.isVisible)
                            .mapIndexed((index, comp) {
                          final hasData =
                              _hasData(comp, widget.delegate.currentSnapshot);
                          final delay = (index <= 1 || hasData)
                              ? Duration.zero
                              : Duration(milliseconds: (index - 1) * 100);

                          return SliverToBoxAdapter(
                            key: ValueKey(comp.id),
                            child: RepaintBoundary(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _StaggeredLoadingWrapper(
                                  delay: delay,
                                  skeleton: HomeSectionSkeleton(
                                      component: comp, isMobile: true),
                                  child: _buildComponent(
                                      comp, theme, horizontalPadding),
                                ),
                              ),
                            ),
                          );
                        }),

                        const SliverToBoxAdapter(child: SizedBox(height: 160)),
                      ],
                    );
                  },
                ),
              ),
              _buildFloatingEditButton(themeData, theme),
            ],
          );
        },
      );

  bool _hasData(HomeComponent comp, HomeViewSnapshot snapshot) {
    switch (comp.type) {
      case HomeComponentType.carousel:
        return snapshot.carouselItems.isNotEmpty;
      case HomeComponentType.library:
        return snapshot.libraries != null && snapshot.libraries!.isNotEmpty;
      case HomeComponentType.resume:
        return snapshot.resumeItems != null && snapshot.resumeItems!.isNotEmpty;
      case HomeComponentType.latest:
        final items = snapshot.latestItems[comp.libraryId];
        return items != null && items.isNotEmpty;
    }
  }

  Widget _buildComponent(
    HomeComponent comp,
    AppTheme theme,
    double horizontalPadding,
  ) {
    switch (comp.type) {
      case HomeComponentType.carousel:
        return BlocBuilder<SettingsCubit, SettingsState>(
          buildWhen: (prev, curr) => prev.isCarouselEnabled != curr.isCarouselEnabled,
          builder: (context, settings) {
            if (!settings.isCarouselEnabled) return const SizedBox.shrink();
            
            return HomeReactiveWrapper<List<EmbyItem>>(
              snapshotStream: widget.delegate.snapshotStream,
              initialData: widget.delegate.currentSnapshot.carouselItems,
              selector: (s) => s.carouselItems,
              builder: (context, items) => MobileHomeCarousel(
                items: items,
                onItemTap: widget.delegate.handleItemTap,
                horizontalPadding: horizontalPadding,
              ),
            );
          },
        );
      case HomeComponentType.library:
        return HomeReactiveWrapper<List<EmbyItem>?>(
          snapshotStream: widget.delegate.snapshotStream,
          initialData: widget.delegate.currentSnapshot.libraries,
          selector: (s) => s.libraries,
          builder: (context, libraries) {
            final components = locator.homeLayoutService.components;
            final sortedLibraries = libraries == null
                ? null
                : (List<EmbyItem>.from(libraries)
                  ..removeWhere((lib) {
                    final comp = components.firstWhereOrNull(
                      (c) => c.type == HomeComponentType.latest && c.libraryId == lib.id,
                    );
                    return comp != null && !comp.isVisible;
                  })
                  ..sort((a, b) {
                    final indexA = components.indexWhere(
                      (c) => c.type == HomeComponentType.latest && c.libraryId == a.id,
                    );
                    final indexB = components.indexWhere(
                      (c) => c.type == HomeComponentType.latest && c.libraryId == b.id,
                    );
                    final valA = indexA == -1 ? 9999 : indexA;
                    final valB = indexB == -1 ? 9999 : indexB;
                    return valA.compareTo(valB);
                  }));

            return HomeLibrarySection(
              items: sortedLibraries,
              theme: theme,
              isMobile: true,
              horizontalPadding: horizontalPadding,
              onItemTap: widget.delegate.handleItemTap,
              onItemPlay: widget.delegate.handlePlayNow,
              onRetry: () => widget.delegate.onRefresh(forceRefresh: true),
            );
          },
        );
      case HomeComponentType.resume:
        return HomeReactiveWrapper<List<EmbyItem>?>(
          snapshotStream: widget.delegate.snapshotStream,
          initialData: widget.delegate.currentSnapshot.resumeItems,
          selector: (s) => s.resumeItems,
          builder: (context, resumeItems) => HomeResumeSection(
            items: resumeItems,
            isMobile: true,
            horizontalPadding: horizontalPadding,
            onItemTap: widget.delegate.handleItemTap,
            onItemPlay: widget.delegate.handlePlayNow,
          ),
        );
      case HomeComponentType.latest:
        final libraryId = comp.libraryId;
        if (libraryId == null) return const SizedBox.shrink();
        
        return HomeLatestLibrarySection(
          libraryId: libraryId,
          delegate: widget.delegate,
          horizontalPadding: horizontalPadding,
        );
    }
  }

  Widget _buildFloatingEditButton(ThemeData themeData, AppTheme theme) => Positioned(
        left: 16,
        bottom: 72,
        child: RepaintBoundary(
          child: ValueListenableBuilder<bool>(
            valueListenable: _isEditButtonVisibleNotifier,
            builder: (context, isVisible, _) => AnimatedScale(
                scale: isVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: isVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      AppRouter.pushSharedAxis<void>(context, const HomeLayoutPage());
                    },
                    child: LiquidGlassContainer(
                      width: 48,
                      height: 48,
                      blurSigma: 0.0,
                      shape: BoxShape.circle,
                      borderColor: theme.onSurface.withValues(alpha: 0.1),
                      child: Icon(
                        Icons.dashboard_customize_rounded,
                        color: themeData.colorScheme.onSurfaceVariant,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
          ),
        ),
      );
}

/// 内部辅助组件：实现分阶加载
class _StaggeredLoadingWrapper extends StatefulWidget {
  const _StaggeredLoadingWrapper({
    required this.child,
    required this.delay,
    required this.skeleton,
  });

  final Widget child;
  final Widget skeleton;
  final Duration delay;

  @override
  State<_StaggeredLoadingWrapper> createState() => _StaggeredLoadingWrapperState();
}

class _StaggeredLoadingWrapperState extends State<_StaggeredLoadingWrapper> {
  bool _isVisible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _isVisible = true;
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) {
          setState(() => _isVisible = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.topLeft,
          children: [
            ...previousChildren,
            ?currentChild,
          ],
        ),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: _isVisible ? widget.child : widget.skeleton,
      );
}
