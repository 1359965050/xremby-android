import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 详情页技术元数据区域
/// 包含 4 个快速预览卡片及可点击展开的详细参数列表
class DetailTechnicalSection extends StatefulWidget {
  const DetailTechnicalSection({
    super.key,
    required this.source,
    required this.theme,
  });

  final MediaSource source;
  final AppTheme theme;

  /// 骨架屏占位组件
  static Widget skeleton({Key? key, required AppTheme theme}) => LayoutBuilder(
        key: key,
        builder: (context, constraints) {
          final cardWidth = (constraints.maxWidth - (16 * 3)) / 4;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(4, (index) => _TechnicalSkeletonCard(width: cardWidth, theme: theme)),
          );
        },
      );

  @override
  State<DetailTechnicalSection> createState() => _DetailTechnicalSectionState();
}

class _TechnicalSkeletonCard extends StatefulWidget {
  const _TechnicalSkeletonCard({required this.width, required this.theme});
  final double width;
  final AppTheme theme;

  @override
  State<_TechnicalSkeletonCard> createState() => _TechnicalSkeletonCardState();
}

class _TechnicalSkeletonCardState extends State<_TechnicalSkeletonCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _opacityAnimation = Tween<double>(begin: 0.08, end: 0.22).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _opacityAnimation,
        builder: (context, child) {
          final opacity = _opacityAnimation.value;
          return Container(
            width: widget.width,
            height: 180,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 标题占位
                Container(
                  width: 60,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: opacity),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const Spacer(),
                // 主数据占位
                Container(
                  width: 80,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: opacity),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                // 副标题占位
                Container(
                  width: 50,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: opacity * 0.6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                // 底部辅助数据占位
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: opacity),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 32,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: opacity * 0.8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
}

class _DetailTechnicalSectionState extends State<DetailTechnicalSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    final video = source.mediaStreams.where((s) => s.isVideo).firstOrNull;
    final audio = source.mediaStreams.where((s) => s.isAudio).firstOrNull;
    final subtitle = source.mediaStreams.where((s) => s.isSubtitle).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. 四个快速预览卡片
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - (16 * 3)) / 4;
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildQuickCard(
                  title: '文件信息',
                  icon: LucideIcons.folder,
                  primary: source.size != null 
                      ? (source.size! < 1024 * 1024 * 1024
                          ? '${(source.size! / (1024 * 1024)).toStringAsFixed(0)} MB'
                          : '${(source.size! / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB')
                      : '--',
                  primaryLabel: '文件大小',
                  secondary: source.bitrate != null 
                      ? '${(source.bitrate! / 1000000).toStringAsFixed(1)} Mbps' 
                      : '--',
                  secondaryLabel: '平均码率',
                  width: cardWidth,
                ),
                _buildQuickCard(
                  title: '视频流',
                  icon: LucideIcons.video,
                  primary: video?.height != null ? '${video!.height}p' : '--',
                  primaryLabel: '分辨率',
                  secondary: video?.videoRange ?? 'SDR',
                  secondaryLabel: '',
                  width: cardWidth,
                  badge: video?.codec?.toUpperCase(),
                ),
                _buildQuickCard(
                  title: '音频流',
                  icon: LucideIcons.volume2,
                  primary: audio?.codec?.toUpperCase() ?? '--',
                  primaryLabel: audio?.displayTitle?.split('(').first.trim() ?? '',
                  secondary: audio?.channels?.toDouble().toStringAsFixed(1) ?? '--',
                  secondaryLabel: '声道配置',
                  width: cardWidth,
                  badge: audio?.language?.toUpperCase(),
                ),
                _buildQuickCard(
                  title: '封装',
                  icon: LucideIcons.box,
                  primary: source.container?.toUpperCase() ?? '--',
                  primaryLabel: '容器格式',
                  secondary: subtitle?.codec?.toUpperCase() ?? '--',
                  secondaryLabel: '字幕流',
                  width: cardWidth,
                  badge: subtitle?.language?.toUpperCase(),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 24),

        // 2. 展开/收起详情按钮
        Center(
          child: InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isExpanded ? '收起详情' : '展开详情',
                    style: TextStyle(
                      color: widget.theme.onSurface.withValues(alpha: 0.5),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: 16,
                    color: widget.theme.onSurface.withValues(alpha: 0.3),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 3. 详细参数表格 (AnimatedCrossFade 效果)
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 视频详情
                if (video != null)
                  Expanded(
                    child: _buildDetailsList(
                      icon: LucideIcons.video,
                      title: '视频',
                      items: [
                        _DetailInfoRow('标题:', video.displayTitle ?? '--'),
                        _DetailInfoRow('分辨率:', '${video.width}x${video.height}'),
                        _DetailInfoRow('色彩范围:', video.videoRange ?? 'SDR'),
                        _DetailInfoRow('帧率:', video.averageFrameRate?.toStringAsFixed(3) ?? '--'),
                        _DetailInfoRow('编码:', video.codec?.toUpperCase() ?? '--'),
                        _DetailInfoRow('配置:', video.level?.toString() ?? 'Main 10'),
                        _DetailInfoRow('基色:', video.colorPrimaries ?? 'bt709'),
                        _DetailInfoRow('色彩空间:', video.colorSpace ?? 'bt709'),
                        _DetailInfoRow('深度:', video.bitDepth != null ? '${video.bitDepth} bit' : '--'),
                      ],
                    ),
                  ),
                if (video != null && audio != null) const SizedBox(width: 40),
                // 音频详情
                if (audio != null)
                  Expanded(
                    child: _buildDetailsList(
                      icon: LucideIcons.headphones,
                      title: '音频',
                      items: [
                        _DetailInfoRow('标题:', audio.displayTitle ?? '--'),
                        _DetailInfoRow('语言:', audio.language ?? 'Japanese'),
                        _DetailInfoRow('声道布局:', audio.channels?.toDouble().toStringAsFixed(1) ?? '2.0'),
                        _DetailInfoRow('采样率:', audio.sampleRate != null ? '${(audio.sampleRate! / 1000).toStringAsFixed(1)} kHz' : '--'),
                        _DetailInfoRow('编码:', audio.codec?.toUpperCase() ?? 'AAC', isBadge: true),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          crossFadeState: _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 300),
        ),
      ],
    );
  }

  Widget _buildQuickCard({
    required String title,
    required IconData icon,
    required String primary,
    required String primaryLabel,
    required String secondary,
    required String secondaryLabel,
    required double width,
    String? badge,
  }) => Container(
        width: width,
        height: 180,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: widget.theme.onSurface.withValues(alpha: 0.3)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: widget.theme.onSurface.withValues(alpha: 0.3),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              primary,
              style: TextStyle(
                color: widget.theme.onSurface,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              primaryLabel,
              style: TextStyle(
                color: widget.theme.onSurface.withValues(alpha: 0.4),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      secondary,
                      style: TextStyle(
                        color: widget.theme.onSurface.withValues(alpha: 0.9),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (secondaryLabel.isNotEmpty)
                      Text(
                        secondaryLabel,
                        style: TextStyle(
                          color: widget.theme.onSurface.withValues(alpha: 0.4),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        color: widget.theme.onSurface.withValues(alpha: 0.6),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );

  Widget _buildDetailsList({
    required IconData icon,
    required String title,
    required List<_DetailInfoRow> items,
  }) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.white38),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: widget.theme.onSurface.withValues(alpha: 0.7),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Text(
                      item.key,
                      style: TextStyle(
                        color: widget.theme.onSurface.withValues(alpha: 0.3),
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    if (item.isBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: widget.theme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.value,
                          style: TextStyle(
                            color: widget.theme.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else
                      Text(
                        item.value,
                        style: TextStyle(
                          color: widget.theme.onSurface.withValues(alpha: 0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              )),
        ],
      );
}

class _DetailInfoRow {
  _DetailInfoRow(this.key, this.value, {this.isBadge = false});
  final String key;
  final String value;
  final bool isBadge;
}
