import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/player/logic/managers/danmu_manager.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class MobilePlayerDanmuPanel extends StatelessWidget {
  const MobilePlayerDanmuPanel({
    super.key,
    this.onDanmuSettings,
    this.onDanmuSearch,
    this.danmuBtnLink,
  });
  final VoidCallback? onDanmuSettings;
  final VoidCallback? onDanmuSearch;
  final LayerLink? danmuBtnLink;

  @override
  Widget build(BuildContext context) {
    final danmuManager = context.watch<DanmuManager>();
    final theme = locator<ThemeManager>().current;

    final panel = Material(
      color: Colors.transparent,
      child: MobileIOSBlurContainer(
        width: 160, // 缩小至 160 (原 196)
        sigma: 15,
        backgroundColor: Colors.black.withValues(alpha: 0.1),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 0.5,
        ),
        padding: const EdgeInsets.symmetric(vertical: 4),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 第一行：启用弹幕
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const Text(
                    '启用弹幕',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Transform.scale(
                    scale: 0.8,
                    child: CupertinoSwitch(
                      value: danmuManager.isUserEnabled,
                      activeTrackColor: theme.primary,
                      onChanged: danmuManager.toggle,
                    ),
                  ),
                ],
              ),
            ),
            
            const Divider(color: Colors.white10, height: 1, indent: 16, endIndent: 16),

            // 第二行：匹配信息
            _buildMatchInfo(context, danmuManager, theme),

            const Divider(color: Colors.white10, height: 1, indent: 16, endIndent: 16),

            // 第三行：显示设置
            _buildSettingItem(
              context,
              title: '显示设置',
              onTap: () {
                Navigator.pop(context); // 关闭当前面板
                onDanmuSettings?.call();
              },
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        // 1. 全屏透明背景：点击关闭当前面板
        GestureDetector(
          onTap: () => Navigator.pop(context),
          behavior: HitTestBehavior.opaque,
          child: Container(color: Colors.transparent),
        ),

        // 2. 面板主体
        if (danmuBtnLink != null)
          CompositedTransformFollower(
            link: danmuBtnLink!,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.topRight,
            offset: const Offset(0, 8), // 垂直间距，向右对齐
            child: panel,
          )
        else
          Align(
            alignment: const Alignment(0.48, -0.72), // 位于“弹”图标下方 (回退逻辑)
            child: panel,
          ),
      ],
    );
  }


  Widget _buildMatchInfo(BuildContext context, DanmuManager manager, AppTheme theme) {
    final result = manager.lastMatchResult;
    final isMatched = result != null;

    return InkWell(
      onTap: () {
        Navigator.pop(context); // 关闭当前面板
        onDanmuSearch?.call();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isMatched ? (result.animeTitle ?? '已匹配') : '未匹配',
                    style: TextStyle(
                      color: isMatched ? Colors.white : Colors.white54,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  CupertinoIcons.chevron_right,
                  color: Colors.white24,
                  size: 14,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (isMatched) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (manager.selectedSource != null)
                    _buildProviderTag(manager.selectedSource!.name),
                  ...result.sources.map(_buildSourceTag),
                  _buildCountTag('${result.count} 条弹幕'),
                ],
              ),
            ] else
              const Text(
                '点击搜索弹幕',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderTag(String name) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF007AFF).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
              color: const Color(0xFF007AFF).withValues(alpha: 0.3), width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.cloud,
                color: Color(0xFF007AFF), size: 10),
            const SizedBox(width: 4),
            Text(
              name,
              style: const TextStyle(
                color: Color(0xFF007AFF),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  Widget _buildSourceTag(String source) {
    final name = source.toUpperCase();
    Color color = Colors.white24;
    
    if (name.contains('BILI')) color = Colors.pinkAccent.withValues(alpha: 0.4);
    if (name.contains('AC')) color = Colors.orangeAccent.withValues(alpha: 0.4);
    if (name.contains('M_')) color = Colors.blueAccent.withValues(alpha: 0.4);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 0.5),
      ),
      child: Text(
        name,
        style: TextStyle(
          color: color.withValues(alpha: 0.9),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildCountTag(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

  Widget _buildSettingItem(
    BuildContext context, {
    required String title,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              const Icon(
                CupertinoIcons.chevron_right,
                color: Colors.white24,
                size: 14,
              ),
            ],
          ),
        ),
      );
}
