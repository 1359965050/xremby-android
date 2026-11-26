import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/cache_manager_service.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/l10n/app_localizations.dart';

/// [设计] 播放器底部上拉式横向播放列表 (移动端专用)
/// 提供剧集预览图 (Thumb)，采用 16:9 比例卡片式布局
class MobilePlayerPlaylistPanel extends StatefulWidget {
  const MobilePlayerPlaylistPanel({
    super.key,
    required this.controller,
    required this.onEpisodeSelected,
  });

  final PlayerController controller;
  final ValueChanged<int> onEpisodeSelected;

  @override
  State<MobilePlayerPlaylistPanel> createState() =>
      _MobilePlayerPlaylistPanelState();
}

class _MobilePlayerPlaylistPanelState extends State<MobilePlayerPlaylistPanel> {
  static const double _kItemWidth = 147.0;
  static const double _kHorizontalMargin = 8.0;
  static const double _kItemExtent = _kItemWidth + _kHorizontalMargin * 2;

  final ScrollController _scrollController = ScrollController();
  int _lastScrolledIndex = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToCurrentEpisode(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant MobilePlayerPlaylistPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentIndex = widget.controller.currentIndex;
    if (currentIndex != _lastScrolledIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToCurrentEpisode(animate: true);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToCurrentEpisode({required bool animate}) {
    final index = widget.controller.currentIndex;
    final total = widget.controller.playlist.length;
    if (!_scrollController.hasClients || index < 0 || index >= total) return;

    _lastScrolledIndex = index;
    final viewportWidth = _scrollController.position.viewportDimension;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final targetOffset =
        (index * _kItemExtent + _kItemExtent / 2 - viewportWidth / 2)
            .clamp(0.0, maxScroll);

    if (animate) {
      unawaited(
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final playlist = widget.controller.playlist;
    final currentIndex = widget.controller.currentIndex;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8), // 离底部距离：8px
        child: MobileIOSBlurContainer(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(vertical: 16), // 上下内边距：16px
          borderRadius: BorderRadius.circular(24),
          backgroundColor: Colors.black.withValues(alpha: 0.4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 选集标题
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.square_list_fill,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.playlistEpisodesTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      l10n.playlistItemCount(playlist.length),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 横向列表
              SizedBox(
                height: 80,
                child: ListView.builder(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  physics: const BouncingScrollPhysics(),
                  itemExtent: _kItemExtent,
                  itemCount: playlist.length,
                  itemBuilder: (context, index) {
                    final item = playlist[index];
                    final isPlaying = index == currentIndex;
                    return _buildPlaylistItem(context, index, item, isPlaying);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistItem(
    BuildContext context,
    int index,
    EmbyItem item,
    bool isPlaying,
  ) {
    final mediaHelper = locator<MediaHelper>();
    final imageUrl = mediaHelper.getImageUrl(
      item.id,
      tag: item.primaryImageTag,
      width: 240,
    );
    final cacheWidth =
        (_kItemWidth * MediaQuery.devicePixelRatioOf(context)).round().clamp(147, 640);
    final cacheManager = locator.isRegistered<EmbyCacheManager>()
        ? locator<EmbyCacheManager>().cacheManager
        : null;

    return GestureDetector(
      onTap: () => widget.onEpisodeSelected(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: _kItemWidth,
        margin: const EdgeInsets.symmetric(horizontal: _kHorizontalMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 预览图卡片
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isPlaying ? Colors.white : Colors.white.withValues(alpha: 0.15),
                    width: isPlaying ? 2.0 : 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 背景预览图
                      if (imageUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          cacheManager: cacheManager,
                          memCacheWidth: cacheWidth,
                          placeholder: (context, url) => ColoredBox(
                            color: Colors.white.withValues(alpha: 0.05),
                            child: const Center(
                                child: CupertinoActivityIndicator(radius: 6, color: Colors.white)),
                          ),
                          errorWidget: (context, url, error) => ColoredBox(
                            color: Colors.white.withValues(alpha: 0.05),
                            child: Icon(CupertinoIcons.video_camera, color: Colors.white.withValues(alpha: 0.2), size: 16),
                          ),
                        )
                      else
                        ColoredBox(color: Colors.white.withValues(alpha: 0.05)),

                      // 选中遮罩与播放图标
                      if (isPlaying)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.25),
                          child: const Center(
                            child: Icon(CupertinoIcons.play_circle_fill, color: Colors.white, size: 28),
                          ),
                        ),
                        
                      // 集数角落角标
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                            child: Text(
                              AppLocalizations.of(context)!
                                  .episodeNumberLabel(item.indexNumber ?? index + 1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
