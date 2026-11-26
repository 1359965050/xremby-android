import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class SettingsInfoTile extends StatelessWidget {
  const SettingsInfoTile({
    super.key,
    required this.theme,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.isMobile = false,
  });

  final AppTheme theme;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool isMobile;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    dense: true,
    minLeadingWidth: 20,
    leading: Container(
      padding: EdgeInsets.all(isMobile ? 6 : 8),
      decoration: BoxDecoration(
        color: theme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(isMobile ? 6 : 8),
      ),
      child: Icon(
        icon,
        color: theme.onSurfaceVariant,
        size: isMobile ? 16 : 20,
      ),
    ),
    title: Text(
      label,
      style: TextStyle(
        color: theme.onSurface.withValues(alpha: 0.4),
        fontSize: isMobile ? 9 : 10,
        letterSpacing: 1,
      ),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 2.0),
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: theme.onSurface,
          fontSize: isMobile ? 12 : 13,
          fontFamily: 'monospace',
        ),
      ),
    ),
  );
}
