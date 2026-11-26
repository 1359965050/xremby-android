import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 播放器专用交互按键 (透明重构版)
/// 遵循桌面端极致纯净原则，移除所有背景色与模糊效果
class MobilePlayerActionButton extends StatefulWidget {
  const MobilePlayerActionButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 24,
    this.label,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(8),
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? label;
  final Color color;
  final EdgeInsets padding;

  @override
  State<MobilePlayerActionButton> createState() => _PlayerActionButtonState();
}

class _PlayerActionButtonState extends State<MobilePlayerActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          minimumSize: Size.zero,
          onPressed: widget.onTap,
          child: AnimatedScale(
            scale: _isHovered ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: widget.padding,
                  decoration: const BoxDecoration(
                    color: Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.color.withValues(alpha: _isHovered ? 1.0 : 0.85),
                    size: widget.size,
                    shadows: const [
                      Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                    ],
                  ),
                ),
                if (widget.label != null) ...[
                  const SizedBox(width: 4),
                  Text(
                    widget.label!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: _isHovered ? 1.0 : 0.8),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      shadows: const [
                        Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );

}
