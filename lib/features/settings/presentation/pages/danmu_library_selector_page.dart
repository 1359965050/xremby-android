import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';
import 'package:xremby/shared/modules/app_bar/xremby_header.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class DanmuLibrarySelectorPage extends StatefulWidget {
  const DanmuLibrarySelectorPage({
    super.key,
    this.isEmbedded = false,
    required this.delegate,
  });

  final bool isEmbedded;
  final SettingsUIDelegate delegate;

  @override
  State<DanmuLibrarySelectorPage> createState() =>
      _DanmuLibrarySelectorPageState();
}

class _DanmuLibrarySelectorPageState extends State<DanmuLibrarySelectorPage> {
  List<EmbyItem> _userViews = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final views = await locator.embyRepository.getUserViews();
      if (mounted) {
        setState(() {
          _userViews = views;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  IconData _getIconForType(String? collectionType) {
    switch (collectionType) {
      case 'movies':
        return Icons.movie_outlined;
      case 'tvshows':
        return Icons.tv_rounded;
      case 'music':
        return Icons.music_note_rounded;
      case 'boxsets':
        return Icons.auto_awesome_motion_rounded;
      default:
        return Icons.folder_open_rounded;
    }
  }

  Color _getIconColor(String? collectionType) {
    switch (collectionType) {
      case 'movies':
        return const Color(0xFFFF9500); // Orange
      case 'tvshows':
        return const Color(0xFF34C759); // Green
      case 'music':
        return const Color(0xFFFF2D55); // Pink
      case 'boxsets':
        return const Color(0xFF5856D6); // Purple
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;

    final content = BlocBuilder<SettingsCubit, SettingsState>(
      bloc: locator<SettingsCubit>(),
      builder: (context, state) {
        if (_isLoading) {
          return const AppLoadingIndicator(showBackground: true);
        }

        if (_userViews.isEmpty) {
          return Center(
            child: Text(
              '未找到媒体库',
              style: TextStyle(
                color: theme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          );
        }

        return ListView(
          padding: EdgeInsets.symmetric(horizontal: widget.isEmbedded ? 0 : 16),
          children: [
            // 服务器提示提示
            Padding(
              padding: const EdgeInsets.only(
                left: 4,
                bottom: 8,
                top: 8,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.dns_rounded,
                    size: 14,
                    color: theme.onSurface.withValues(alpha: 0.4),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '当前服务器: ${locator<ServerManager>().activeServer?.name ?? '未知'}',
                    style: TextStyle(
                      color: theme.onSurface.withValues(alpha: 0.4),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.onSurface.withValues(alpha: 0.05),
                ),
              ),
              child: Column(
                children: List.generate(_userViews.length, (index) {
                  final view = _userViews[index];
                  final isBlocked = state.disabledDanmuLibraries
                      .contains(view.id);
                  final isLast = index == _userViews.length - 1;

                  return _buildIosTile(
                    theme: theme,
                    title: view.name,
                    subtitle: isBlocked ? '已禁用弹幕' : '弹幕已开启',
                    icon: _getIconForType(view.collectionType),
                    iconColor: _getIconColor(view.collectionType),
                    value: !isBlocked,
                    showDivider: !isLast,
                    onChanged: (val) => widget.delegate.onDanmuLibraryToggled?.call(view.id),
                  );
                }),
              ),
            ),

            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                '开启后，在播放该媒体库下的视频时将自动屏蔽弹幕。屏蔽设置在不同服务器间相互独立。',
                style: TextStyle(color: Colors.grey, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        );
      },
    );

    if (widget.isEmbedded) return content;

    return Stack(
      children: [
        const Positioned.fill(child: AppBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: BlocBuilder<SettingsCubit, SettingsState>(
            bloc: locator<SettingsCubit>(),
            builder: (context, state) => SafeArea(
              child: Column(
                children: [
                  const XrembyHeader(title: '选择性弹幕'),
                  Expanded(child: content),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIosTile({
    required AppTheme theme,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool value,
    required bool showDivider,
    required ValueChanged<bool> onChanged,
  }) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: theme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: theme.onSurface.withValues(alpha: 0.4),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoSwitch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: const Color(0xFF34C759),
            ),
          ],
        ),
      ),
      if (showDivider)
        Divider(
          height: 1,
          indent: 60,
          endIndent: 0,
          color: theme.onSurface.withValues(alpha: 0.05),
        ),
    ],
  );
}
