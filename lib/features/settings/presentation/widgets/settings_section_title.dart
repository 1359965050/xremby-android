import 'package:flutter/material.dart';
import 'package:xremby/shared/theme/app_theme.dart';

class SettingsSectionTitle extends StatelessWidget {
  const SettingsSectionTitle({
    super.key,
    required this.theme,
    required this.title,
    this.isMobile = false,
  });

  final AppTheme theme;
  final String title;
  final bool isMobile;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8, bottom: 12),
    child: Text(
      title,
      style: TextStyle(
        color: theme.primary,
        fontSize: isMobile ? 9.0 : 12.0,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    ),
  );
}
