import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 精致的服务器操作菜单 (小窗口样式)
class ServerActionMenu extends StatelessWidget {
  const ServerActionMenu({
    super.key,
    required this.onEdit,
    required this.onRemark,
    required this.onDelete,
    this.link,
  });

  final VoidCallback onEdit;
  final VoidCallback onRemark;
  final VoidCallback onDelete;
  final LayerLink? link;

  @override
  Widget build(BuildContext context) {
    final menu = Container(
      width: 120,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildActionItem(
            icon: CupertinoIcons.pencil,
            label: '编辑服务器',
            onTap: onEdit,
          ),
          _buildActionItem(
            icon: CupertinoIcons.doc_text,
            label: '添加备注',
            onTap: onRemark,
          ),
          const Divider(height: 1, color: Colors.white10, indent: 12, endIndent: 12),
          _buildActionItem(
            icon: CupertinoIcons.trash,
            label: '删除服务器',
            isDestructive: true,
            onTap: onDelete,
          ),
        ],
      ),
    );

    if (link == null) return Center(child: menu);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(color: Colors.transparent),
          ),
        ),
        CompositedTransformFollower(
          link: link!,
          showWhenUnlinked: false,
          followerAnchor: Alignment.topRight,
          targetAnchor: Alignment.bottomRight,
          offset: const Offset(0, 8),
          child: menu,
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) => Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isDestructive ? CupertinoColors.systemRed : Colors.white70,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isDestructive ? CupertinoColors.systemRed : Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
}

/// 弹出菜单的方法
void showServerActionMenu({
  required BuildContext context,
  required LayerLink link,
  required VoidCallback onEdit,
  required VoidCallback onRemark,
  required VoidCallback onDelete,
}) => Navigator.of(context, rootNavigator: true).push(
    RawDialogRoute<void>(
      barrierLabel: 'Close',
      barrierColor: Colors.transparent, // 已经有了透明点击层
      pageBuilder: (ctx, anim1, anim2) => ServerActionMenu(
        link: link,
        onEdit: () {
          Navigator.pop(ctx);
          onEdit();
        },
        onRemark: () {
          Navigator.pop(ctx);
          onRemark();
        },
        onDelete: () {
          Navigator.pop(ctx);
          onDelete();
        },
      ),
      transitionBuilder: (ctx, anim1, anim2, child) => FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      ),
    ),
  );
