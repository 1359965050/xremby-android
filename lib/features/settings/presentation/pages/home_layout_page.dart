import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/home_component.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/modules/app_bar/xremby_header.dart';

class HomeLayoutPage extends StatelessWidget {
  const HomeLayoutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeData = Theme.of(context);

    return BlocBuilder<SettingsCubit, SettingsState>(
      bloc: locator<SettingsCubit>(),
      builder: (context, state) => Stack(
        children: [
          const Positioned.fill(
            child: AppBackground(),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Column(
                children: [
                  XrembyHeader(
                    title: '主页布局',
                    actions: [
                      StreamBuilder<List<EmbyItem>>(
                        stream: locator.embyRepository.getUserViewsStream(),
                        builder: (context, snapshot) => CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '重置',
                            style: TextStyle(
                              color: themeData.colorScheme.primary,
                            ),
                          ),
                          onPressed: () {
                            if (snapshot.hasData) {
                              HapticFeedback.heavyImpact();
                              locator.homeLayoutService.reset(snapshot.data!);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: locator.homeLayoutService,
                      builder: (context, _) {
                        // 仅显示“最新内容”类型的组件，过滤掉固定在前三位的版块
                        final displayComponents = locator
                            .homeLayoutService
                            .components
                            .where((c) => c.type == HomeComponentType.latest)
                            .toList();

                        return ReorderableListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          physics: const BouncingScrollPhysics(),
                          buildDefaultDragHandles: false, // 禁用默认的蓝色拖拽手柄
                          itemCount: displayComponents.length,
                          onReorder: (oldIndex, newIndex) {
                            HapticFeedback.lightImpact();
                            // 映射回全局索引：前三个是固定组件，所以全局索引 = 当前显示索引 + 3
                            locator.homeLayoutService.reorder(
                              oldIndex + 3,
                              newIndex + 3,
                            );
                          },
                          proxyDecorator: (child, index, animation) =>
                              AnimatedBuilder(
                                animation: animation,
                                builder: (context, child) => Material(
                                  color: Colors.transparent,
                                  child: Transform.scale(
                                    scale: 1.02,
                                    child: child,
                                  ),
                                ),
                                child: child,
                              ),
                          itemBuilder: (context, index) {
                            final comp = displayComponents[index];
                            return Padding(
                              key: ValueKey(comp.id),
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _SpringyItem(
                                child: _buildReorderableItem(
                                  context,
                                  comp,
                                  themeData,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReorderableItem(
    BuildContext context,
    HomeComponent comp,
    ThemeData theme,
  ) => LiquidGlassContainer(
    height: 72,
    child: Center(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            _getIconForType(comp.type),
            color: theme.colorScheme.primary,
            size: 20,
          ),
        ),
        title: Text(
          comp.title,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: ReorderableDragStartListener(
          index:
              locator.homeLayoutService.components.indexOf(comp) -
              3, // 修正拖拽区域的本地索引
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              Icons.drag_indicator_rounded,
              color: Colors.white.withValues(alpha: 0.2), // 消除蓝色，改用中性灰
              size: 22,
            ),
          ),
        ),
        subtitle: Text(
          _getSubtitleForType(comp.type),
          style: TextStyle(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
      ),
    ),
  );

  IconData _getIconForType(HomeComponentType type) {
    switch (type) {
      case HomeComponentType.resume:
        return Icons.play_arrow_rounded;
      case HomeComponentType.latest:
        return Icons.new_releases_rounded;
      case HomeComponentType.library:
        return Icons.folder_rounded;
      case HomeComponentType.carousel:
        return Icons.view_carousel_rounded;
    }
  }

  String _getSubtitleForType(HomeComponentType type) {
    switch (type) {
      case HomeComponentType.resume:
        return '显示最近未看完的视频';
      case HomeComponentType.latest:
        return '各媒体库最新入库的内容';
      case HomeComponentType.library:
        return '各个媒体库的入口列表';
      case HomeComponentType.carousel:
        return '顶部的精选内容展示';
    }
  }
}

class _SpringyItem extends StatefulWidget {
  const _SpringyItem({required this.child});
  final Widget child;

  @override
  State<_SpringyItem> createState() => _SpringyItemState();
}

class _SpringyItemState extends State<_SpringyItem> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _isPressed = true),
    onPointerUp: (_) => setState(() => _isPressed = false),
    onPointerCancel: (_) => setState(() => _isPressed = false),
    child: AnimatedScale(
      scale: _isPressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: _isPressed ? 0.85 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    ),
  );
}
