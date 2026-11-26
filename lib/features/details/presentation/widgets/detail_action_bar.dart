import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/features/details/logic/details_cubit.dart';
import 'package:xremby/features/details/logic/details_state.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 详情页主操作栏
/// 包含播放、标记已看、版本切换等交互
class DetailActionBar extends StatelessWidget {
  const DetailActionBar({
    super.key,
    required this.state,
    required this.theme,
    required this.onPlay,
    required this.onShowVersions,
    required this.onShowSubtitles,
  });

  final DetailsState state;
  final AppTheme theme;
  final VoidCallback onPlay;
  final VoidCallback onShowVersions;
  final VoidCallback onShowSubtitles;

  @override
  Widget build(BuildContext context) {
    final currentTarget = state.activeItem ?? state.rootItem;
    final isFavorite = currentTarget.userData?.isFavorite ?? false;
    final hasResume =
        (currentTarget.userData?.playbackPositionTicks ?? 0.0) > 0;
    final cubit = context.read<DetailsCubit>();

    final progress =
        (currentTarget.runTimeTicks != null && currentTarget.runTimeTicks! > 0)
        ? (currentTarget.userData?.playbackPositionTicks ?? 0) /
              currentTarget.runTimeTicks!
        : 0.0;

    final isDark = theme.isDark;

    final showVersions = currentTarget.mediaSources?.length != null &&
        currentTarget.mediaSources!.length > 1;

    final showSubtitles = (currentTarget.mediaSources
                ?.firstWhereOrNull((s) => s.id == state.selectedSourceId) ??
            currentTarget.mediaSources?.firstOrNull)
        ?.mediaStreams
        .any((s) => s.isSubtitle) ??
        false;

    final actionButtons = <Widget>[
      _ActionButton(
        icon: Icons.check_circle_rounded,
        label: '标记已看',
        theme: theme,
        isActive: currentTarget.userData?.played ?? false,
        activeColor: const Color(0xFF34C759),
        onTap: cubit.toggleWatchedStatus,
      ),
      _ActionButton(
        icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        label: '收藏',
        theme: theme,
        isActive: isFavorite,
        activeColor: const Color(0xFFFF2D55),
        onTap: cubit.toggleFavoriteStatus,
      ),
      if (showVersions)
        _ActionButton(
          icon: Icons.layers_rounded,
          label: '选择版本',
          theme: theme,
          onTap: onShowVersions,
        ),
      if (showSubtitles)
        _ActionButton(
          icon: Icons.subtitles_rounded,
          label: '字幕配置',
          theme: theme,
          onTap: onShowSubtitles,
        ),
    ];

    final isTwoButtons = actionButtons.length == 2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. 播放主按钮
        GestureDetector(
          onTap: onPlay,
          child: Center(
            child: Container(
              height: 48,
              width: MediaQuery.sizeOf(context).width * 0.78, // 略微加宽以容纳更多信息
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasResume
                        ? Icons.play_circle_filled_rounded
                        : Icons.play_arrow_rounded,
                    color: theme.primary,
                    size: 26,
                  ),
                  const SizedBox(width: 8),

                  // 文本组：[播放 label] + [集数]
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hasResume ? '继续播放' : '立即播放',
                          style: TextStyle(
                            color: theme.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        if (currentTarget.type == 'Episode' &&
                            currentTarget.indexNumber != null) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '|',
                              style: TextStyle(
                                color: theme.onSurface.withValues(alpha: 0.1),
                                fontSize: 14,
                                fontWeight: FontWeight.w200,
                              ),
                            ),
                          ),
                          Text(
                            '第 ${currentTarget.indexNumber} 集',
                            style: TextStyle(
                              color: theme.primary.withValues(alpha: 0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 进度进度圆圈 (紧跟在集数后面)
                  if (hasResume && progress > 0) ...[
                    const SizedBox(width: 12),
                    _buildProgressCircle(progress),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        // 2. 辅助功能栏
        // 2. 辅助功能栏
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: isTwoButtons
                ? MainAxisAlignment.center
                : MainAxisAlignment.spaceEvenly,
            children: isTwoButtons
                ? [
                    actionButtons[0],
                    const SizedBox(width: 48),
                    actionButtons[1],
                  ]
                : actionButtons,
          ),
        ),
      ],
    );
  }


  Widget _buildProgressCircle(double progress) => SizedBox(
    width: 24,
    height: 24,
    child: Stack(
      alignment: Alignment.center,
      children: [
        CircularProgressIndicator(
          value: progress,
          strokeWidth: 2.5,
          backgroundColor: theme.onSurface.withValues(alpha: 0.08),
          valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
        ),

        // 在 24px 大小下显示文字可能太挤，仅显示圆圈或非常小的文字
        // 既然用户想要百分比圆圈，我们保留微型文字
        Text(
          '${(progress * 100).toInt()}%',
          style: TextStyle(
            color: theme.onSurface,
            fontSize: 8,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.theme,
    this.isActive = false,
    this.activeColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final AppTheme theme;
  final bool isActive;
  final Color? activeColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isActive
        ? (activeColor ?? theme.primary)
        : theme.onSurface.withValues(alpha: 0.65);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.onSurface.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: effectiveColor, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: theme.onSurface.withValues(alpha: 0.5),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
