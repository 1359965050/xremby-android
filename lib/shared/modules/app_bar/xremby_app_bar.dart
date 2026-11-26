import 'package:flutter/material.dart';

/// 一个全局通用的 AppBar 包装器，自动处理 Windows 桌面端的顶部偏移
class XrembyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const XrembyAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.backgroundColor = Colors.transparent,
    this.elevation = 0,
    this.centerTitle = true,
    this.automaticallyImplyLeading = true,
    this.toolbarHeight = 56.0,
    this.iconTheme,
    this.titleTextStyle,
    this.bottom,
  });

  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final Color backgroundColor;
  final double elevation;
  final bool centerTitle;
  final bool automaticallyImplyLeading;
  final double toolbarHeight;
  final IconThemeData? iconTheme;
  final TextStyle? titleTextStyle;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(
        toolbarHeight + (bottom?.preferredSize.height ?? 0.0),
      );

  @override
  Widget build(BuildContext context) => AppBar(
        title: title,
        leading: leading,
        actions: actions,
        backgroundColor: backgroundColor,
        elevation: elevation,
        centerTitle: centerTitle,
        automaticallyImplyLeading: automaticallyImplyLeading,
        toolbarHeight: toolbarHeight,
        iconTheme: iconTheme,
        titleTextStyle: titleTextStyle,
        bottom: bottom,
      );
}
