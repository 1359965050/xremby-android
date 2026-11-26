import 'package:flutter/material.dart';
import 'package:xremby/features/details/logic/details_state.dart';
import 'package:xremby/shared/theme/app_theme.dart';

/// 详情页描述文字组件 (支持展开/收起)
class DetailDescription extends StatefulWidget {
  const DetailDescription({
    super.key, 
    required this.state,
    required this.theme,
  });

  final DetailsState state;
  final AppTheme theme;

  @override
  State<DetailDescription> createState() => _DetailDescriptionState();
}

class _DetailDescriptionState extends State<DetailDescription> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.state.fullItem ?? widget.state.rootItem;
    final overview = item.overview;
    if (overview == null || overview.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Text(
            overview,
            key: ValueKey('desc-${item.id}-$_isExpanded'),
            style: TextStyle(
              color: widget.theme.onSurface.withValues(alpha: 0.75),
              fontSize: 14,
              height: 1.6,
              letterSpacing: 0.2,
            ),
            maxLines: _isExpanded ? 100 : 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isExpanded ? '收起' : '展开更多',
                style: TextStyle(
                  color: widget.theme.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: widget.theme.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
