import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// iOS 风格设置行组件
///
/// 仿照 iOS 系统设置中的行样式：
/// - 左侧彩色圆角方块图标
/// - 中间标题
/// - 右侧可选附件 (文字 / 自定义 Widget / 箭头)
/// - 底部分隔线 (从图标右侧开始)
class IosSettingsTile extends StatefulWidget {
  const IosSettingsTile({
    super.key,
    required this.icon,
    required this.iconBackgroundColor,
    required this.title,
    required this.theme,
    this.subtitle,
    this.trailingText,
    this.trailingWidget,
    this.onTap,
    this.onLongPress,
    this.onTapWithContext,
    this.onLongPressWithContext,
    this.showDivider = true,
    this.isSelected = false,
  });

  final IconData icon;
  final Color iconBackgroundColor;
  final String title;
  final String? subtitle;
  final AppTheme theme;
  final String? trailingText;
  final Widget? trailingWidget;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final void Function(BuildContext context)? onTapWithContext;
  final void Function(BuildContext context)? onLongPressWithContext;
  final bool showDivider;
  final bool isSelected;

  @override
  State<IosSettingsTile> createState() => _IosSettingsTileState();
}

class _IosSettingsTileState extends State<IosSettingsTile> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    // 选中态颜色: 主色调的极浅透明版
    final selectedBgColor = widget.theme.primary.withValues(alpha: 0.15);
    // 悬停态颜色: 表面色加深/减淡
    final hoverBgColor = widget.theme.onSurface.withValues(alpha: 0.05);

    final bool isClickable = widget.onTap != null ||
        widget.onLongPress != null ||
        widget.onTapWithContext != null ||
        widget.onLongPressWithContext != null;

    // 基础内容布局
    final Widget tileContent = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: widget.isSelected
            ? selectedBgColor
            : (_isHovered && isClickable ? hoverBgColor : Colors.transparent),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // iOS 风格圆角方块图标
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: widget.iconBackgroundColor,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: [
                      if (widget.isSelected)
                        BoxShadow(
                          color: widget.iconBackgroundColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                    ],
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.theme.onPrimary,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 14),
                // 标题与副标题
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          color: widget.isSelected
                              ? widget.theme.primary
                              : widget.theme.onSurface,
                          fontSize: 15,
                          fontWeight:
                              widget.isSelected ? FontWeight.w600 : FontWeight.w400,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle!,
                          style: TextStyle(
                            color: widget.theme.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // 右侧附件
                if (widget.trailingText != null)
                  Text(
                    widget.trailingText!,
                    style: TextStyle(
                      color: widget.theme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                if (widget.trailingWidget != null) widget.trailingWidget!,
                if (widget.onTap != null && widget.trailingWidget == null) ...[
                  if (widget.trailingText != null) const SizedBox(width: 4),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 14,
                    color: widget.theme.onSurfaceVariant
                        .withValues(alpha: widget.isSelected ? 0.8 : 0.4),
                  ),
                ],
              ],
            ),
          ),
          if (widget.showDivider && !widget.isSelected)
            Padding(
              padding: const EdgeInsets.only(left: 60),
              child: Divider(
                height: 0.5,
                thickness: 0.5,
                color: widget.theme.onSurface.withValues(alpha: 0.05),
              ),
            ),
        ],
      ),
    );

    // 如果不可点击且未选中，不显示悬停效果（除非是纯显示）
    final Widget wrappedContent = MouseRegion(
      cursor: isClickable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (isClickable) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (isClickable) setState(() => _isHovered = false);
      },
      child: isClickable
          ? GestureDetector(
              onTapDown: (_) => setState(() => _isPressed = true),
              onTapUp: (_) => setState(() => _isPressed = false),
              onTapCancel: () => setState(() => _isPressed = false),
              onTap: () {
                widget.onTap?.call();
                widget.onTapWithContext?.call(context);
              },
              onLongPress: () {
                widget.onLongPress?.call();
                widget.onLongPressWithContext?.call(context);
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedScale(
                scale: _isPressed ? 0.98 : 1.0,
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _isPressed ? 0.85 : 1.0,
                  duration: const Duration(milliseconds: 100),
                  child: tileContent,
                ),
              ),
            )
          : tileContent,
    );

    return wrappedContent;
  }
}
