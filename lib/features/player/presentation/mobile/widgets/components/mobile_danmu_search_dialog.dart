import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/player/data/models/dandan_model.dart';
import 'package:xremby/features/player/logic/managers/danmu_manager.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class MobileDanmuSearchDialog extends StatefulWidget {
  const MobileDanmuSearchDialog({
    super.key,
    required this.initialQuery,
    this.onEpisodeBound,
  });
  final String initialQuery;
  final Future<void> Function(DandanAnime anime, DandanEpisode episode)?
      onEpisodeBound;

  @override
  State<MobileDanmuSearchDialog> createState() => _DanmuSearchDialogState();
}

class _DanmuSearchDialogState extends State<MobileDanmuSearchDialog> {
  late final TextEditingController _searchController;
  final ScrollController _scrollController = ScrollController();
  
  List<DandanAnime> _animes = [];
  List<DandanEpisode> _episodes = [];
  DandanAnime? _selectedAnime;
  
  bool _isLoadingAnimes = false;
  bool _isLoadingEpisodes = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    // 延迟执行初始搜索，确保 Context 已初始化
    WidgetsBinding.instance.addPostFrameCallback((_) => _performSearch());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoadingAnimes = true;
      _animes = [];
      _selectedAnime = null;
      _episodes = [];
      _error = null;
    });

    try {
      final manager = context.read<DanmuManager>();
      final results = await manager.searchAnime(query);
      if (mounted) {
        setState(() {
          _animes = results;
          _isLoadingAnimes = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '搜索失败');
    }
  }

  Future<void> _selectAnime(DandanAnime anime) async {
    setState(() {
      _selectedAnime = anime;
      _isLoadingEpisodes = true;
      _episodes = [];
    });

    try {
      final manager = context.read<DanmuManager>();
      final results = await manager.getEpisodes(anime.animeId);
      if (mounted) {
        setState(() {
          _episodes = results;
          _isLoadingEpisodes = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '加载剧集失败');
    }
  }

  void _onEpisodeSelected(DandanEpisode episode) {
    final anime = _selectedAnime;
    if (anime != null && widget.onEpisodeBound != null) {
      widget.onEpisodeBound!(anime, episode);
    } else if (anime != null) {
      context.read<DanmuManager>().selectManualEpisode(anime, episode);
    } else {
      context.read<DanmuManager>().loadEpisode(episode.episodeId);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Hero(
          tag: 'danmu_search_dialog',
          child: MobileIOSBlurContainer(
            width: 400,
            height: 320,
            backgroundColor: Colors.black.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(24),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                // 搜索栏
                _buildSearchBar(theme),

                const Divider(color: Colors.white10, height: 1),

                // 主内容区
                Expanded(
                  child: _selectedAnime == null
                      ? _buildAnimeList()
                      : _buildEpisodeList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(AppTheme theme) => Padding(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        if (_selectedAnime != null)
          CupertinoButton(
            padding: const EdgeInsets.only(right: 8),
            onPressed: () => setState(() => _selectedAnime = null),
            child: const Icon(CupertinoIcons.back, color: Colors.white70, size: 20),
          ),
        Expanded(
          child: CupertinoSearchTextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            placeholder: '搜索番剧名称...',
            placeholderStyle: const TextStyle(color: Colors.white24, fontSize: 13),
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            onSubmitted: (_) => _performSearch(),
          ),
        ),
        const SizedBox(width: 8),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          onPressed: () => Navigator.pop(context),
          child: const Icon(CupertinoIcons.xmark_circle_fill, color: Colors.white24, size: 22),
        ),
      ],
    ),
  );

  Widget _buildAnimeList() {
    if (_isLoadingAnimes) {
      return const Center(child: CupertinoActivityIndicator(color: Colors.white70));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle, color: Colors.white24, size: 40),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.white38, fontSize: 13)),
            const SizedBox(height: 16),
            CupertinoButton(
              onPressed: _performSearch,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }
    if (_animes.isEmpty) {
      return const Center(
        child: Text('未找到相关番剧', style: TextStyle(color: Colors.white38, fontSize: 13)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _animes.length,
      separatorBuilder: (_, _) => const Divider(color: Colors.white10, height: 1, indent: 16),
      itemBuilder: (context, index) {
        final anime = _animes[index];
        return ListTile(
          onTap: () => _selectAnime(anime),
          title: Text(
            anime.animeTitle,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${anime.typeDescription} • ${anime.source}',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
          trailing: const Icon(CupertinoIcons.chevron_right, color: Colors.white12, size: 14),
        );
      },
    );
  }

  Widget _buildEpisodeList() {
    if (_isLoadingEpisodes) {
      return const Center(child: CupertinoActivityIndicator(color: Colors.white70));
    }
    
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white.withValues(alpha: 0.03),
          child: Text(
            _selectedAnime!.animeTitle,
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.2,
            ),
            itemCount: _episodes.length,
            itemBuilder: (context, index) {
              final ep = _episodes[index];
              return CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => _onEpisodeSelected(ep),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    ep.episodeNumber,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
