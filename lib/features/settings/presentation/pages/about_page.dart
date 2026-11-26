import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/update_service.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_app_bar.dart';
import 'package:xremby/shared/ui/kit/ios_settings_tile.dart';
import 'package:xremby/shared/utils/logger.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    required this.delegate,
    this.isEmbedded = false,
  });

  final SettingsUIDelegate delegate;
  final bool isEmbedded;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) setState(() => _appVersion = info.version);
  }

  Future<void> _handleExportLog(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('正在准备导出日志...'),
        duration: Duration(seconds: 1),
      ),
    );

    try {
      final path = await LogService().exportConsoleLog();
      if (!context.mounted) return;

      if (path == 'no_data') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('本地无可用日志'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('日志已成功导出至: $path'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('导出失败: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showUpdateMirrorPicker(BuildContext context) async {
    final changed = await locator<UpdateService>().showMirrorPicker(context);
    if (changed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.delegate.theme;
    final l10n = AppLocalizations.of(context)!;
    final updateService = locator.isRegistered<UpdateService>()
        ? locator<UpdateService>()
        : null;
    final mirrorLabel = updateService != null
        ? updateService.mirrorDisplayName(updateService.preferredMirrorId, l10n)
        : l10n.updateMirrorAuto;

    final mainContent = RepaintBoundary(
      child: ListView(
        key: const ValueKey('about_main_list'),
        physics: const BouncingScrollPhysics(),
        children: [
        SizedBox(height: widget.isEmbedded ? 0 : 40),
        // 头部：图标 + 名称 + 版本
        Center(
          child: Column(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/icon.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: theme.primary,
                      child: const Icon(
                        Icons.movie_rounded,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Xremby',
                style: TextStyle(
                  color: theme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'v$_appVersion',
                style: TextStyle(
                  color: theme.onSurface.withValues(alpha: 0.7),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),

        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.isEmbedded ? 0 : 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.isEmbedded
                  ? theme.surface.withValues(alpha: 0.8)
                  : theme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Column(
                children: [
                  IosSettingsTile(
                    icon: Icons.code_rounded,
                    iconBackgroundColor: const Color(0xFF5856D6),
                    title: l10n.aboutDeveloper,
                    theme: theme,
                    trailingText: '闲人',
                  ),
                  IosSettingsTile(
                    icon: Icons.share_rounded,
                    iconBackgroundColor: const Color(0xFFFF9500),
                    title: l10n.aboutExportLog,
                    theme: theme,
                    onTap: () => _handleExportLog(context),
                  ),
                  IosSettingsTile(
                    icon: Icons.cloud_download_rounded,
                    iconBackgroundColor: const Color(0xFF007AFF),
                    title: l10n.updateMirrorSettingTitle,
                    theme: theme,
                    trailingText: mirrorLabel,
                    onTap: updateService != null
                        ? () => _showUpdateMirrorPicker(context)
                        : null,
                  ),
                  IosSettingsTile(
                    icon: Icons.sync_rounded,
                    iconBackgroundColor: const Color(0xFF34C759),
                    title: l10n.aboutCheckUpdate,
                    theme: theme,
                    onTap: widget.delegate.onCheckUpdateClicked,
                    showDivider: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),);

    final content = mainContent;

    if (widget.isEmbedded) return content;

    return Stack(
      children: [
        const Positioned.fill(child: AppBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: XrembyAppBar(title: Text(l10n.aboutTitle)),
          body: content,
        ),
      ],
    );
  }
}
