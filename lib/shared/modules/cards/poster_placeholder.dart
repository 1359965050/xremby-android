import 'package:flutter/material.dart';

class PosterPlaceholder extends StatelessWidget {
  const PosterPlaceholder({super.key, this.aspectRatio = 2 / 3});
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 定义暗色模式下的占位颜色 (深空黑)
    final baseColor = isDark ? const Color(0xFF1E1E2C) : Colors.grey[300]!;
    final iconColor = isDark ? const Color(0xFF2A2A35) : Colors.grey[400]!;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: baseColor,
          child: Center(
            child: Icon(
              Icons.movie_creation_outlined,
              color: iconColor.withValues(alpha: 0.2),
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}
