import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/features/player/core/base_video_engine.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/l10n/app_localizations.dart';

class MobilePlayerFitMenu extends StatelessWidget {
  const MobilePlayerFitMenu({
    super.key,
    required this.currentMode,
    required this.onModeSelected,
    this.layerLink,
  });

  final VideoAspectMode currentMode;
  final ValueChanged<VideoAspectMode> onModeSelected;
  final LayerLink? layerLink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final content = Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 148,
        child: MobileIOSBlurContainer(
          padding: const EdgeInsets.symmetric(vertical: 4),
          backgroundColor: Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMenuItem(
                context,
                title: l10n.fitContain,
                mode: VideoAspectMode.contain,
                isSelected: currentMode == VideoAspectMode.contain,
              ),
              _buildMenuItem(
                context,
                title: l10n.fitCover,
                mode: VideoAspectMode.cover,
                isSelected: currentMode == VideoAspectMode.cover,
              ),
              _buildMenuItem(
                context,
                title: l10n.fitFill,
                mode: VideoAspectMode.fill,
                isSelected: currentMode == VideoAspectMode.fill,
              ),
              _buildMenuItem(
                context,
                title: l10n.ratio16x9,
                mode: VideoAspectMode.ratio16x9,
                isSelected: currentMode == VideoAspectMode.ratio16x9,
              ),
              _buildMenuItem(
                context,
                title: l10n.ratioOriginal,
                mode: VideoAspectMode.original,
                isSelected: currentMode == VideoAspectMode.original,
              ),
            ],
          ),
        ),
      ),
    );

    if (layerLink != null) {
      return CompositedTransformFollower(
        link: layerLink!,
        showWhenUnlinked: false,
        followerAnchor: Alignment.topRight,
        targetAnchor: Alignment.bottomRight,
        offset: const Offset(0, 8),
        child: Align(
          alignment: Alignment.topRight,
          child: content,
        ),
      );
    }

    return Center(child: content);
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required String title,
    required VideoAspectMode mode,
    required bool isSelected,
  }) => CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: () => onModeSelected(mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        width: double.infinity,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (isSelected)
              const Icon(
                CupertinoIcons.checkmark,
                color: Colors.white,
                size: 14,
              ),
          ],
        ),
      ),
    );
}
