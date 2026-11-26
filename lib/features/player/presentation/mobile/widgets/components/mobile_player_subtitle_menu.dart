import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_side_panel.dart';
import 'package:xremby/l10n/app_localizations.dart';

class MobilePlayerSubtitleMenu extends StatelessWidget {
  const MobilePlayerSubtitleMenu({
    super.key,
    required this.tracks,
    required this.currentTrack,
    required this.onTrackSelected,
    this.externalStreams = const [],
    this.onExternalStreamSelected,
    this.onLoadLocalFile,
    this.onPickSubtitlePath,
  });

  final List<SubtitleTrack> tracks;
  final SubtitleTrack? currentTrack;
  final ValueChanged<SubtitleTrack> onTrackSelected;
  final List<MediaStream> externalStreams;
  final Future<bool> Function(MediaStream stream)? onExternalStreamSelected;
  final Future<bool> Function(String filePath)? onLoadLocalFile;
  final Future<String?> Function()? onPickSubtitlePath;

  Future<void> _handlePickLocalSubtitle(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    String? filePath;
    if (onPickSubtitlePath != null) {
      filePath = await onPickSubtitlePath!();
    } else {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['ass', 'srt', 'vtt', 'ssa'],
      );
      filePath = result?.files.single.path;
    }

    if (filePath == null || filePath.isEmpty || !context.mounted) return;
    if (onLoadLocalFile == null) return;

    final loaded = await onLoadLocalFile!(filePath);
    if (!context.mounted) return;
    if (loaded) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.unsupportedSubtitleFormat)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<SubtitleTrack> displayTracks = [];
    displayTracks.add(SubtitleTrack.no());
    displayTracks.addAll(tracks.where((t) => t.id != 'no' && t.id != 'auto'));

    final l10n = AppLocalizations.of(context)!;
    return MobilePlayerSidePanel(
      title: l10n.subtitles,
      icon: CupertinoIcons.captions_bubble,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onLoadLocalFile != null) ...[
              _buildLocalFileButton(context, l10n),
              const SizedBox(height: 6),
            ],
            if (externalStreams.isNotEmpty && onExternalStreamSelected != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Text(
                  l10n.embyExternalSubtitles,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ...externalStreams.map(
                (stream) => _buildExternalStreamItem(context, l10n, stream),
              ),
            ],
            ...displayTracks.map((track) {
              final isSelected = track.id == currentTrack?.id;
              return _buildTrackItem(context, track, isSelected);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalFileButton(BuildContext context, AppLocalizations l10n) =>
      GestureDetector(
        onTap: () => _handlePickLocalSubtitle(context),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 0.6,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(CupertinoIcons.folder_open, color: Colors.white, size: 15),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.loadLocalSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildExternalStreamItem(
    BuildContext context,
    AppLocalizations l10n,
    MediaStream stream,
  ) {
    final name = stream.displayTitle ??
        stream.displayLanguage ??
        stream.language ??
        'Subtitle #${stream.index}';
    final isSelected =
        currentTrack != null && currentTrack!.title == name && currentTrack!.id != 'no';

    return GestureDetector(
      onTap: () async {
        HapticFeedback.mediumImpact();
        final ok = await onExternalStreamSelected!(stream);
        if (!context.mounted) return;
        if (ok) {
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(l10n.subtitleLoadFailed)),
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.12),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected
                      ? Colors.black
                      : Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.black.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                l10n.externalSubtitleTag,
                style: TextStyle(
                  color: isSelected ? Colors.black87 : Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackItem(BuildContext context, SubtitleTrack track, bool isSelected) {
    final l10n = AppLocalizations.of(context)!;
    String name = track.title ?? track.language ?? track.id;
    if (track.id == 'no') name = l10n.close;
    if (track.id == 'auto') name = l10n.trackAuto;

    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          HapticFeedback.mediumImpact();
          onTrackSelected(track);
          Navigator.pop(context);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.1),
            width: 0.5,
          ),
        ),
        child: Center(
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
