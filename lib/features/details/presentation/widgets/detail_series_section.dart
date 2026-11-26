import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:xremby/features/details/logic/details_cubit.dart';
import 'package:xremby/features/details/logic/details_state.dart';
import 'package:xremby/features/details/presentation/widgets/episode_card.dart';
import 'package:xremby/features/details/presentation/widgets/episode_number_button.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 剧集选择区域组 (重构版)
/// 包含进度显示、视图模式切换、排序切换以及横向滚动选集
class DetailSeriesSection extends StatelessWidget {
  const DetailSeriesSection({
    super.key,
    required this.state,
    required this.theme,
  });

  final DetailsState state;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) {
    final episodes = state.episodes;
    final item = state.rootItem;

    if (episodes.isEmpty) {
      // 如果是剧集/分集但数据还没来，显示骨架屏以稳定布局
      if (item.isSeries || item.isEpisode || item.type == 'Season') {
        return _buildSkeleton(theme);
      }
      return const SizedBox.shrink();
    }

    final cubit = context.read<DetailsCubit>();
    final seasons = state.seasonsMap.keys.toList()..sort();
    final currentSeason = state.selectedSeason ?? (seasons.contains(1) ? 1 : (seasons.isNotEmpty ? seasons.first : 1));
    
    // 1. 过滤 & 排序
    var currentEpisodes = episodes.where((e) => (e.parentIndexNumber ?? 1) == currentSeason).toList();
    if (!state.episodeSortAscending) {
      currentEpisodes = currentEpisodes.reversed.toList();
    }

    // 2. 计算进度 (已看/总数)
    final watchedCount = currentEpisodes.where((e) => e.userData?.played ?? false).length;
    final totalCount = currentEpisodes.length;

    // 3. UI 参数
    final isNumberMode = state.episodeViewMode == EpisodeViewMode.number;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 头部：标题与功能按钮
        _buildHeader(context, watchedCount, totalCount, seasons, currentSeason),
        const SizedBox(height: 20),
        
        // 横向列表
        SizedBox(
          height: isNumberMode ? 64 : 100, 
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            itemCount: currentEpisodes.length,
            padding: const EdgeInsets.only(right: 24), // 留白，防止滚动到底部太紧凑
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final ep = currentEpisodes[index];
              final isSelected = state.activeItem?.id == ep.id;

              if (isNumberMode) {
                return EpisodeNumberButton(
                  item: ep,
                  theme: theme,
                  isSelected: isSelected,
                  onTap: () => cubit.selectActiveItem(ep),
                );
              }

              return EpisodeCard(
                item: ep,
                theme: theme,
                onTap: () => cubit.selectActiveItem(ep),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context, 
    int watched, 
    int total,
    List<int> sortedSeasons,
    int currentSeason,
  ) {
    final cubit = context.read<DetailsCubit>();
    
    return Row(
      children: [
        // 标题与进度
        GestureDetector(
          onTap: () => _showSeasonPicker(context, sortedSeasons),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                currentSeason == 0 ? '特殊篇' : '第 $currentSeason 季',
                style: theme.titleStyle.copyWith(fontSize: 18),
              ),
              // 如果是多季，显示一个小箭头提示可点击
              if (sortedSeasons.length > 1) ...[
                const SizedBox(width: 4),
                Icon(
                  LucideIcons.chevronDown,
                  size: 14,
                  color: theme.onSurface.withValues(alpha: 0.3),
                ),
              ],
            ],
          ),
        ),
        
        const Spacer(),

        // 功能按钮组
        _IconButton(
          icon: state.episodeViewMode == EpisodeViewMode.number 
              ? LucideIcons.layoutGrid // 数字模式显示网格图标
              : LucideIcons.list,      // 卡片模式显示列表图标
          onPressed: cubit.toggleEpisodeViewMode,
          theme: theme,
        ),
        const SizedBox(width: 16),
        _IconButton(
          icon: state.episodeSortAscending 
              ? LucideIcons.arrowDownNarrowWide 
              : LucideIcons.arrowUpNarrowWide,
          onPressed: cubit.toggleEpisodeSortOrder,
          theme: theme,
        ),
      ],
    );
  }

  void _showSeasonPicker(BuildContext context, List<int> sortedSeasons) {
    if (sortedSeasons.length <= 1) return;
    final cubit = context.read<DetailsCubit>();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: sortedSeasons.map((s) => ListTile(
            title: Text(s == 0 ? '特殊篇' : '第 $s 季', textAlign: TextAlign.center),
            selected: state.selectedSeason == s,
            onTap: () {
              cubit.selectSeason(s);
              Navigator.pop(ctx);
            },
          )).toList(),
        ),
      ),
    );
  }
  Widget _buildSkeleton(AppTheme theme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(width: 80, height: 20, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4))),
          const Spacer(),
          Container(width: 40, height: 20, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4))),
        ],
      ),
      const SizedBox(height: 16),
      SizedBox(
        height: 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 5,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) => Container(
            width: 168,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    ],
  );
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon, required this.onPressed, required this.theme});
  final IconData icon;
  final VoidCallback onPressed;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: theme.onSurface.withValues(alpha: 0.6), size: 20),
        style: IconButton.styleFrom(
          padding: const EdgeInsets.all(8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
}
