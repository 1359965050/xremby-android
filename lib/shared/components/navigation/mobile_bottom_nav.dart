import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class _NavItem {
  const _NavItem(this.label, this.activeIcon, this.inactiveIcon, this.pageIndex);
  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final int pageIndex;
}

class MobileBottomNav extends StatelessWidget {
  const MobileBottomNav({
    super.key,
    required this.currentIndex,
    required this.onInternalNavigation,
    this.isHistoryEnabled = true,
  });

  final int currentIndex;
  final bool isHistoryEnabled;
  final void Function(int) onInternalNavigation;

  void _onTap(int index) => onInternalNavigation(index);

  List<_NavItem> _buildNavIcons(AppLocalizations l10n) => [
        _NavItem(l10n.navHome, Icons.home_rounded, Icons.home_outlined, 0),
        if (isHistoryEnabled)
          _NavItem(l10n.navActivity, Icons.play_circle_filled_rounded,
              Icons.play_circle_outline_rounded, 1),
        _NavItem(l10n.navServers, Icons.dns_rounded, Icons.dns_outlined, 2),
        _NavItem(l10n.navSettings, Icons.settings_rounded, Icons.settings_outlined, 3),
      ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final l10n = AppLocalizations.of(context)!;
          final navIcons = _buildNavIcons(l10n);
          final theme = locator<ThemeManager>().current;

          return LiquidGlassContainer(
            blurSigma: 0, // 移动端移除高斯模糊采样以节省性能
            backgroundColor: theme.liquidGlassColor.withValues(alpha: 0.94), // 使用较实背景保证可读性
            borderRadius: BorderRadius.circular(100), // 胶囊形状
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                navIcons.length,
                (index) => Padding(
                  padding: EdgeInsets.only(
                    right: index < navIcons.length - 1 ? 4.0 : 0.0,
                  ),
                  child: _NavBarIcon(navIcons[index], navIcons[index].pageIndex,
                      currentIndex, _onTap, theme),
                ),
              ),
            ),
          );
        },
      );


}

class _NavBarIcon extends StatefulWidget {
  const _NavBarIcon(this.item, this.index, this.currentIndex, this.onTap, this.theme);
  final _NavItem item;
  final int index;
  final int currentIndex;
  final void Function(int) onTap;
  final AppTheme theme;

  @override
  State<_NavBarIcon> createState() => _NavBarIconState();
}

class _NavBarIconState extends State<_NavBarIcon> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails _) {
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails _) {
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bool isActive = widget.index == widget.currentIndex;

    return GestureDetector(
        onTap: () => widget.onTap(widget.index),
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _isPressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _isPressed ? 0.85 : 1.0,
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: isActive
                  ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                  : const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: isActive
                    ? Theme.of(context).primaryColor.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isActive ? widget.item.activeIcon : widget.item.inactiveIcon,
                      key: ValueKey<bool>(isActive),
                      color: isActive
                          ? Theme.of(context).primaryColor
                          : theme.onSurfaceVariant.withValues(alpha: 0.5),
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.item.label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                      color: isActive
                          ? Theme.of(context).primaryColor
                          : theme.onSurfaceVariant.withValues(alpha: 0.5),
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
