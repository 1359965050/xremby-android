import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/modules/app_bar/xremby_window_padding.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 一个全局通用的 iOS 风格大标题 Header 组件
/// 统一了全应用界面的标题字号、位置 (左对齐) 以及 Windows 端偏移
class XrembyHeader extends StatelessWidget {
  const XrembyHeader({
    super.key,
    required this.title,
    this.showBackButton = true,
    this.onBackTap,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
  });

  /// 界面标题内容
  final String title;

  /// 是否显示返回按钮
  final bool showBackButton;

  /// 自定义返回按钮点击回调，默认为 Navigator.pop
  final VoidCallback? onBackTap;

  /// 右侧操作按钮列表
  final List<Widget>? actions;

  /// 整体内边距
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    
    return XrembyWindowPadding(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (showBackButton) ...[
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    onPressed: onBackTap ?? () => Navigator.maybePop(context),
                    child: Icon(
                      CupertinoIcons.back,
                      color: Theme.of(context).primaryColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.largeTitleStyle,
                  ),
                ),
                if (actions != null) ...[
                  const SizedBox(width: 8),
                  ...actions!,
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
