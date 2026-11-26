import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/performance_service.dart';
import 'package:xremby/shared/components/liquid_glass.dart';

class DetailsSkeleton extends StatelessWidget {
  const DetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 标题占位 (大标题)
          _buildBox(width: 200, height: 28),
          const SizedBox(height: 16),

          // 2. 元数据占位 (星级、年份等)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildBox(width: 40, height: 16),
              const SizedBox(width: 8),
              _buildBox(width: 60, height: 16),
              const SizedBox(width: 8),
              _buildBox(width: 50, height: 16),
            ],
          ),
          const SizedBox(height: 24),

          // 3. 操作药丸占位
          Center(child: _buildBox(width: 260, height: 48, radius: 24)),
          const SizedBox(height: 20),

          // 4. 操作图标行
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 3; i++) ...[
                _buildBox(width: 42, height: 42, radius: 21),
                if (i < 2) const SizedBox(width: 24),
              ]
            ],
          ),
          const SizedBox(height: 24),

          // 5. 简介占位
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBox(width: double.infinity, height: 14),
              const SizedBox(height: 8),
              _buildBox(width: double.infinity, height: 14),
              const SizedBox(height: 8),
              _buildBox(width: 200, height: 14),
            ],
          ),

          const SizedBox(height: 32),

          // 6. 列表占位 (剧集或演职员)
          _buildBox(width: 60, height: 20),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _buildBox(width: 140, height: 140, radius: 12),
            ),
          ),
        ],
      );

  Widget _buildBox({required double width, required double height, double radius = 6}) => ValueListenableBuilder<bool>(
        valueListenable: locator<PerformanceService>().isAnyScrolling,
        builder: (context, isScrolling, _) => isScrolling
            ? Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(radius),
                ),
              )
            : SizedBox(
                width: width,
                height: height,
                child: LiquidGlassContainer(
                  blurSigma: 5,
                  padding: EdgeInsets.zero,
                  borderRadius: BorderRadius.circular(radius),
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  child: const SizedBox.shrink(),
                ),
              ),
      );
}
