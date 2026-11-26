import 'package:flutter/material.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/features/settings/presentation/widgets/settings_theme_selector.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/app_bar/xremby_header.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/ui/kit/ios_settings_tile.dart';

class SettingsMobileView extends StatelessWidget {
  const SettingsMobileView({
    super.key,
    required this.delegate,
  });

  final SettingsUIDelegate delegate;

  Widget _buildSectionTitle(String title, AppTheme theme) => Padding(
        padding: const EdgeInsets.only(left: 24, bottom: 6, top: 24),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            color: theme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      );

  Widget _buildCard({required List<Widget> children, required AppTheme theme}) =>
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            children: children,
          ),
        ),
      );
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ColoredBox(
        color: Colors.transparent,
        child: SafeArea(
          child: ScrollConfiguration(
            behavior:
                ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: RepaintBoundary(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 120),
                children: [
                  XrembyHeader(
                    title: l10n.settings,
                    showBackButton: false,
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                  ),
                  _buildSectionTitle(l10n.settingsGeneral, delegate.theme),
                  _buildCard(
                    theme: delegate.theme,
                    children: [
                      IosSettingsTile(
                        icon: Icons.palette_rounded,
                        iconBackgroundColor: const Color(0xFFB452FF),
                        title: l10n.settingsAppearance,
                        theme: delegate.theme,
                        trailingWidget: const SettingsThemeSelector(),
                      ),
                      IosSettingsTile(
                        icon: Icons.settings_rounded,
                        iconBackgroundColor: const Color(0xFF8E8E93),
                        title: l10n.settingsGeneral,
                        theme: delegate.theme,
                        onTap: delegate.onGeneralSettingsClicked,
                      ),

                      IosSettingsTile(
                        icon: Icons.video_library_rounded,
                        iconBackgroundColor: const Color(0xFF5856D6),
                        title: l10n.settingsLibrary,
                        theme: delegate.theme,
                        onTap: delegate.onMediaLibrarySettingsClicked,
                        showDivider: false,
                      ),
                    ],
                  ),
                  _buildSectionTitle(l10n.settingsData, delegate.theme),
                    _buildCard(
                      theme: delegate.theme,
                      children: [
                        IosSettingsTile(
                          icon: Icons.storage_rounded,
                          iconBackgroundColor: const Color(0xFF8E8E93),
                          title: l10n.settingsCache,
                          theme: delegate.theme,
                          onTap: delegate.onCacheSettingsClicked,
                          showDivider: false,
                        ),
                      ],
                    ),
                  _buildSectionTitle(l10n.settingsPlayback, delegate.theme),
                  _buildCard(
                    theme: delegate.theme,
                    children: [
                      IosSettingsTile(
                        icon: Icons.play_circle_filled_rounded,
                        iconBackgroundColor: const Color(0xFFFF9500),
                        title: l10n.settingsPlayback,
                        theme: delegate.theme,
                        onTap: delegate.onPlaybackSettingsClicked,
                      ),
                      IosSettingsTile(
                        icon: Icons.chat_rounded,
                        iconBackgroundColor: const Color(0xFF0A84FF),
                        title: l10n.settingsDanmu,
                        theme: delegate.theme,
                        onTap: delegate.onDanmuSettingsClicked,
                        showDivider: false,
                      ),
                    ],
                  ),
                  _buildSectionTitle(l10n.settingsOther, delegate.theme),
                  _buildCard(
                    theme: delegate.theme,
                    children: [
                      IosSettingsTile(
                        icon: Icons.info_outline_rounded,
                        iconBackgroundColor: const Color(0xFF007AFF),
                        title: l10n.settingsAbout,
                        theme: delegate.theme,
                        onTap: delegate.onAboutClicked,
                        showDivider: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
