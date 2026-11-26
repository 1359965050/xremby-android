import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/features/details/logic/details_cubit.dart';
import 'package:xremby/features/details/logic/details_state.dart';
import 'package:xremby/features/details/presentation/widgets/detail_action_bar.dart';
import 'package:xremby/features/details/presentation/widgets/detail_app_bar_background.dart';
import 'package:xremby/features/details/presentation/widgets/detail_description.dart';
import 'package:xremby/features/details/presentation/widgets/detail_resource_section.dart';
import 'package:xremby/features/details/presentation/widgets/detail_series_section.dart';
import 'package:xremby/features/details/presentation/widgets/item_detail_header_info.dart';
import 'package:xremby/features/player/presentation/pages/player_page.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage({
    super.key,
    required this.item,
    this.initialEpisodeId,
    this.heroTag = 'item-detail',
  });

  final EmbyItem item;
  final String? initialEpisodeId;
  final String heroTag;

  static Route<void> route(EmbyItem item, {String? initialEpisodeId, String heroTag = 'item-detail'}) =>
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailPage(item: item, initialEpisodeId: initialEpisodeId, heroTag: heroTag),
        settings: const RouteSettings(name: 'item_detail'),
      );

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => DetailsCubit(item, initialEpisodeId: initialEpisodeId),
        child: _ItemDetailView(heroTag: heroTag),
      );
}

class _ItemDetailView extends StatefulWidget {
  const _ItemDetailView({required this.heroTag});
  final String heroTag;

  @override
  State<_ItemDetailView> createState() => _ItemDetailViewState();
}

