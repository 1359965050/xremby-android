import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_side_panel.dart';

class MobilePlayerVersionMenu extends StatelessWidget {
  const MobilePlayerVersionMenu({
    super.key,
    required this.item,
    required this.currentSourceId,
    required this.onSourceSelected,
  });

  final EmbyItem item;
  final String? currentSourceId;
  final ValueChanged<MediaSource> onSourceSelected;

  @override
  Widget build(BuildContext context) {
    final sources = item.mediaSources ?? [];
    if (sources.isEmpty) return const SizedBox.shrink();

    return MobilePlayerSidePanel(
      title: '版本',
      icon: CupertinoIcons.square_stack_3d_up,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: sources.map((source) {
            final isSelected = source.id == currentSourceId || (currentSourceId == null && source == sources.first);
            return _buildSourceItem(context, source, isSelected);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSourceItem(BuildContext context, MediaSource source, bool isSelected) => GestureDetector(
        onTap: () {
          if (!isSelected) {
            HapticFeedback.mediumImpact();
            onSourceSelected(source);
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
              source.displayName,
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
