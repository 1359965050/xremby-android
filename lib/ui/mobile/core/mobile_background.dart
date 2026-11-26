import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/performance_service.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 移动端专属全局背景 (液态玻璃效果)
/// 
/// 采用高性能色块方案，避免全屏 BackdropFilter 导致的性能大幅下降。
class MobileBackground extends StatefulWidget {
  const MobileBackground({super.key});

  @override
  State<MobileBackground> createState() => _MobileBackgroundState();
}

class _MobileBackgroundState extends State<MobileBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final _performanceService = locator<PerformanceService>();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([
          locator<ThemeManager>(),
          _performanceService.isScrollingFast,
        ]),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;
          final isDark = theme.isDark;
          
          return RepaintBoundary(
            child: ColoredBox(
              color: theme.background,
              child: Stack(
                children: [
                  // 背景大图 (如果有)
                  if (theme.backgroundImage != null)
                    Positioned.fill(
                      child: Opacity(
                        opacity: isDark ? 0.3 : 0.5,
                        child: Image.asset(
                          theme.backgroundImage!,
                          fit: BoxFit.cover,
                          cacheWidth: 1024,
                        ),
                      ),
                    ),
                  
                  // 液态色块层
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      // 当快速滚动时，停止位置计算以节省算力
                      if (_performanceService.isScrollingFast.value) return child!;
                      
                      return Stack(
                        children: [
                          _buildBlob(
                            color: theme.primary.withValues(alpha: isDark ? 0.12 : 0.08),
                            size: 400,
                            top: -100 + 50 * math.sin(_controller.value * 2 * math.pi),
                            left: -50 + 30 * math.cos(_controller.value * 2 * math.pi),
                          ),
                          _buildBlob(
                            color: (isDark ? theme.secondary : theme.primary).withValues(alpha: isDark ? 0.08 : 0.05),
                            size: 500,
                            bottom: -150 + 40 * math.cos(_controller.value * 2 * math.pi),
                            right: -100 + 60 * math.sin(_controller.value * 2 * math.pi),
                          ),
                          if (!isDark) // 白天模式增加一个亮色块
                            _buildBlob(
                              color: theme.accent.withValues(alpha: 0.03),
                              size: 300,
                              top: 200 + 40 * math.sin(_controller.value * 1.5 * math.pi),
                              right: -50 + 30 * math.cos(_controller.value * 1.5 * math.pi),
                            ),
                        ],
                      );
                    },
                    child: const SizedBox.expand(),
                  ),

                  // 最终叠加的一层极轻微的磨砂感（可选）
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.background.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _buildBlob({
    required Color color,
    required double size,
    double? top,
    double? left,
    double? bottom,
    double? right,
  }) =>
      Positioned(
        top: top,
        left: left,
        bottom: bottom,
        right: right,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color,
                blurRadius: 100,
                spreadRadius: 50,
              ),
            ],
          ),
        ),
      );
}
