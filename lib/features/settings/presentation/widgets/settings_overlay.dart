import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 极致纯净版设置视图
class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.delegate});

  final SettingsUIDelegate delegate;

  @override
  Widget build(BuildContext context) {
    final theme = delegate.theme;

    return Scaffold(
      backgroundColor: theme.background,
      body: Center(
        child: Text(
          '专业模式已开启 - 内核已锁定最优配置',
          style: TextStyle(color: theme.onSurface.withValues(alpha: 0.5)),
        ),
      ),
    );
  }
}

/// 如果项目中有桌面/平板专用的 SettingsOverlay
class SettingsOverlay extends StatelessWidget {
  const SettingsOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SettingsCubit>();
    final themeManager = context.watch<ThemeManager>();

    final delegate = SettingsUIDelegate(
      state: cubit.state,
      theme: themeManager.current,
      onHwDecChanged: cubit.updateHwDec,
      onClearCacheCategory: cubit.clearCacheCategory,
      onMaxCacheSizeChanged: cubit.updateMaxCacheSize,
      onHistorySectionToggled: cubit.toggleHistoryHidden,
    );

    return SettingsView(delegate: delegate);
  }
}
