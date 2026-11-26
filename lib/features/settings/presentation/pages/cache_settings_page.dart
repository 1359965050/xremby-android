import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_app_bar.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/ui/kit/ios_settings_tile.dart';

class CacheSettingsPage extends StatelessWidget {
  const CacheSettingsPage({
    super.key,
    required this.delegate,
    this.isEmbedded = false,
  });

  final SettingsUIDelegate delegate;
  final bool isEmbedded;

  @override
  Widget build(BuildContext context) {
    final theme = delegate.theme;

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final content = ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isEmbedded ? 0 : 8,
            vertical: 20,
          ),
          children: [
            // 概览
            _buildSectionTitle('当前占用', theme),
            _buildCard(
              theme: theme,
              children: [
                IosSettingsTile(
                  icon: Icons.pie_chart_rounded,
                  iconBackgroundColor: const Color(0xFF5856D6),
                  title: '总计已用',
                  trailingText: state.cacheSizeStr,
                  theme: theme,
                ),
                IosSettingsTile(
                  icon: Icons.image_outlined,
                  iconBackgroundColor: const Color(0xFF32ADE6),
                  title: '图片缓存',
                  subtitle: '海报、背景及角色头像',
                  trailingText: state.imageCacheSizeStr,
                  theme: theme,
                  onTap: () => _showClearConfirm(
                    context,
                    theme,
                    'Images',
                    '确定要清理所有图片缓存吗？',
                  ),
                ),
                IosSettingsTile(
                  icon: Icons.storage_rounded,
                  iconBackgroundColor: const Color(0xFFFF9500),
                  title: '数据库',
                  subtitle: '媒体库元数据及搜索历史',
                  trailingText: state.databaseSizeStr,
                  theme: theme,
                  onTap: () => _showClearConfirm(
                    context,
                    theme,
                    'Database',
                    '确定要清理本地元数据缓存吗？',
                  ),
                ),
                IosSettingsTile(
                  icon: Icons.article_outlined,
                  iconBackgroundColor: const Color(0xFF8E8E93),
                  title: '运行日志',
                  subtitle: '调试及错误日志记录',
                  trailingText: state.logSizeStr,
                  theme: theme,
                  trailingWidget: IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: theme.error,
                      size: 20,
                    ),
                    onPressed: () => _showClearConfirm(
                      context,
                      theme,
                      'Logs',
                      '确定要清理日志文件吗？',
                    ),
                  ),
                  showDivider: false,
                ),
              ],
            ),

            const SizedBox(height: 24),
            _buildSectionTitle('自动管理', theme),
            _buildCard(
              theme: theme,
              children: [
                IosSettingsTile(
                  icon: Icons.cleaning_services_rounded,
                  iconBackgroundColor: const Color(0xFF34C759),
                  title: '自动清理',
                  subtitle: '启动时自动清理 7 天前的历史缓存',
                  theme: theme,
                  trailingWidget: CupertinoSwitch(
                    value: state.autoCleanCache,
                    activeTrackColor: theme.primary,
                    onChanged: (val) =>
                        delegate.onAutoCleanCacheToggled?.call(val),
                  ),
                ),
                IosSettingsTile(
                  icon: Icons.disc_full_rounded,
                  iconBackgroundColor: const Color(0xFFFF2D55),
                  title: '缓存上限',
                  subtitle: '达到上限后将按照时间顺序自动淘汰',
                  trailingText: state.maxCacheSizeMb >= 1024
                      ? '${(state.maxCacheSizeMb / 1024).toStringAsFixed(1)} GB'
                      : '${state.maxCacheSizeMb} MB',
                  theme: theme,
                  onTapWithContext: (ctx) => _showMaxCachePicker(ctx, theme, state.maxCacheSizeMb),
                  showDivider: false,
                ),
              ],
            ),

            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '清理缓存不会影响您的账号信息及播放列表，但可能会导致下次打开页面时图片加载稍慢。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        );

        if (isEmbedded) return content;

        return Stack(
          children: [
            const Positioned.fill(child: AppBackground()),
            Scaffold(
              backgroundColor: Colors.transparent,
              appBar: const XrembyAppBar(title: Text('缓存设置')),
              body: content,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, AppTheme theme) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
    child: Text(
      title.toUpperCase(),
      style: TextStyle(
        color: theme.onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),
  );

  Widget _buildCard({
    required AppTheme theme,
    required List<Widget> children,
  }) => DecoratedBox(
    decoration: BoxDecoration(
      color: theme.surface.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Column(children: children),
    ),
  );

  void _showMaxCachePicker(BuildContext context, AppTheme theme, int currentMaxCacheSize) {
    const options = [256, 512, 1024, 2048, 5120, 10240];

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        final actionWidgets = options.map((v) {
          final isSelected = v == currentMaxCacheSize;
          final label = v >= 1024 ? '${v ~/ 1024} GB' : '$v MB';

          return CupertinoActionSheetAction(
            onPressed: () {
              delegate.onMaxCacheSizeChanged(v);
              Navigator.pop(ctx);
            },
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? theme.primary : theme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }).toList();

        return CupertinoActionSheet(
          title: const Text('选择缓存上限'),
          message: const Text('超过此限制时将自动清理旧数据'),
          actions: [
            SizedBox(
              height: 236,
              child: ListView(
                padding: EdgeInsets.zero,
                physics: const BouncingScrollPhysics(),
                children: actionWidgets,
              ),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
        );
      },
    );
  }

  void _showClearConfirm(
    BuildContext context,
    AppTheme theme,
    String category,
    String message,
  ) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('清理$category'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('取消'),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              delegate.onClearCacheCategory(category);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$category已清理'),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: const Text('清理'),
          ),
        ],
      ),
    );
  }
}
