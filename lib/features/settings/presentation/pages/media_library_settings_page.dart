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

class MediaLibrarySettingsPage extends StatelessWidget {
  const MediaLibrarySettingsPage({super.key, required this.delegate});

  final SettingsUIDelegate delegate;

  @override
  Widget build(BuildContext context) {
    final theme = delegate.theme;

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: const XrembyAppBar(title: Text('媒体库设置')),
            body: SafeArea(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
              _buildCard(
                theme: theme,
                children: [
                  IosSettingsTile(
                    icon: Icons.view_carousel_rounded,
                    iconBackgroundColor: const Color(0xFF5856D6),
                    title: '显示轮播图',
                    subtitle: '在首页顶部展示精选内容的轮播图',
                    trailingWidget: CupertinoSwitch(
                      value: state.isCarouselEnabled,
                      onChanged: delegate.onCarouselToggled,
                    ),
                    theme: theme,
                  ),
                  if (state.isCarouselEnabled)
                    IosSettingsTile(
                      icon: Icons.format_list_numbered_rounded,
                      iconBackgroundColor: const Color(0xFF007AFF),
                      title: '轮播数量',
                      subtitle: '设定首页轮播图展示的项目数',
                      trailingText: '${state.carouselItemCount}',
                      theme: theme,
                      onTapWithContext: (ctx) => _showCarouselCountPicker(
                        ctx,
                        delegate,
                        state.carouselItemCount,
                      ),
                    ),
                  if (state.isCarouselEnabled)
                    IosSettingsTile(
                      icon: Icons.folder_special_rounded,
                      iconBackgroundColor: const Color(0xFFFF9500),
                      title: '内容来源',
                      subtitle: '选择允许参与首页轮播的媒体库',
                      theme: theme,
                      onTap: delegate.onCarouselLibrarySelected,
                      showDivider: false,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  ),
);
}

  Widget _buildCard({
    required AppTheme theme,
    required List<Widget> children,
  }) => Container(
    margin: const EdgeInsets.only(top: 24),
    decoration: theme.cardDecoration.copyWith(
      borderRadius: BorderRadius.circular(12),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );

  void _showCarouselCountPicker(
    BuildContext targetContext,
    SettingsUIDelegate delegate,
    int currentCount,
  ) {
    const options = [4, 5, 6, 7, 8];
    final theme = delegate.theme;
    final context = targetContext;

    int tempCount = currentCount;
    final initialIndex = options
        .indexOf(currentCount)
        .clamp(0, options.length - 1);

    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Material(
        color: Colors.transparent,
        child: Container(
          height: 280,
          padding: const EdgeInsets.only(top: 6.0),
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          color: theme.surface,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: theme.onSurface.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          '取消',
                          style: TextStyle(color: theme.onSurfaceVariant),
                        ),
                      ),
                      Text(
                        '选择轮播数量',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: theme.onSurface,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          delegate.onCarouselItemCountChanged?.call(tempCount);
                        },
                        child: const Text(
                          '完成',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 150,
                  child: CupertinoPicker(
                    magnification: 1.1,
                    squeeze: 1.2,
                    useMagnifier: true,
                    itemExtent: 44,
                    scrollController: FixedExtentScrollController(
                      initialItem: initialIndex,
                    ),
                    onSelectedItemChanged: (index) {
                      tempCount = options[index];
                    },
                    children: options
                        .map(
                          (count) => Center(
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 20,
                                color: theme.onSurface,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
