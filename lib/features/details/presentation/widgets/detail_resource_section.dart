import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/features/details/logic/details_state.dart';
import 'package:xremby/shared/modules/media/emby_image.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 详情页资源关联区域 (资源源、演职人员、媒体信息、推荐)
class DetailResourceSection extends StatelessWidget {
  const DetailResourceSection({
    super.key,
    required this.state,
    required this.theme,
    required this.onShowMediaDetails,
    required this.onItemTap,
  });

  final DetailsState state;
  final AppTheme theme;
  final void Function(MediaSource) onShowMediaDetails;
  final void Function(EmbyItem) onItemTap;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildServerResources(),
          const SizedBox(height: 32),
          _buildActors(),
          const SizedBox(height: 32),
          _buildMediaInfo(),
          const SizedBox(height: 32),
          _buildSimilarItems(),
        ],
      );

  // --- 服务器资源源 ---
  Widget _buildServerResources() {
    final item = state.activeItem ?? state.rootItem;
    final currentSource = item.mediaSources?.firstOrNull;
    final List<Map<String, dynamic>> allResources = [];

    if (currentSource != null) {
      allResources.add({
        'server': locator<ServerManager>().activeServer,
        'item': item,
        'isCurrent': true,
      });
    }

    for (final res in state.otherServerResources) {
      allResources.add({
        'server': res['server'],
        'item': res['item'],
        'isCurrent': false,
      });
    }

    if (allResources.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _SectionTitle('资源版本', theme: theme),
            const Spacer(),
            if (allResources.length > 1)
              Text(
                '${allResources.length} 个源',
                style: TextStyle(color: theme.onSurface.withValues(alpha: 0.3), fontSize: 12),
              ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: allResources.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final res = allResources[index];
              return _ServerResourceCard(res: res, theme: theme, onItemTap: onItemTap);
            },
          ),
        ),
      ],
    );
  }

  // --- 演职人员 ---
  Widget _buildActors() {
    final item = state.fullItem ?? state.rootItem;
    final actors = item.people?.where((p) => p.type == 'Actor').toList() ?? [];
    if (actors.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('演职人员', theme: theme),
        const SizedBox(height: 16),
        SizedBox(
          height: 140, // 增加高度以适应长方形海报与文字，防止溢出
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: actors.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final p = actors[index];
              return SizedBox(
                width: 72,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AspectRatio(
                        aspectRatio: 2 / 3, // 海报比例
                        child: EmbyImage(
                          itemId: p.id,
                          imageTag: p.primaryImageTag,
                          width: 72,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.onSurface.withValues(alpha: 0.7), fontSize: 11),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // --- 媒体信息 ---
  Widget _buildMediaInfo() {
    final item = state.activeItem ?? state.rootItem;
    final mediaSource = item.mediaSources?.firstWhereOrNull((s) => s.id == state.selectedSourceId) ?? item.mediaSources?.firstOrNull;
    if (mediaSource == null) return const SizedBox.shrink();

    final videoStream = mediaSource.mediaStreams.firstWhereOrNull((s) => s.isVideo);
    final audioStream = mediaSource.mediaStreams.firstWhereOrNull((s) => s.isAudio);

    String resLabel = videoStream?.width != null
        ? '${videoStream!.width}x${videoStream.height}'
        : 'SDR';
    if ((videoStream?.width ?? 0) >= 3840) {
      resLabel = '4K';
    } else if ((videoStream?.width ?? 0) >= 1920) {
      resLabel = '1080p';
    } else if ((videoStream?.width ?? 0) >= 1280) {
      resLabel = '720p';
    }

    // 计算总码率
    String bitrateLabel = '未知';
    if (mediaSource.bitrate != null) {
      bitrateLabel =
          '${(mediaSource.bitrate! / 1000000).toStringAsFixed(1)} Mbps';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionTitle('媒体规格', theme: theme),
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              onPressed: () => onShowMediaDetails(mediaSource),
              child: Text('详细',
                  style: TextStyle(
                      color: theme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _InfoItem(
                  label: '质量',
                  value: resLabel,
                  theme: theme,
                  icon: Icons.high_quality_rounded),
              _InfoItem(
                  label: '码率',
                  value: bitrateLabel,
                  theme: theme,
                  icon: Icons.speed_rounded),
              _InfoItem(
                  label: '音频',
                  value: audioStream?.codec?.toUpperCase() ?? 'AAC',
                  theme: theme,
                  icon: Icons.audiotrack_rounded),
            ],
          ),
        ),
      ],
    );
  }

  // --- 相似推荐 ---
  Widget _buildSimilarItems() {
    final items = state.similarItems;
    if (items.isEmpty) return _buildSimilarSkeleton();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('更多类似', theme: theme),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return GestureDetector(
                onTap: () => onItemTap(item),
                child: SizedBox(
                  width: 100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AspectRatio(
                          aspectRatio: 2 / 3,
                          child: EmbyImage(itemId: item.id, imageTag: item.primaryImageTag, width: 100),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: theme.onSurface, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSimilarSkeleton() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle('更多类似', theme: theme),
      const SizedBox(height: 16),
      SizedBox(
        height: 180,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 100,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 60,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.theme});

  final String title;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: TextStyle(color: theme.onSurface, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.5),
      );
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.label, required this.value, required this.icon, required this.theme});

  final String label;
  final String value;
  final IconData icon;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: theme.onSurface.withValues(alpha: 0.3)),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(color: theme.onSurface.withValues(alpha: 0.3), fontSize: 10)),
              ],
            ),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: theme.onSurface, fontSize: 13, fontWeight: FontWeight.bold), maxLines: 1),
          ],
        ),
      );
}

class _ServerResourceCard extends StatelessWidget {
  const _ServerResourceCard({required this.res, required this.theme, required this.onItemTap});

  final Map<String, dynamic> res;
  final AppTheme theme;
  final void Function(EmbyItem) onItemTap;

  @override
  Widget build(BuildContext context) {
    final server = res['server'] as ServerProfile?;
    final item = res['item'] as EmbyItem;
    final isCurrent = res['isCurrent'] as bool? ?? false;
    
    // 提取媒体信息摘要
    final source = item.mediaSources?.firstOrNull;
    final video = source?.mediaStreams.firstWhereOrNull((s) => s.isVideo);
    
    String mediaSummary = '未知规格';
    if (source != null && video != null) {
      final res = video.height != null
          ? (video.height! >= 2160
              ? '4K'
              : (video.height! >= 1080 ? '1080p' : '720p'))
          : 'SD';

      // 计算码率 (Bitrate)
      String bitrate = '';
      if (source.bitrate != null) {
        final mbps = source.bitrate! / 1000000;
        bitrate = ' · ${mbps.toStringAsFixed(1)} Mbps';
      }

      mediaSummary = '$res$bitrate';
    }

    return InkWell(
      onTap: isCurrent ? null : () => onItemTap(item),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 148, // 调整宽度
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isCurrent ? theme.primary.withValues(alpha: 0.05) : theme.onSurface.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: isCurrent ? Border.all(color: theme.primary.withValues(alpha: 0.2)) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              server?.name ?? '未知服务器',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: isCurrent ? theme.primary : theme.onSurface, fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              mediaSummary,
              style: TextStyle(color: theme.onSurface.withValues(alpha: 0.4), fontSize: 11, fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            if (isCurrent)
              Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: theme.primary, size: 14),
                  const SizedBox(width: 4),
                  Text('当前连接', style: TextStyle(color: theme.primary, fontSize: 11)),
                ],
              )
            else
              Text('点击切换', style: TextStyle(color: theme.onSurface.withValues(alpha: 0.3), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
