import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 服务器卡片组件
///
/// 展示服务器名称、地址、延迟等信息。
/// 右上角 ••• 按钮弹出操作菜单（编辑、删除）。
class ServerCard extends StatefulWidget {
  const ServerCard({
    super.key,
    required this.profile,
    required this.isActive,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onRemark,
    this.pingMs,
    this.isGridView = false,
  });

  final ServerProfile profile;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String) onRemark;
  final int? pingMs;
  final bool isGridView;

  @override
  State<ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<ServerCard> {
  bool _isPressed = false;
  final LayerLink _layerLink = LayerLink();

  void _showActionSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    final theme = locator<ThemeManager>().current;

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onEdit();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.edit_outlined, size: 20, color: theme.onSurface),
                const SizedBox(width: 8),
                Text('编辑', style: TextStyle(color: theme.onSurface)),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _showRemarkDialog(context);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sticky_note_2_outlined,
                    size: 20, color: theme.onSurface),
                const SizedBox(width: 8),
                Text('备注', style: TextStyle(color: theme.onSurface)),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete(context);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: CupertinoColors.destructiveRed,
                ),
                SizedBox(width: 8),
                Text('删除'),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('删除服务器'),
        content: Text('确定要删除「${widget.profile.name}」吗？\n此操作不可撤销。'),
        actions: [
          CupertinoDialogAction(
            child: const Text('取消'),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('删除'),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDelete();
            },
          ),
        ],
      ),
    );
  }

  void _showRemarkDialog(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final controller = TextEditingController(text: widget.profile.remark ?? '');

    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('备注服务器'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: '输入服务器备注...',
            style: TextStyle(color: theme.onSurface),
            cursorColor: theme.primary,
            autofocus: true,
            decoration: BoxDecoration(
              color: theme.surface.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('取消'),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('确认'),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onRemark(controller.text.trim());
            },
          ),
        ],
      ),
    );
  }

  String _formatLastUsed() {
    final now = DateTime.now();
    final diff = now.difference(widget.profile.lastUsed);

    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes}分钟前';
    if (diff.inDays < 1) return '${diff.inHours}小时前';
    if (diff.inDays < 30) return '${diff.inDays}天前';
    return '${widget.profile.lastUsed.month}月${widget.profile.lastUsed.day}日';
  }

  @override
  Widget build(BuildContext context) {
    Widget card;
    if (widget.isGridView) {
      card = _buildGridView(context);
    } else {
      card = _buildListView(context);
    }

    // [春式触感反馈] 移动端点击动效应统一包含在点击拦截器内部
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _isPressed ? 0.85 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: card,
        ),
      ),
    );
  }

  Widget _buildGridView(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final themeData = Theme.of(context);

    // 组合显示的内容
    final serverName = widget.profile.name.isNotEmpty
        ? widget.profile.name
        : widget.profile.userName;
    final pingStr = widget.pingMs != null ? '${widget.pingMs}ms' : '--ms';
    final pingColor = widget.pingMs != null
        ? _getPingColor(widget.pingMs!)
        : theme.onSurfaceVariant;
    final timeStr = _formatLastUsed();
    final statusText = timeStr;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: widget.isActive
            ? Border.all(
                color: theme.primary.withValues(alpha: 0.6),
                width: 2,
              )
            : null,
      ),
      child: GestureDetector(
        child: LiquidGlassContainer(
          borderRadius: BorderRadius.circular(16),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部栏
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo - 改回 Emby 图标
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF52B54B).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFF52B54B),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),

                  // 标题和“主线路”
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          serverName,
                          style: TextStyle(
                            color: themeData.colorScheme.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              '主线路',
                              style: TextStyle(
                                color: theme.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                                fontSize: 11,
                              ),
                            ),
                            if (widget.isActive) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 12,
                                color: theme.primary,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 更多操作按钮
                  GestureDetector(
                    onTap: () => _showActionSheet(context),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 4),
                      child: Icon(
                        Icons.more_horiz,
                        color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // 中间状态行: 45ms · 从未访问
              Row(
                children: [
                  Text(
                    pingStr,
                    style: TextStyle(
                      color: pingColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ' · $statusText',
                    style: TextStyle(
                      color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),

              if (widget.profile.remark != null && widget.profile.remark!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  widget.profile.remark!,
                  style: TextStyle(
                    color: theme.onSurfaceVariant.withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 8),

              // 底部媒体统计（仅占位，按照UI截图还原）
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.movie_filter_rounded,
                        size: 14,
                        color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.profile.movieCount?.toString() ?? '--',
                        style: TextStyle(
                          color: theme.onSurfaceVariant.withValues(alpha: 0.6),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.live_tv_rounded,
                        size: 14,
                        color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.profile.seriesCount?.toString() ?? '--',
                        style: TextStyle(
                          color: theme.onSurfaceVariant.withValues(alpha: 0.6),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListView(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final themeData = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: widget.isActive
            ? Border.all(
                color: theme.primary.withValues(alpha: 0.6),
                width: 2,
              )
            : null,
      ),
      child: GestureDetector(
        child: LiquidGlassContainer(
          borderRadius: BorderRadius.circular(16),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部：图标 + 名称 + ••• 按钮
              Row(
                children: [
                  // Logo - 改回 Emby 图标
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF52B54B).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFF52B54B),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // 名称 + 主线路
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.profile.name.isNotEmpty
                              ? widget.profile.name
                              : widget.profile.userName,
                          style: TextStyle(
                            color: themeData.colorScheme.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              '主线路',
                              style: TextStyle(
                                color: theme.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.isActive) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: theme.primary,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ••• 操作按钮
                  CompositedTransformTarget(
                    link: _layerLink,
                    child: GestureDetector(
                      onTap: () => _showActionSheet(context),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.more_horiz,
                          color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              if (widget.profile.remark != null && widget.profile.remark!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  widget.profile.remark!,
                  style: TextStyle(
                    color: theme.onSurfaceVariant.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 12),

              // 底部：延迟 + 资源 + 最后访问
              Row(
                children: [
                  // 1. 响应延迟 (Ping)
                  if (widget.pingMs != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _getPingColor(widget.pingMs!).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${widget.pingMs}ms',
                        style: TextStyle(
                          color: _getPingColor(widget.pingMs!),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                  const SizedBox(width: 12),

                  // 2. 媒体资源统计
                  Row(
                    children: [
                      Icon(
                        Icons.movie_filter_rounded,
                        size: 14,
                        color: theme.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.profile.movieCount?.toString() ?? '--',
                        style: TextStyle(
                          color: theme.onSurfaceVariant.withValues(alpha: 0.6),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.live_tv_rounded,
                        size: 14,
                        color: theme.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.profile.seriesCount?.toString() ?? '--',
                        style: TextStyle(
                          color: theme.onSurfaceVariant.withValues(alpha: 0.6),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // 3. 最后访问时间
                  Text(
                    _formatLastUsed(),
                    style: TextStyle(
                      color: theme.onSurfaceVariant.withValues(alpha: 0.4),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPingColor(int ms) {
    if (ms < 100) return const Color(0xFF4CAF50);
    if (ms < 300) return const Color(0xFFFFA726);
    return const Color(0xFFEF5350);
  }
}
