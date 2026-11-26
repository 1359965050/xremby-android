import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 纯数字样式的剧集选集按钮
class EpisodeNumberButton extends StatefulWidget {
  const EpisodeNumberButton({
    super.key,
    required this.item,
    required this.theme,
    required this.onTap,
    this.isSelected = false,
  });

  final EmbyItem item;
  final AppTheme theme;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  State<EpisodeNumberButton> createState() => _EpisodeNumberButtonState();
}

class _EpisodeNumberButtonState extends State<EpisodeNumberButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = widget.theme;
    
    // 进度与状态
    final isPlayed = item.userData?.played ?? false;
    final progress = (item.userData?.playbackPositionTicks ?? 0) / (item.runTimeTicks ?? 1);
    final hasProgress = progress > 0.05 && progress < 0.95;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: widget.isSelected 
                ? theme.primary 
                : (_isHovered ? Colors.white.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.05)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.isSelected 
                  ? Colors.white.withValues(alpha: 0.2) 
                  : (_isHovered ? Colors.white.withValues(alpha: 0.1) : Colors.transparent),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 数字
              Text(
                '${item.indexNumber ?? "?"}',
                style: TextStyle(
                  color: widget.isSelected ? Colors.white : Colors.white70,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),

              // 状态标识
              if (isPlayed && !widget.isSelected)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: theme.primary.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                
              // 进度条 (底部极细的一条)
              if (hasProgress && !widget.isSelected)
                Positioned(
                  bottom: 8,
                  left: 12,
                  right: 12,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(1),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.primary,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