class _ItemDetailViewState extends State<_ItemDetailView> {
  late final ScrollController _scrollController;
  final ValueNotifier<bool> _isScrollingNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final isScrolling = _scrollController.offset > 50;
    if (_isScrollingNotifier.value != isScrolling) {
      _isScrollingNotifier.value = isScrolling;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _isScrollingNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.isDark ? theme.background : theme.surfaceVariant,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 1. 高性能 AppBar 与背景
            BlocBuilder<DetailsCubit, DetailsState>(
              buildWhen: (p, c) => p.rootItem != c.rootItem,
              builder: (context, state) => _buildSliverAppBar(theme, state),
            ),

            // 2. 主体内容层
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // 3. 标题与核心元数据
                    BlocBuilder<DetailsCubit, DetailsState>(
                      buildWhen: (p, c) => p.rootItem != c.rootItem,
                      builder: (context, state) => RepaintBoundary(
                        child: ItemDetailHeaderInfo(
                          item: state.rootItem,
                          theme: theme,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // 操作栏
                    BlocBuilder<DetailsCubit, DetailsState>(
                      builder: (context, state) => RepaintBoundary(
                        child: DetailActionBar(
                          state: state,
                          theme: theme,
                          onPlay: () => _playItemLocal(context, state, state.activeItem ?? state.rootItem),
                          onShowVersions: () => _showVersionsMenu(context, l10n, state),
                          onShowSubtitles: () => _showSubtitlesMenu(context, l10n, state),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // 简介
                    BlocBuilder<DetailsCubit, DetailsState>(
                      buildWhen: (p, c) => p.fullItem != c.fullItem,
                      builder: (context, state) => DetailDescription(state: state, theme: theme),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),

            // 剧集区域
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: BlocBuilder<DetailsCubit, DetailsState>(
                  buildWhen: (p, c) => 
                      p.episodes != c.episodes || 
                      p.activeItem != c.activeItem ||
                      p.episodeViewMode != c.episodeViewMode ||
                      p.episodeSortAscending != c.episodeSortAscending ||
                      p.selectedSeason != c.selectedSeason,
                  builder: (context, state) => RepaintBoundary(
                    child: DetailSeriesSection(
                      state: state,
                      theme: theme,
                    ),
                  ),
                ),
              ),
            ),

            // 资源/推荐区域
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 100),
              sliver: SliverToBoxAdapter(
                child: BlocBuilder<DetailsCubit, DetailsState>(
                  buildWhen: (p, c) => p.similarItems != c.similarItems || p.otherServerResources != c.otherServerResources,
                  builder: (context, state) => RepaintBoundary(
                    child: DetailResourceSection(
                      state: state,
                      theme: theme,
                      onItemTap: (item) => _handleItemJump(context, item),
                      onShowMediaDetails: (source) => _showMediaDetailSheet(theme, l10n, source),
                    ),
                  ),
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(AppTheme theme, DetailsState state) {
    final item = state.rootItem;
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 22),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: ValueListenableBuilder<bool>(
          valueListenable: _isScrollingNotifier,
          builder: (context, isScrolling, _) => DetailAppBarBackground(
            item: item,
            isScrolling: isScrolling,
            heroTag: widget.heroTag,
            backgroundColor: theme.isDark ? theme.background : theme.surfaceVariant,
          ),
        ),
      ),
    );
  }

  // --- 业务方法 ---

  Future<void> _playItemLocal(BuildContext context, DetailsState state, EmbyItem item) async {
    final mediaSourceId = state.selectedSourceId;
    if (mediaSourceId == null) return;

    final cubit = context.read<DetailsCubit>();

    await Navigator.push(context, MaterialPageRoute<void>(
      builder: (_) => PlayerPage(
        item,
        episodes: state.episodes,
        mediaSourceId: mediaSourceId,
        audioStreamIndex: state.selectedAudioIndex,
        subtitleStreamIndex: state.selectedSubtitleIndex,
      ),
    ));

    if (!mounted) return;
    cubit.loadAllData();
    final activeItem = cubit.state.activeItem;
    if (activeItem != null) {
      cubit.selectActiveItem(activeItem);
    }
  }

  void _showVersionsMenu(BuildContext context, AppLocalizations l10n, DetailsState state) {
    final versions = state.activeItem?.mediaSources ?? state.rootItem.mediaSources;
    if (versions == null || versions.isEmpty) return;
    
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.selectPlaybackVersion),
        actions: versions.map((v) => CupertinoActionSheetAction(
          onPressed: () {
            context.read<DetailsCubit>().selectMediaSource(v.id);
            Navigator.pop(ctx);
          },
          isDefaultAction: v.id == state.selectedSourceId,
          child: Text(v.displayName),
        )).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.cancel),
        ),
      ),
    );
  }

  void _showSubtitlesMenu(BuildContext context, AppLocalizations l10n, DetailsState state) {
    final sources = state.activeItem?.mediaSources ?? state.rootItem.mediaSources;
    final mediaSource = sources?.firstWhereOrNull((source) => source.id == state.selectedSourceId) ?? sources?.firstOrNull;
    final List<MediaStream> streams = mediaSource?.mediaStreams.where((s) => s.isSubtitle).toList() ?? <MediaStream>[];
    
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.selectSubtitleTrack),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              context.read<DetailsCubit>().selectSubtitleStream(null);
              Navigator.pop(ctx);
            },
            isDefaultAction: state.selectedSubtitleIndex == null,
            child: Text(l10n.noSubtitle),
          ),
          ...streams.asMap().entries.map((entry) {
            final MediaStream stream = entry.value;
            final int displayIdx = entry.key + 1;
            return CupertinoActionSheetAction(
              onPressed: () {
                context.read<DetailsCubit>().selectSubtitleStream(stream.index);
                Navigator.pop(ctx);
              },
              isDefaultAction: state.selectedSubtitleIndex == stream.index,
              child: Text(stream.displayTitle ?? l10n.subtitleWithIndex(displayIdx)),
            );
          }),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.cancel),
        ),
      ),
    );
  }

  void _handleItemJump(BuildContext context, EmbyItem target) {
    Navigator.pushReplacement(context, ItemDetailPage.route(target));
  }

  void _showMediaDetailSheet(AppTheme theme, AppLocalizations l10n, MediaSource source) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Material(
        color: Colors.transparent,
        child: Container(
          height: MediaQuery.sizeOf(ctx).height * 0.7,
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.mediaDetailInfo,
                    style: TextStyle(color: theme.onSurface, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Icon(Icons.close_rounded, color: theme.onSurface.withValues(alpha: 0.3)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildDetailSection(l10n.fileAttributes, [
                      _detailRow(l10n.container, (source.container ?? 'Unknown').toUpperCase(), theme),
                      _detailRow(l10n.totalBitrate, source.bitrate != null ? '${(source.bitrate! / 1000000).toStringAsFixed(1)} Mbps' : 'N/A', theme),
                    ], theme),
                    const SizedBox(height: 24),
                    ...source.mediaStreams.map((s) {
                      if (s.isVideo) {
                        return _buildDetailSection(l10n.videoTrackWithIndex(s.index), [
                          _detailRow(l10n.codec, s.codec?.toUpperCase() ?? 'N/A', theme),
                          _detailRow(l10n.resolution, s.width != null ? '${s.width}x${s.height}' : 'N/A', theme),
                          _detailRow(l10n.frameRate, s.averageFrameRate?.toString() ?? 'N/A', theme),
                          _detailRow(l10n.dynamicRange, s.videoRange ?? 'SDR', theme),
                          _detailRow(l10n.pixelFormat, s.pixelFormat ?? 'N/A', theme),
                        ], theme);
                      } else if (s.isAudio) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: _buildDetailSection(l10n.audioTrackWithIndex(s.index), [
                            _detailRow(l10n.language, s.language?.toUpperCase() ?? 'UNKNOWN', theme),
                            _detailRow(l10n.codec, s.codec?.toUpperCase() ?? 'N/A', theme),
                            _detailRow(l10n.channels, s.channels?.toString() ?? 'N/A', theme),
                            _detailRow(l10n.sampleRate, s.sampleRate != null ? '${s.sampleRate} Hz' : 'N/A', theme),
                          ], theme),
                        );
                      }
                      return const SizedBox.shrink();
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children, AppTheme theme) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: theme.primary, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1),
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.onSurface.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: children),
          ),
        ],
      );

  Widget _detailRow(String label, String value, AppTheme theme) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: theme.onSurface.withValues(alpha: 0.5), fontSize: 13)),
            Text(value, style: TextStyle(color: theme.onSurface, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
