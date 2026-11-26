import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 一个全局通用的 SliverAppBar 包装器，自动处理 Windows 桌面端的顶部偏移
class XrembySliverAppBar extends StatelessWidget {
  const XrembySliverAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.backgroundColor,
    this.elevation,
    this.centerTitle = true,
    this.automaticallyImplyLeading = true,
    this.expandedHeight,
    this.flexibleSpace,
    this.pinned = false,
    this.floating = false,
    this.snap = false,
    this.stretch = false,
    this.onStretchTrigger,
    this.toolbarHeight = 56.0,
    this.leadingWidth,
    this.iconTheme,
    this.titleTextStyle,
  });

  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final double? elevation;
  final bool centerTitle;
  final bool automaticallyImplyLeading;
  final double? expandedHeight;
  final Widget? flexibleSpace;
  final bool pinned;
  final bool floating;
  final bool snap;
  final bool stretch;
  final AsyncCallback? onStretchTrigger;
  final double toolbarHeight;
  final double? leadingWidth;
  final IconThemeData? iconTheme;
  final TextStyle? titleTextStyle;

  @override
  Widget build(BuildContext context) => SliverAppBar(
        title: title,
        leading: leading,
        actions: actions,
        backgroundColor: backgroundColor ?? Colors.transparent,
        elevation: elevation ?? 0,
        centerTitle: centerTitle,
        automaticallyImplyLeading: automaticallyImplyLeading,
        expandedHeight: expandedHeight,
        flexibleSpace: flexibleSpace,
        pinned: pinned,
        floating: floating,
        snap: snap,
        stretch: stretch,
        onStretchTrigger: onStretchTrigger,
        toolbarHeight: toolbarHeight,
        iconTheme: iconTheme,
        titleTextStyle: titleTextStyle,
        leadingWidth: leadingWidth ?? (leading != null ? 72.0 : null),
      );
}
