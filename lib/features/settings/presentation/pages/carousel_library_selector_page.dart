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
import 'package:xremby/shared/modules/app_bar/xremby_app_bar.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class CarouselLibrarySelectorPage extends StatefulWidget {
  const CarouselLibrarySelectorPage({super.key, required this.delegate});

  final SettingsUIDelegate delegate;

  @override
  State<CarouselLibrarySelectorPage> createState() =>
      _CarouselLibrarySelectorPageState();
}

class _CarouselLibrarySelectorPageState
    extends State<CarouselLibrarySelectorPage> {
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
          // 仅展示支持获取内容的媒体库（如电影、剧集、混合内容），跳过纯音乐等无页面轮播图的类型
          _userViews = views.where((i) => i.collectionType != 'music').toList();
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
      case 'boxsets':
        return const Color(0xFF5856D6); // Purple
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;

    return Stack(
      children: [
        const Positioned.fill(child: AppBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const XrembyAppBar(title: Text('内容来源')),
          body: BlocBuilder<SettingsCubit, SettingsState>(
            bloc: locator<SettingsCubit>(),
            builder: (context, state) => SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        if (_isLoading) {
                          return const AppLoadingIndicator(showBackground: true);
                        }

                        if (_userViews.isEmpty) {
                          return Center(
                            child: Text(
                              '未找到受支持的媒体库',
                              style: TextStyle(
                                color: theme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                          );
                        }

                        return ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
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
                                  final isBlocked = state.disabledCarouselLibraries
                                      .contains(view.id);
                                  final isLast = index == _userViews.length - 1;

                                  return _buildIosTile(
                                    theme: theme,
                                    title: view.name,
                                    subtitle: isBlocked ? '不作为轮播内容' : '已参与轮播',
                                    icon: _getIconForType(view.collectionType),
                                    iconColor: _getIconColor(view.collectionType),
                                    value: !isBlocked,
                                    showDivider: !isLast,
                                    onChanged: (val) => widget.delegate.onCarouselLibraryToggled?.call(view.id),
                                  );
                                }),
                              ),
                            ),

                            const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text(
                                '关闭后，首页顶部的轮播图将不再显示该媒体库内的任何项目内容。设置在不同服务器间独立保存。',
                                style: TextStyle(color: Colors.grey, fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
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
