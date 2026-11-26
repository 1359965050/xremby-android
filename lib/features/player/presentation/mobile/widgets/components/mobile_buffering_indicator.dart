import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// [设计] 高级缓冲指示器 (移动端专用)
/// 采用液态玻璃 (Liquid Glass) 风格，集成进度百分比
class MobileBufferingIndicator extends StatelessWidget {
  const MobileBufferingIndicator({
    super.key,
    required this.percent,
    required this.speed,
  });

  final int percent;
  final String speed;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;

    const containerWidth = 240.0;
    const containerPadding = 24.0;
    const iconSize = 48.0;
    const titleFontSize = 18.0;
    const percentFontSize = 15.0;
    const progressBarWidth = 180.0;
    const progressBarHeight = 6.0;

    return Center(
      child: Container(
        width: containerWidth,
        padding: const EdgeInsets.all(containerPadding),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A1A2E).withValues(alpha: 0.85),
              const Color(0xFF16213E).withValues(alpha: 0.85),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.primary.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: theme.primary.withValues(alpha: 0.15),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 动画旋转图标
            _RotatingIcon(iconSize: iconSize, theme: theme),
            const SizedBox(height: 16),

            // 标题
            const Text(
              '缓冲中',
              style: TextStyle(
                color: Colors.white,
                fontSize: titleFontSize,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),

            // 网速显示
            Text(
              speed,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),

            // 进度条背景
            Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  width: progressBarWidth,
                  height: progressBarHeight,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(progressBarHeight / 2),
                  ),
                ),
                // 进度条填充
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  width: progressBarWidth * (percent / 100),
                  height: progressBarHeight,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.primary, theme.primary.withValues(alpha: 0.7)],
                    ),
                    borderRadius: BorderRadius.circular(progressBarHeight / 2),
                    boxShadow: [
                      BoxShadow(
                        color: theme.primary.withValues(alpha: 0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 百分比文字
            Text(
              '$percent%',
              style: TextStyle(
                color: theme.primary,
                fontSize: percentFontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RotatingIcon extends StatefulWidget {
  const _RotatingIcon({required this.iconSize, required this.theme});
  final double iconSize;
  final AppTheme theme;

  @override
  State<_RotatingIcon> createState() => _RotatingIconState();
}

class _RotatingIconState extends State<_RotatingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
      turns: _controller,
      child: Icon(
        CupertinoIcons.rays,
        size: widget.iconSize,
        color: widget.theme.primary,
      ),
    );
}
