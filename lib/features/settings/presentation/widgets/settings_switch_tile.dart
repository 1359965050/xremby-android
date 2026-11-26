import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    required this.theme,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.titleEn,
    this.isMobile = false,
  });

  final AppTheme theme;
  final String title;
  final String? titleEn;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isMobile;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    dense: true,
    title: Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: title,
              style: TextStyle(
                color: theme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: isMobile ? 13.0 : 14.0,
                fontFamily: 'NotoSansSC',
              ),
            ),
            if (titleEn != null) ...[
              const TextSpan(text: '  '),
              TextSpan(
                text: titleEn,
                style: TextStyle(
                  color: theme.onSurface.withValues(alpha: 0.3),
                  fontSize: isMobile ? 9.0 : 11.0,
                  fontFamily: 'NotoSansSC',
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    subtitle: Text(
      subtitle,
      style: TextStyle(
        color: theme.onSurface.withValues(alpha: 0.7),
        fontSize: 12.0,
      ),
    ),
    trailing: Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: theme.onPrimary,
      activeTrackColor: theme.primary,
      inactiveThumbColor: theme.onSurface.withValues(alpha: 0.4),
      inactiveTrackColor: theme.onSurface.withValues(alpha: 0.1),
    ),
    onTap: () => onChanged(!value),
  );
}
