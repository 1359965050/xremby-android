import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_side_panel.dart';
import 'package:xremby/l10n/app_localizations.dart';

class MobilePlayerAudioMenu extends StatelessWidget {
  const MobilePlayerAudioMenu({
    super.key,
    required this.tracks,
    required this.currentTrack,
    required this.onTrackSelected,
  });

  final List<AudioTrack> tracks;
  final AudioTrack? currentTrack;
  final ValueChanged<AudioTrack> onTrackSelected;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) return const SizedBox.shrink();

    final List<AudioTrack> displayTracks = tracks;

    final l10n = AppLocalizations.of(context)!;
    return MobilePlayerSidePanel(
      title: l10n.audioTracks,
      icon: CupertinoIcons.music_note_2,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: displayTracks.map((track) {
            final isSelected = track == currentTrack || (currentTrack?.id == 'auto' && track.id == 'auto');
            return _buildTrackItem(context, track, isSelected);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTrackItem(BuildContext context, AudioTrack track, bool isSelected) {
    final l10n = AppLocalizations.of(context)!;
    String name = track.title ?? track.id;
    if (track.id == 'auto') name = l10n.trackAuto;
    if (track.id == 'no') name = l10n.trackDisabled;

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
