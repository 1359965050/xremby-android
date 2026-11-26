import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/home/presentation/home_ui_delegate.dart';
import 'package:xremby/features/home/presentation/widgets/home_latest_section.dart';
import 'package:xremby/features/home/presentation/widgets/home_reactive_wrapper.dart';

/// 首页“最新内容”媒体库板块封装容器
/// 
/// 独立负责监听特定库的最新项与总数变化，隔离重绘影响，简化父视图逻辑。
class HomeLatestLibrarySection extends StatelessWidget {
  const HomeLatestLibrarySection({
    super.key,
    required this.libraryId,
    required this.delegate,
    this.horizontalPadding = 16.0,
  });

  final String libraryId;
  final HomeUIDelegate delegate;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) => HomeReactiveWrapper<Map<String, dynamic>>(
        snapshotStream: delegate.snapshotStream,
        initialData: {
          'lib': delegate.currentSnapshot.librariesMap[libraryId],
          'items': delegate.currentSnapshot.latestItems[libraryId],
          'count': delegate.currentSnapshot.totalCounts[libraryId],
        },
        selector: (s) => {
          'lib': s.librariesMap[libraryId],
          'items': s.latestItems[libraryId],
          'count': s.totalCounts[libraryId],
        },
        builder: (context, data) {
          final lib = data['lib'] as EmbyItem?;
          final items = data['items'] as List<EmbyItem>?;
          final count = data['count'] as int?;

          // 如果库信息尚未加载，展示带占位标题的骨架屏，但不应屏蔽已加载的项目
          // 如果库信息尚未加载，尽量从项目详情中提取基础信息
          if (lib == null) {
            String fallbackName = '...';
            if (items != null && items.isNotEmpty) {
               // 某些情况下可以通过第一个项推断分类 (虽然不完全准确，但比 "..." 好)
               fallbackName = items.first.seriesName ?? '最新内容';
            }
            
            return HomeLatestSection(
              library: EmbyItem(id: libraryId, name: fallbackName, type: 'CollectionFolder'),
              items: items, // 使用真实的项目列表，不再强制设为 null
              totalCount: count ?? 0,
              isMobile: true,
              horizontalPadding: horizontalPadding,
              onLoadLatest: delegate.loadLatestForLibrary,
              onItemTap: delegate.handleItemTap,
              onItemPlay: delegate.handlePlayNow,
            );
          }

          return HomeLatestSection(
            library: lib,
            items: items,
            totalCount: count,
            isMobile: true,
            horizontalPadding: horizontalPadding,
            onLoadLatest: delegate.loadLatestForLibrary,
            onItemTap: delegate.handleItemTap,
            onItemPlay: delegate.handlePlayNow,
          );
        },
      );
}
