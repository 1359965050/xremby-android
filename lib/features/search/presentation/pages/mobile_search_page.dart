import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/features/details/presentation/utils/item_navigation_helper.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/cards/poster_card.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/ui/mobile/core/mobile_background.dart';

/// 移动端全屏搜索页面
class MobileSearchPage extends StatefulWidget {
  const MobileSearchPage({super.key});

  @override
  State<MobileSearchPage> createState() => _MobileSearchPageState();
}

class _MobileSearchPageState extends State<MobileSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  List<EmbyItem> _results = [];
  List<String> _history = [];
  bool _isLoading = false;
  Timer? _debounce;
  int _searchToken = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadHistory());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<SharedPreferences> _getPrefs() => locator.isRegistered<SharedPreferences>()
      ? Future.value(locator.sharedPreferences)
      : SharedPreferences.getInstance();

  Future<void> _loadHistory() async {
    final prefs = await _getPrefs();
    if (!mounted) return;
    setState(() {
      _history = prefs.getStringList('search_history') ?? [];
    });
  }

  Future<void> _addToHistory(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return;
    final prefs = await _getPrefs();
    final history = List<String>.from(prefs.getStringList('search_history') ?? []);
    history.remove(normalized);
    history.insert(0, normalized);
    if (history.length > 20) history.removeRange(20, history.length);
    await prefs.setStringList('search_history', history);
    if (mounted) setState(() => _history = history);
  }

  Future<void> _clearHistory() async {
    final prefs = await _getPrefs();
    await prefs.remove('search_history');
    if (mounted) setState(() => _history = []);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchToken++;
    _searchController.clear();
    if (_results.isNotEmpty || _isLoading) {
      setState(() {
        _results = [];
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _searchToken++;
      if (_results.isNotEmpty || _isLoading) {
        setState(() {
          _results = [];
          _isLoading = false;
        });
      }
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) unawaited(_performSearch(trimmed));
    });
  }

  Future<void> _performSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final token = ++_searchToken;
    unawaited(_addToHistory(trimmed));
    setState(() => _isLoading = true);
    try {
      final results = await locator<EmbyRepository>().searchItems(trimmed);
      if (mounted && token == _searchToken) {
        setState(() {
          _results = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && token == _searchToken) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                const Positioned.fill(child: MobileBackground()),
                SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: _buildContent(theme),
                        ),
                      ),
                      _buildSearchHeader(theme),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );

  Widget _buildSearchHeader(AppTheme theme) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: theme.onSurface.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.search,
                      color: theme.onSurface.withValues(alpha: 0.4),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        focusNode: _focusNode,
                        style: TextStyle(color: theme.onSurface, fontSize: 16),
                        cursorColor: theme.primary,
                        decoration: InputDecoration(
                          hintText: AppLocalizations.of(context)!.searchMoviesAndShowsHint,
                          hintStyle: TextStyle(
                            color: theme.onSurface.withValues(alpha: 0.3),
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onChanged: _onSearchChanged,
                        onSubmitted: _performSearch,
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _searchController,
                      builder: (context, value, _) {
                        if (value.text.isEmpty) return const SizedBox.shrink();
                        return GestureDetector(
                          onTap: _clearSearch,
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            color: theme.onSurface.withValues(alpha: 0.2),
                            size: 20,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                AppLocalizations.of(context)!.cancel,
                style: TextStyle(
                  color: theme.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildContent(AppTheme theme) {
    final l10n = AppLocalizations.of(context)!;
    if (_isLoading) {
      return Center(
        child: CupertinoActivityIndicator(color: theme.primary, radius: 14),
      );
    }

    if (_results.isNotEmpty) {
      return _buildSearchResults(theme);
    }

    if (_searchController.text.trim().isNotEmpty && !_isLoading && _results.isEmpty) {
      return _buildEmptyState(l10n.noSearchResults, CupertinoIcons.search_circle, theme);
    }

    if (_history.isEmpty) {
      return _buildEmptyState(l10n.noSearchHistory, CupertinoIcons.time, theme);
    }

    return _buildHistory(theme, l10n);
  }

  Widget _buildEmptyState(String message, IconData icon, AppTheme theme) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 64,
              color: theme.onSurface.withValues(alpha: 0.05),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                color: theme.onSurface.withValues(alpha: 0.3),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );

  Widget _buildHistory(AppTheme theme, AppLocalizations l10n) => ListView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.recentSearches,
                style: TextStyle(
                  color: theme.onSurface.withValues(alpha: 0.4),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: _clearHistory,
                child: Text(
                  l10n.clear,
                  style: TextStyle(
                    color: theme.primary.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: _history.take(10).map((label) => _buildChip(label, theme)).toList(),
          ),
        ],
      );

  Widget _buildChip(String label, AppTheme theme) => GestureDetector(
        onTap: () {
          _debounce?.cancel();
          _searchController.text = label;
          _searchController.selection =
              TextSelection.collapsed(offset: label.length);
          unawaited(_performSearch(label));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: theme.onSurface.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: theme.onSurface.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
        ),
      );

  Widget _buildSearchResults(AppTheme theme) => GridView.builder(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        cacheExtent: 500,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.53,
          crossAxisSpacing: 8,
          mainAxisSpacing: 12,
        ),
        itemCount: _results.length,
        itemBuilder: (context, index) {
          final item = _results[index];
          return PosterCard(
            item: item,
            showDetails: true,
            onTap: () {
              ItemNavigationHelper.pushItemDetail(
                context,
                item,
                heroTag: '${item.id}_mobile_search',
              );
            },
          );
        },
      );
}
