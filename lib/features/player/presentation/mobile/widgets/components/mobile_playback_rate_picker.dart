import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_side_panel.dart';

/// [设计] 倍速选择控制面板
/// 采用高斯模糊背景与悬浮胶囊设计，符合 iOS 极致美学
class MobilePlaybackRatePicker extends StatelessWidget {
  const MobilePlaybackRatePicker({
    super.key,
    required this.currentRate,
    required this.onRateSelected,
  });

  final double currentRate;
  final ValueChanged<double> onRateSelected;

  // 倍速梯度定义
  static const List<double> rates = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0];

  @override
  Widget build(BuildContext context) => MobilePlayerSidePanel(
        title: '倍速',
        icon: CupertinoIcons.timer,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children:
                rates.map((rate) => _buildRateItem(context, rate)).toList(),
          ),
        ),
      );


  Widget _buildRateItem(BuildContext context, double rate) {
    final bool isSelected = (currentRate - rate).abs() < 0.01;
    
    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          HapticFeedback.mediumImpact();
          onRateSelected(rate);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.1),
            width: 0.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.2),
                    blurRadius: 15,
                    spreadRadius: 1,
                  )
                ]
              : [],
        ),
        child: Center(
          child: Text(
            '${rate}x',
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
