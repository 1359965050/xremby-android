import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class StorageIndicatorBar extends StatelessWidget {
  const StorageIndicatorBar({
    super.key,
    required this.theme,
    required this.imageBytes,
    required this.databaseBytes,
    required this.logBytes,
    required this.totalBytes,
  });

  final AppTheme theme;
  final int imageBytes;
  final int databaseBytes;
  final int logBytes;
  final int totalBytes;

  @override
  Widget build(BuildContext context) {
    // 即使 total 为 0 也给一个极小值避免除以 0
    final double safeTotal = totalBytes <= 0 ? 1 : totalBytes.toDouble();
    
    final imageWeight = imageBytes / safeTotal;
    final dbWeight = databaseBytes / safeTotal;
    final logWeight = logBytes / safeTotal;

    // 分类颜色 (iOS 风格)
    const imageColor = Color(0xFFFF9F0A); // 橙
    const dbColor = Color(0xFF0A84FF);    // 蓝
    const logColor = Color(0xFFBF5AF2);   // 紫
    final emptyColor = theme.onSurface.withValues(alpha: 0.1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 进度条
        Container(
          height: 12,
          width: double.infinity,
          decoration: BoxDecoration(
            color: emptyColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Row(
              children: [
                if (imageWeight > 0.001)
                  Expanded(
                    flex: (imageWeight * 1000).toInt(),
                    child: Container(color: imageColor),
                  ),
                if (dbWeight > 0.001)
                  Expanded(
                    flex: (dbWeight * 1000).toInt(),
                    child: Container(color: dbColor),
                  ),
                if (logWeight > 0.001)
                  Expanded(
                    flex: (logWeight * 1000).toInt(),
                    child: Container(color: logColor),
                  ),
                // 剩余空白区域
                Expanded(
                  flex: ((1 - (imageWeight + dbWeight + logWeight)) * 1000).toInt().clamp(0, 1000),
                  child: const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // 图例
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _buildLegendItem('图片缓存', imageColor),
            _buildLegendItem('元数据/历史', dbColor),
            _buildLegendItem('日志/临时', logColor),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: const SizedBox(width: 8, height: 8),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: theme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      );
}
