import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_app_bar.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/shared/ui/kit/app_switch.dart';
import 'package:xremby/shared/ui/kit/ios_settings_tile.dart';

class GeneralSettingsPage extends StatelessWidget {
  const GeneralSettingsPage({
    super.key,
    required this.delegate,
    this.isEmbedded = false,
  });

  final SettingsUIDelegate delegate;
  final bool isEmbedded;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;
          return BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, state) {
              final content = Column(
                children: [
                  Expanded(
                    child: RepaintBoundary(
                      child: ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.symmetric(
                          horizontal: isEmbedded ? 0 : 8,
                        ),
                        children: [
                        if (delegate.isMobile) ...[
                          _buildSectionTitle('界面显示', theme),
                          _buildCard(
                            theme: theme,
                            children: [
                              IosSettingsTile(
                                icon: Icons.history_rounded,
                                iconBackgroundColor: const Color(0xFFFF9500),
                                title: '隐藏记录板块',
                                subtitle: '开启后将从导航栏和首页中隐藏记录内容',
                                theme: theme,
                                trailingWidget: AppSwitch(
                                  value: state.isHistorySectionHidden,
                                  onChanged: delegate.onHistorySectionToggled,
                                ),
                              ),

                              IosSettingsTile(
                                icon: Icons.label_off_rounded,
                                iconBackgroundColor: const Color(0xFFFF2D55),
                                title: '隐藏集数标签',
                                subtitle: '启动后所有资源卡片的集数标签都不再显示',
                                theme: theme,
                                trailingWidget: AppSwitch(
                                  value: state.isEpisodeCountHidden,
                                  onChanged: delegate.onEpisodeCountToggled,
                                ),
                              ),
                              IosSettingsTile(
                                icon: Icons.star_outline_rounded,
                                iconBackgroundColor: const Color(0xFFFFCC00),
                                title: '隐藏封面评分',
                                subtitle: '开启后首页和媒体库的封面不再显示评分',
                                theme: theme,
                                showDivider: false,
                                trailingWidget: AppSwitch(
                                  value: state.isRatingHidden,
                                  onChanged: delegate.onRatingToggled,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        _buildSectionTitle('性能与呈现', theme),
                        _buildCard(
                          theme: theme,
                          children: [
                            IosSettingsTile(
                              icon: Icons.speed_rounded,
                              iconBackgroundColor: const Color(0xFF32D74B),
                              title: 'UI 性能模式',
                              subtitle: '开启后将禁用主界面毛玻璃及动效以提升流畅度',
                              theme: theme,
                              trailingText: switch (state.uiPerformanceMode) {
                                UiPerformanceMode.high => '高画质 (全特效)',
                                UiPerformanceMode.balanced => '动态平衡',
                                UiPerformanceMode.extremePerformance => '低功耗 (流畅)',
                              },
                              showDivider: false,
                              onTapWithContext: (ctx) =>
                                  _showPerformanceModePicker(
                                ctx,
                                delegate,
                                state.uiPerformanceMode,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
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
                    appBar: const XrembyAppBar(title: Text('通用')),
                    body: content,
                  ),
                ],
              );
            },
          );
        },
      );

  Widget _buildSectionTitle(String title, AppTheme theme) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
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
  }) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: theme.surface.withValues(alpha: 0.8),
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
          child: Column(children: children),
        ),
      );

  void _showPerformanceModePicker(
    BuildContext targetContext,
    SettingsUIDelegate delegate,
    UiPerformanceMode currentMode,
  ) {
    _showCompactPicker<UiPerformanceMode>(
      context: targetContext,
      title: 'UI 性能模式',
      current: currentMode,
      options: UiPerformanceMode.values,
      labelBuilder: _getPerformanceModeLabel,
      onSelected: (v) => delegate.onUiPerformanceModeChanged?.call(v),
      theme: delegate.theme,
    );
  }

  void _showCompactPicker<T>({
    required BuildContext context,
    required String title,
    required T current,
    required List<T> options,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelected,
    required AppTheme theme,
    String? Function(T)? subtitleBuilder,
  }) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final screenWidth = MediaQuery.of(context).size.width;

    showMenu<T>(
      context: context,
      useRootNavigator: true,
      elevation: 12,
      constraints: const BoxConstraints(
        maxHeight: 180,
        maxWidth: 200,
      ),
      color: theme.surface.withValues(alpha: 0.95),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      position: RelativeRect.fromLTRB(
        screenWidth - 16,
        offset.dy + size.height / 2,
        16,
        0,
      ),
      items: [
        ...options.map((v) {
          final isSelected = v == current;
          final subtitle = subtitleBuilder?.call(v);

          return PopupMenuItem<T>(
            value: v,
            onTap: () => onSelected(v),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        labelBuilder(v),
                        style: TextStyle(
                          color: isSelected ? theme.primary : theme.onSurface,
                          fontSize: 15,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w400,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: theme.primary,
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  String _getPerformanceModeLabel(UiPerformanceMode mode) => switch (mode) {
        UiPerformanceMode.high => '高画质 (全特效)',
        UiPerformanceMode.balanced => '动态平衡',
        UiPerformanceMode.extremePerformance => '低功耗 (流畅)',
      };
}
