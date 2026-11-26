import 'package:flutter/material.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';

/// 播放器专用侧边选择面板 (胶囊版)
/// 匹配倍速窗口的 126px 窄版风格，支持高斯模糊降级方案
class MobilePlayerSidePanel extends StatelessWidget {
  const MobilePlayerSidePanel({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.width = 120, // 设定默认宽度为 120
  });

  final String title;
  final Widget child;
  final IconData? icon;
  final double width;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          // 1. 透明背景遮罩 (点击关闭)
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(color: Colors.transparent),
          ),

          // 2. 右侧窄版面板
          Align(
            alignment: Alignment.centerRight,
            child: Hero(
              tag: 'player_side_panel_$title',
              child: Material(
                color: Colors.transparent, // 修复黄线
                child: MobileIOSBlurContainer(
                  width: width,
                  backgroundColor: Colors.black.withValues(alpha: 0.4),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    bottomLeft: Radius.circular(32),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 标题区 (仅标题)
                      Text(
                        title,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 内容列表
                      Flexible(
                        child: child,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}
