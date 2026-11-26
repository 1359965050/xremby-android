import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/home/models/home_view_snapshot.dart';

class HomeUIDelegate {

  const HomeUIDelegate({
    required this.snapshotStream,
    required this.currentSnapshot,
    required this.shouldLoadLatest,
    required this.latestItemsNotifiers, 
    required this.libraryTotalCountNotifiers, 
    required this.loadLatestForLibrary,
    required this.handleItemTap,
    required this.handlePlayNow,
    required this.onRefresh,
  });

  /// 首页当前快照 (同步初始值)
  final HomeViewSnapshot currentSnapshot;

  /// 首页聚合快照流
  final Stream<HomeViewSnapshot> snapshotStream;
  
  final bool shouldLoadLatest;
  final Map<String, ValueNotifier<List<EmbyItem>?>> latestItemsNotifiers;
  final Map<String, ValueNotifier<int>> libraryTotalCountNotifiers;
  final void Function(EmbyItem) loadLatestForLibrary;
  final void Function(EmbyItem, {String? heroTag}) handleItemTap;
  final void Function(EmbyItem, {String? heroTag}) handlePlayNow;
  final Future<void> Function({bool forceRefresh}) onRefresh;
}
