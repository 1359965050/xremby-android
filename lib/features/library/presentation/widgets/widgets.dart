import 'package:flutter/material.dart';
import 'package:xremby/features/library/data/models/library_filter.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 媒体库筛选/排序底部弹出菜单
class LibraryFilterSheet extends StatefulWidget {
  const LibraryFilterSheet({
    super.key,
    required this.currentFilter,
    this.availableYears = const [],
    this.availableGenres = const [],
  });

  final LibraryFilterState currentFilter;
  final List<int> availableYears;
  final List<String> availableGenres;

  /// 显示筛选弹窗并返回新的筛选状态
  static Future<LibraryFilterState?> show(
    BuildContext context, {
    required LibraryFilterState currentFilter,
    List<int> availableYears = const [],
    List<String> availableGenres = const [],
  }) => showModalBottomSheet<LibraryFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => LibraryFilterSheet(
      currentFilter: currentFilter,
      availableYears: availableYears,
      availableGenres: availableGenres,
    ),
  );

  @override
  State<LibraryFilterSheet> createState() => _LibraryFilterSheetState();
}

class _LibraryFilterSheetState extends State<LibraryFilterSheet> {
  late LibraryFilterState _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.currentFilter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeManager().current;
    final mediaQuery = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.7),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 顶部把手
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.onSurface.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // 标题栏
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('筛选与排序', style: theme.titleStyle),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _filter = const LibraryFilterState(); // 重置为默认
                    });
                  },
                  child: Text('重置', style: TextStyle(color: theme.primary)),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // 内容区域
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 排序方式
                  _buildSectionTitle('排序方式', theme),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: LibrarySortBy.values.map((sort) {
                      final isSelected = _filter.sortBy == sort;
                      return ChoiceChip(
                        label: Text(sort.label),
                        selected: isSelected,
                        onSelected: (_) => setState(() {
                          _filter = _filter.copyWith(sortBy: sort);
                        }),
                        selectedColor: theme.primary.withValues(alpha: 0.2),
                        labelStyle: TextStyle(
                          color: isSelected ? theme.primary : theme.onSurface,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // 排序方向
                  _buildSectionTitle('排序方向', theme),
                  const SizedBox(height: 8),
                  Row(
                    children: SortOrder.values.map((order) {
                      final isSelected = _filter.sortOrder == order;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                order == SortOrder.ascending
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                size: 16,
                                color: isSelected
                                    ? theme.primary
                                    : theme.onSurface,
                              ),
                              const SizedBox(width: 4),
                              Text(order.label),
                            ],
                          ),
                          selected: isSelected,
                          onSelected: (_) => setState(() {
                            _filter = _filter.copyWith(sortOrder: order);
                          }),
                          selectedColor: theme.primary.withValues(alpha: 0.2),
                          labelStyle: TextStyle(
                            color: isSelected ? theme.primary : theme.onSurface,
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  // 年份筛选 (如果有可用年份)
                  if (widget.availableYears.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSectionTitle('年份', theme),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.availableYears.map((year) {
                        final isSelected = _filter.years.contains(year);
                        return FilterChip(
                          label: Text(year.toString()),
                          selected: isSelected,
                          onSelected: (selected) => setState(() {
                            final newYears = List<int>.from(_filter.years);
                            if (selected) {
                              newYears.add(year);
                            } else {
                              newYears.remove(year);
                            }
                            _filter = _filter.copyWith(years: newYears);
                          }),
                          selectedColor: theme.primary.withValues(alpha: 0.2),
                        );
                      }).toList(),
                    ),
                  ],

                  // 类型筛选 (如果有可用类型)
                  if (widget.availableGenres.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSectionTitle('类型', theme),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.availableGenres.map((genre) {
                        final isSelected = _filter.genres.contains(genre);
                        return FilterChip(
                          label: Text(genre),
                          selected: isSelected,
                          onSelected: (selected) => setState(() {
                            final newGenres = List<String>.from(
                              _filter.genres,
                            );
                            if (selected) {
                              newGenres.add(genre);
                            } else {
                              newGenres.remove(genre);
                            }
                            _filter = _filter.copyWith(genres: newGenres);
                          }),
                          selectedColor: theme.primary.withValues(alpha: 0.2),
                        );
                      }).toList(),
                    ),
                  ],

                  // 最低评分
                  const SizedBox(height: 16),
                  _buildSectionTitle('最低评分', theme),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: _filter.minRating ?? 0,
                          max: 10,
                          divisions: 20,
                          label: _filter.minRating?.toStringAsFixed(1) ?? '不限',
                          activeColor: theme.primary,
                          onChanged: (value) {
                            setState(() {
                              _filter = _filter.copyWith(
                                minRating: value > 0 ? value : null,
                                clearMinRating: value <= 0,
                              );
                            });
                          },
                        ),
                      ),
                      SizedBox(
                        width: 50,
                        child: Text(
                          _filter.minRating?.toStringAsFixed(1) ?? '不限',
                          style: theme.tabUnselectedStyle,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 底部按钮
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, _filter),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('应用', style: TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, AppTheme theme) => Text(
    title,
    style: theme.tabUnselectedStyle.copyWith(
      fontWeight: FontWeight.w600,
      fontSize: 14,
    ),
  );
}
