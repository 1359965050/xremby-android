import 'package:flutter/material.dart';

class HomeSectionWrapper extends StatefulWidget {
  const HomeSectionWrapper({
    super.key,
    required this.title,
    required this.child,
    this.onActionTap,
    this.actionLabel,
    this.actionIcon,
    required this.isMobile, // 新增 isMobile 参数以支持触感反馈识别
    this.horizontalPadding = 16.0,
    this.topPadding = 12.0,
    this.bottomPadding = 12.0,
  });

  final String title;
  final Widget child;
  final VoidCallback? onActionTap;
  final String? actionLabel;
  final IconData? actionIcon;
  final bool isMobile;
  final double horizontalPadding;
  final double topPadding;
  final double bottomPadding;

  @override
  State<HomeSectionWrapper> createState() => _HomeSectionWrapperState();
}

class _HomeSectionWrapperState extends State<HomeSectionWrapper> {
  bool _isActionPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RepaintBoundary(
          child: Padding(
            padding: EdgeInsets.fromLTRB(widget.horizontalPadding, widget.topPadding, widget.horizontalPadding, widget.bottomPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (widget.onActionTap != null)
                  GestureDetector(
                    onTapDown: widget.isMobile ? (_) => setState(() => _isActionPressed = true) : null,
                    onTapUp: widget.isMobile ? (_) => setState(() => _isActionPressed = false) : null,
                    onTapCancel: widget.isMobile ? () => setState(() => _isActionPressed = false) : null,
                    onTap: widget.onActionTap,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedScale(
                      scale: _isActionPressed ? 0.98 : 1.0,
                      duration: const Duration(milliseconds: 100),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: _isActionPressed ? 0.85 : 1.0,
                        duration: const Duration(milliseconds: 100),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.actionLabel != null)
                                Text(
                                  widget.actionLabel!,
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurface,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              Icon(
                                widget.actionIcon ?? Icons.chevron_right_rounded,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        RepaintBoundary(child: widget.child),
      ],
    );
  }
}
