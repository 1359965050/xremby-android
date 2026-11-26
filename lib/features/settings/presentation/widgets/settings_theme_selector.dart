import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// “卡皮巴拉”风格主题选择器 (极致紧凑的胶囊切换器)
class SettingsThemeSelector extends StatelessWidget {
  const SettingsThemeSelector({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: locator<ThemeManager>(),
    builder: (context, _) {
      final themeMgr = locator<ThemeManager>();
      final theme = themeMgr.current;
      final currentMode = themeMgr.themeMode;

      return Container(
        height: 32,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: theme.onSurface.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildToggleItem(
              context,
              icon: Icons.light_mode_rounded,
              mode: ThemeMode.light,
              isSelected: currentMode == ThemeMode.light,
              theme: theme,
            ),
            _buildToggleItem(
              context,
              icon: Icons.dark_mode_rounded,
              mode: ThemeMode.dark,
              isSelected: currentMode == ThemeMode.dark,
              theme: theme,
            ),
          ],
        ),
      );
    },
  );

  Widget _buildToggleItem(
    BuildContext context, {
    required IconData icon,
    required ThemeMode mode,
    required bool isSelected,
    required AppTheme theme,
  }) => GestureDetector(
      onTap: () => locator<ThemeManager>().setThemeMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        height: double.infinity,
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Icon(
            icon,
            size: 16,
            color: isSelected
                ? Colors.white
                : theme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
}

