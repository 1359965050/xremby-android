import 'package:flutter/material.dart';

import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/data/services/media_matcher_service.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 媒体匹配界面
/// 提供侧边对比的匹配选择体验
class MediaMatcherScreen extends StatefulWidget {
  const MediaMatcherScreen({
    super.key,
    required this.reference,
    required this.onMatchSelected,
  });

  final ReferenceInfo reference;
  final void Function(String embyId) onMatchSelected;

  @override
  State<MediaMatcherScreen> createState() => _MediaMatcherScreenState();
}

class _MediaMatcherScreenState extends State<MediaMatcherScreen> {
  final MediaMatcherService _matcherService = locator<MediaMatcherService>();
  final TextEditingController _searchController = TextEditingController();

  List<MatchResult> _results = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _typeFilter;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.reference.displayName;
    _performSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await _matcherService.searchAndScore(
        reference: widget.reference,
        query: query,
        typeFilter: _typeFilter,
      );

      if (mounted) {
        setState(() {
          _results = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        setState(() {
          _errorMessage = '${l10n.error}: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final theme = locator<ThemeManager>().current;
    final l10n = AppLocalizations.of(context)!;

    return Dialog(
      backgroundColor: theme.surface,
      insetPadding: const EdgeInsets.all(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.surface,
              theme.surfaceVariant.withValues(alpha: 0.8),
            ],
          ),
        ),
        child: SizedBox(
          width: screenWidth * 0.95,
          height: MediaQuery.sizeOf(context).height * 0.85,
          child: Column(
            children: [
              _buildHeader(theme, l10n),
              Expanded(
                child: Column(
                  children: [
                    SizedBox(height: 160, child: _buildReferencePanel(theme, l10n)),
                    Divider(height: 1, color: theme.onSurface.withValues(alpha: 0.1)),
                    Expanded(child: _buildSearchPanel(theme, l10n)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppTheme theme, AppLocalizations l10n) => DecoratedBox(
    decoration: BoxDecoration(
      color: theme.onSurface.withValues(alpha: 0.05),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(Icons.link, color: theme.primary, size: 24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.mediaMatcherTitle,
                  style: theme.titleStyle.copyWith(fontSize: 20),
                ),
                Text(
                  l10n.mediaMatcherSubtitle,
                  style: TextStyle(color: theme.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: theme.onSurfaceVariant),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    ),
  );

  Widget _buildReferencePanel(AppTheme theme, AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              l10n.referenceInfo,
              style: TextStyle(
                color: theme.accent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 海报
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 80,
                    height: 120,
                    child: widget.reference.posterUrl != null
                        ? Image.network(
                            widget.reference.posterUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.movie,
                              color: theme.onSurfaceVariant,
                              size: 32,
                            ),
                          )
                        : Icon(Icons.movie, color: theme.onSurfaceVariant, size: 32),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // 信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.reference.displayName,
                      style: TextStyle(
                        color: theme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    if (widget.reference.year != null)
                      _buildInfoChip(
                        Icons.calendar_today,
                        '${widget.reference.year}',
                        theme,
                      ),
                    if (widget.reference.episodeCount != null)
                      _buildInfoChip(
                        Icons.video_library,
                        l10n.episodesCount(widget.reference.episodeCount!),
                        theme,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildInfoChip(IconData icon, String text, AppTheme theme) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: theme.onSurface.withValues(alpha: 0.7), fontSize: 13)),
      ],
    ),
  );

  Widget _buildSearchPanel(AppTheme theme, AppLocalizations l10n) => Column(
    children: [
      // 搜索栏
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 搜索框
            TextField(
              controller: _searchController,
              style: TextStyle(color: theme.onSurface),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                hintStyle: TextStyle(color: theme.onSurfaceVariant),
                filled: true,
                fillColor: theme.onSurface.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: Icon(Icons.search, color: theme.onSurfaceVariant),
                suffixIcon: IconButton(
                  icon: Icon(Icons.arrow_forward, color: theme.primary),
                  onPressed: _performSearch,
                ),
              ),
              onSubmitted: (_) => _performSearch(),
            ),
            const SizedBox(height: 12),
            // 过滤器
            Row(
              children: [
                _buildFilterChip(l10n.filterAll, null, theme),
                const SizedBox(width: 8),
                _buildFilterChip(l10n.filterSeries, 'Series', theme),
                const SizedBox(width: 8),
                _buildFilterChip(l10n.filterMovies, 'Movie', theme),
              ],
            ),
          ],
        ),
      ),
      // 结果列表
      Expanded(child: _buildResultList(theme, l10n)),
    ],
  );

  Widget _buildFilterChip(String label, String? type, AppTheme theme) {
    final isSelected = _typeFilter == type;
    return GestureDetector(
      onTap: () {
        setState(() => _typeFilter = type);
        _performSearch();
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSelected
              ? theme.primary.withValues(alpha: 0.2)
              : theme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theme.primary : Colors.transparent,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? theme.primary : theme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultList(AppTheme theme, AppLocalizations l10n) {
    if (_isLoading) {
      return AppLoadingIndicator(
        message: l10n.searching,
        showBackground: true,
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.error.withValues(alpha: 0.7)),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: theme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _performSearch,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.onPrimary,
              ),
            ),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 48, color: theme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              l10n.noMatchFound,
              style: TextStyle(color: theme.onSurface, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.modifySearchKeyword,
              style: TextStyle(color: theme.onSurfaceVariant, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _results.length,
      itemBuilder: (context, index) => _buildResultCard(_results[index], theme, l10n),
    );
  }

  Widget _buildResultCard(MatchResult result, AppTheme theme, AppLocalizations l10n) {
    final item = result.embyItem;
    final scoreColor = _getScoreColor(result.level, theme);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scoreColor.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showDetailDialog(result, theme, l10n),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // 海报
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SizedBox(
                    width: 50,
                    height: 75,
                    child: Icon(Icons.movie, color: theme.onSurfaceVariant, size: 24),
                  ),
                ),
                const SizedBox(width: 12),
                // 信息
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: TextStyle(
                          color: theme.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _buildTypeTag(item.type, theme, l10n),
                          if (item.productionYear != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '${item.productionYear}',
                              style: TextStyle(
                                color: theme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (result.reasons.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: result.reasons.map((reason) => DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: theme.accent.withValues(alpha: 0.2)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              child: Text(
                                reason,
                                style: TextStyle(color: theme.accent, fontSize: 10, fontWeight: FontWeight.w500),
                              ),
                            ),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                // 匹配得分
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scoreColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          '${result.scorePercent}%',
                          style: TextStyle(
                            color: scoreColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => widget.onMatchSelected(item.id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: theme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(l10n.select, style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeTag(String type, AppTheme theme, AppLocalizations l10n) {
    final isSeries = type == 'Series';
    final tagColor = isSeries ? theme.primary : theme.secondary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tagColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          isSeries ? l10n.filterSeries : l10n.filterMovies,
          style: TextStyle(
            color: tagColor,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(MatchLevel level, AppTheme theme) {
    switch (level) {
      case MatchLevel.high:
        return Colors.green; // Semantic colors often remain but could be themed
      case MatchLevel.medium:
        return theme.accent;
      case MatchLevel.low:
        return theme.error;
    }
  }

  void _showDetailDialog(MatchResult result, AppTheme theme, AppLocalizations l10n) {
    AppRouter.showPlayerDialog<void>(
      context: context,
      child: AlertDialog(
        backgroundColor: theme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          result.embyItem.name,
          style: TextStyle(color: theme.onSurface),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.matchDetailTitle,
              style: TextStyle(
                color: theme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...result.matchDetails.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key, style: TextStyle(color: theme.onSurfaceVariant, fontSize: 13)),
                    Text(
                      '${(e.value * 100).round()}%',
                      style: TextStyle(
                        color: _getScoreColor(
                          e.value >= 0.85
                              ? MatchLevel.high
                              : e.value >= 0.6
                              ? MatchLevel.medium
                              : MatchLevel.low,
                          theme,
                        ),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (result.reasons.isNotEmpty) ...[
              Divider(color: theme.onSurface.withValues(alpha: 0.1)),
              Text(l10n.coreMatchBasis, style: TextStyle(color: theme.onSurfaceVariant, fontSize: 11)),
              const SizedBox(height: 4),
              Text(
                result.reasons.join(' · '),
                style: const TextStyle(color: Colors.green, fontSize: 12),
              ),
            ],
            Divider(color: theme.onSurface.withValues(alpha: 0.2)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.comprehensiveFit,
                  style: TextStyle(
                    color: theme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${result.scorePercent}%',
                  style: TextStyle(
                    color: _getScoreColor(result.level, theme),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onMatchSelected(result.embyItem.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.primary,
              foregroundColor: theme.onPrimary,
            ),
            child: Text(l10n.selectThis),
          ),
        ],
      ),
    );
  }
}
