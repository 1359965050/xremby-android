import 'dart:async';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/details/presentation/utils/item_navigation_helper.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/cards/horizontal_playback_card.dart';
import 'package:xremby/shared/theme/theme_manager.dart';


enum RecordSection {
  history,
  favorite;

  String label(AppLocalizations l10n) => switch (this) {
    RecordSection.history => l10n.recordHistoryTab,
    RecordSection.favorite => l10n.favorites,
  };
}



class RecordPage extends StatefulWidget {
  const RecordPage({super.key});

  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<RecordPage> {
  RecordSection _currentSection = RecordSection.history;
  List<EmbyItem>? _items;
  bool _isLoading = true;
  String? _error;
  
  // 用于流式更新的订阅器
  StreamSubscription<List<EmbyItem>>? _streamSubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    super.dispose();
  }

  void _loadData() {
    if (!mounted) return;
    
    // 取消之前的订阅
    _streamSubscription?.cancel();

    // 如果已经有数据，则不显示全屏加载（即静默刷新）
    setState(() {
      if (_items == null) {
        _isLoading = true;
      }
      _error = null;
    });

    final stream = _currentSection == RecordSection.history
        ? locator.embyRepository.getPlaybackRecordsStream()
        : locator.embyRepository.getFavoriteItemsStream();

    _streamSubscription = stream.listen(
      (items) {
        if (mounted) {
          setState(() {
            _items = items;
            _isLoading = false;
          });
        }
      },
      onError: (Object e) {
        if (mounted) {
          setState(() {
            _error = e.toString();
            _isLoading = false;
          });
        }
      },
    );
  }

  Future<void> _handleRefresh() async {
    // 强制触发一次网络刷新通知
    final userId = locator.authService.userId;
    if (userId != null) {
       // 通过 Repository 通知流重新触发网络请求
       // 注意：Repository 中的 refreshStream 监听了路径前缀
       locator.embyRepository.clearCache(); // 或者更精细的清理
       _loadData();
    }
  }

  void _onSectionChanged(RecordSection section) {
    if (_currentSection == section) return;
    setState(() {
      _currentSection = section;
      _items = null; // 切换 Tab 时清空数据以便展示 Loading
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return Column(
      children: [
        SizedBox(height: topPadding),
        _buildHeader(),
        // 内容区
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _buildContent(),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final theme = locator<ThemeManager>().current;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Text(
            _currentSection.label(l10n),
            style: theme.titleStyle.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: RecordSection.values.map((section) {
                  final isSelected = _currentSection == section;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _onSectionChanged(section),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: theme.primary.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          section.label(l10n),
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : theme.onSurface.withValues(alpha: 0.5),
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading && (_items == null || _items!.isEmpty)) {
      return _buildLoadingGrid();
    }
    if (_error != null) {
      return RefreshIndicator(
        onRefresh: _handleRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: _buildErrorView(),
          ),
        ),
      );
    }

    if (_items == null || _items!.isEmpty) {
      return RefreshIndicator(
        onRefresh: _handleRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: _buildEmptyView(),
          ),
        ),
      );
    }
    return RefreshIndicator(
      key: ValueKey('refresh_${_currentSection.name}'),
      onRefresh: _handleRefresh,
      child: _buildTimeline(),
    );
  }

  Widget _buildLoadingGrid() => ListView.separated(
    key: ValueKey('loading_${_currentSection.name}'),
    padding: const EdgeInsets.all(16),
    itemCount: 8,
    separatorBuilder: (context, index) => const SizedBox(height: 12),
    itemBuilder: (context, index) => Container(
      height: 104,
      decoration: BoxDecoration(
        color: locator<ThemeManager>().current.surface.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );

  Widget _buildTimeline() => CustomScrollView(
    key: ValueKey('list_${_currentSection.name}'),
    physics: const AlwaysScrollableScrollPhysics(
      parent: BouncingScrollPhysics(),
    ),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildItemCard(context, _items![index]),
            ),
            childCount: _items!.length,
          ),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 80)),
    ],
  );

  Widget _buildErrorView() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      key: const ValueKey('error'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(_error ?? l10n.loadFailed, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _handleRefresh,
            child: Text(l10n.retry),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    final l10n = AppLocalizations.of(context)!;
    final message = switch (_currentSection) {
      RecordSection.history => l10n.noPlayHistory,
      RecordSection.favorite => l10n.noFavoritesContent,
    };
    return Center(
      key: ValueKey('empty_${_currentSection.name}'),
      child: Text(
        message,
        style: const TextStyle(color: Colors.white38, fontSize: 16),
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, EmbyItem item) =>
      HorizontalPlaybackCard(
        item: item,
        showProgress: _currentSection == RecordSection.history,
        // 如果是收藏或追剧，点击跳转至详情页，且不一定是播放记录逻辑
        onTap: () async {
          if (!context.mounted) return;

          await ItemNavigationHelper.pushItemDetail(
            context,
            item,
            heroTag: '${item.id}_${_currentSection.name}',
          );

          if (!mounted) return;
          // 返回后触发静默刷新（由于有 Stream 监听，UI 会自动更新）
          _handleRefresh();
        },
      );
}
