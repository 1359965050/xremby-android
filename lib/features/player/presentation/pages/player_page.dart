import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/player/presentation/mobile/pages/mobile_player_page.dart';

/// 播放器主页面 (移动端专用)
///
/// 作为播放器的入口，透传参数至 MobilePlayerPage。
class PlayerPage extends StatelessWidget {
  const PlayerPage(this.item, {
    super.key,
    this.episodes,
    this.mediaSourceId,
    this.audioStreamIndex,
    this.subtitleStreamIndex,
    this.mediaUrl,
    this.targetServerId,
    this.initialImageId,
    this.initialImageTag,
    this.initialImageType,
    this.heroTag,
  });

  final dynamic item;
  final dynamic episodes;
  final String? mediaSourceId;
  final int? audioStreamIndex;
  final int? subtitleStreamIndex;
  final String? mediaUrl;
  final String? targetServerId;
  final String? initialImageId;
  final String? initialImageTag;
  final String? initialImageType;
  final String? heroTag;

  @override
  Widget build(BuildContext context) => MobilePlayerPage(
        item as EmbyItem,
        episodes: episodes as List<EmbyItem>?,
        mediaSourceId: mediaSourceId,
        audioStreamIndex: audioStreamIndex,
        subtitleStreamIndex: subtitleStreamIndex,
        mediaUrl: mediaUrl,
        targetServerId: targetServerId,
        initialImageId: initialImageId,
        initialImageTag: initialImageTag,
        initialImageType: initialImageType,
        heroTag: heroTag,
      );
}
