import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/details/presentation/utils/item_navigation_helper.dart';
import 'package:xremby/features/library/presentation/manager/library_bloc.dart';
import 'package:xremby/features/library/presentation/manager/library_event.dart';
import 'package:xremby/features/library/presentation/manager/library_state.dart';
import 'package:xremby/features/library/presentation/widgets/library_sort_widgets.dart';
import 'package:xremby/shared/components/liquid_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_header.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';
import 'package:xremby/shared/modules/cards/poster_placeholder.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/shared/utils/image_preloader.dart';
import 'package:xremby/shared/utils/scroll_state_manager.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    this.parentId,
    required this.title,
    this.collectionType,
    this.isOfflineMode = false,
    this.personId,
  });
  final String? parentId;
  final String title;
  final String? collectionType;
  final bool isOfflineMode;
  final String? personId;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late ScrollController _scrollController;
  late final LibraryBloc _libraryBloc;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.autoManageScrollState();
    _scrollController.addListener(_onScroll);

    _libraryBloc = locator<LibraryBloc>()
      ..add(
        LibraryFetchStarted(
          parentId: widget.parentId,
          collectionType: widget.collectionType,
          personId: widget.personId,
        ),
      );
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      _libraryBloc.add(const LibraryLoadMoreRequested());
    }
  }

  @override
  void dispose() {
    _libraryBloc.close();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildHUDHeader(
    BuildContext context,
    AppTheme theme,
    LibraryState state,
  ) {
    final hasTabs = widget.collectionType != null;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Material(
          color: theme.background.withValues(alpha: 0.75),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 0.5,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                XrembyHeader(
                  title: widget.title,
                  showBackButton: widget.parentId != null,
                  actions: const [LibrarySortButton()],
                ),
                if (hasTabs)
                  _buildSegmentControl(context, theme, state.currentTab),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentControl(
    BuildContext context,
    AppTheme theme,
    int currentTab,
  ) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    height: 36,
    decoration: BoxDecoration(
      color: theme.onSurface.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(18),
    ),
    child: RepaintBoundary(
      child: Row(
        children: [
          _buildSegmentTab(context, theme, '节目', 0, currentTab),
          _buildSegmentTab(context, theme, '文件夹', 1, currentTab),
        ],
      ),
    ),
  );

  Widget _buildSegmentTab(
    BuildContext context,
    AppTheme theme,
    String title,
    int index,
    int currentTab,
  ) {
    final isSelected = currentTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (currentTab != index) {
            context.read<LibraryBloc>().add(LibraryTabChanged(index));
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isSelected ? theme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            title,
            style: TextStyle(
              color: isSelected
                  ? theme.onSurface
                  : theme.onSurface.withValues(alpha: 0.5),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSliver(int currentTab) {
    const padding = 16.0;
    const spacing = 8.0;
    const childAspectRatio = 0.53;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(padding, 0, padding, padding + 16),
      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) => const PosterPlaceholder(),
          childCount: 16,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
        ),
      ),
    );
  }

  Widget _buildDataSliver(
    BuildContext context,
    AppTheme theme,
    List<EmbyItem> data,
    int currentTab,
  ) {
    const padding = 16.0;
    const spacing = 8.0;
    const childAspectRatio = 0.53;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(padding, 0, padding, padding + 16),
      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) =>
              _buildPosterCard(context, data[index], currentTab),
          childCount: data.length,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final hasTabs = widget.collectionType != null;
    final topPadding = hasTabs ? 140.0 : 80.0;

    return BlocProvider.value(
      value: _libraryBloc,
      child: Builder(
        builder: (context) => Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: theme.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: LiquidBackground()),
              SafeArea(
                bottom: false,
                child: BlocListener<LibraryBloc, LibraryState>(
                  listenWhen: (previous, current) =>
                      previous.status != current.status &&
                          current.status == LibraryStatus.success ||
                      previous.items.length != current.items.length,
                  listener: (context, state) {
                    if (state.status == LibraryStatus.success &&
                        state.items.isNotEmpty) {
                      final preloadItems = state.items.length > 50
                          ? state.items.sublist(state.items.length - 50)
                          : state.items;
                      ImagePreloadScheduler.preloadItems(
                        preloadItems,
                      );
                    }
                  },
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<LibraryBloc>().add(
                        const LibraryRefreshRequested(),
                      );
                    },
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      cacheExtent: 500,
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.only(top: topPadding),
                        ),
                        BlocBuilder<LibraryBloc, LibraryState>(
                          builder: (context, state) =>
                              _buildMainContentSliver(context, state, theme),
                        ),
                        BlocBuilder<LibraryBloc, LibraryState>(
                          builder: (context, state) =>
                              _buildFooterSliver(context, state, theme),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: BlocBuilder<LibraryBloc, LibraryState>(
                  buildWhen: (previous, current) =>
                      previous.currentTab != current.currentTab,
                  builder: (context, state) =>
                      _buildHUDHeader(context, theme, state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _navigateAndRefresh(BuildContext context, Widget page) async {
    final bloc = context.read<LibraryBloc>();
    final result = await AppRouter.push<dynamic>(context, page);
    if (result != null) {
      bloc.add(const LibraryRefreshRequested());
    }
  }

  Future<void> _navigateAndRefreshDetail(BuildContext context, EmbyItem item) async {
    final bloc = context.read<LibraryBloc>();
    await ItemNavigationHelper.pushItemDetail(
      context,
      item,
      heroTag: '${item.id}_library',
    );
    if (!mounted) return;
    bloc.add(const LibraryRefreshRequested());
  }

  Widget _buildMainContentSliver(
    BuildContext context,
    LibraryState state,
    AppTheme theme,
  ) {
    if (state.status == LibraryStatus.loading && state.items.isEmpty) {
      return _buildLoadingSliver(state.currentTab);
    }

    if (state.status == LibraryStatus.failure) {
      final error = state.error;
      const errorTitle = '加载失败';
      final errorMessage = error ?? '无法加载内容，请稍后重试';

      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  errorTitle,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: theme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    context.read<LibraryBloc>().add(
                      const LibraryRefreshRequested(),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    textStyle: const TextStyle(fontSize: 16),
                  ),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.status == LibraryStatus.success && state.items.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text('没有找到影片')),
      );
    }

    return _buildDataSliver(context, theme, state.items, state.currentTab);
  }

  Widget _buildPosterCard(
    BuildContext context,
    EmbyItem item,
    int currentTab,
  ) => PosterCard(
    item: item,
    showDetails: true,
    showEpisodeCount: currentTab != 1,
    showRating: currentTab != 1,
    contextPrefix: 'library',
    onTap: () {
      if (item.isFolder) {
        _navigateAndRefresh(
          context,
          LibraryPage(
            parentId: item.id,
            title: item.name,
            collectionType: widget.collectionType,
          ),
        );
      } else {
        _navigateAndRefreshDetail(context, item);
      }
    },
  );

  Widget _buildFooterSliver(
    BuildContext context,
    LibraryState state,
    AppTheme theme,
  ) {
    if (state.items.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: state.hasMore
              ? state.status == LibraryStatus.loadingMore
                    ? Column(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                theme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '加载中...',
                            style: TextStyle(
                              color: theme.onSurface.withValues(alpha: 0.5),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink()
              : Text(
                  '我也是有底线的',
                  style: TextStyle(
                    color: theme.onSurface.withValues(alpha: 0.3),
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
        ),
      ),
    );
  }
}
