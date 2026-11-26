import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/library/data/models/library_filter.dart';
import 'package:xremby/features/library/presentation/manager/library_bloc.dart';
import 'package:xremby/features/library/presentation/manager/library_event.dart';
import 'package:xremby/features/library/presentation/manager/library_state.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 媒体库排序按钮 - iOS 风格胶囊设计
class LibrarySortButton extends StatefulWidget {
  const LibrarySortButton({super.key});

  @override
  State<LibrarySortButton> createState() => _LibrarySortButtonState();
}

class _LibrarySortButtonState extends State<LibrarySortButton> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _isMenuOpen = false;

  @override
  void dispose() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  void _toggleMenu() {
    if (!mounted) return;
    if (_isMenuOpen) {
      _hideMenu();
    } else {
      _showMenu();
    }
  }

  void _showMenu() {
    if (!mounted || _isMenuOpen) return;
    
    final bloc = context.read<LibraryBloc>();

    _overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // 点击背景关闭菜单
          Positioned.fill(
            child: GestureDetector(
              onTap: _hideMenu,
              behavior: HitTestBehavior.opaque,
              child: Container(color: Colors.transparent),
            ),
          ),
          Positioned(
            width: 200,
            child: CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: const Offset(-120, 40), // 向上偏移一些以贴合按钮
              child: Material(
                color: Colors.transparent,
                child: LibrarySortDropdown(
                  onClose: _hideMenu,
                  bloc: bloc,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    setState(() => _isMenuOpen = true);
  }

  void _hideMenu() {
    if (_overlayEntry != null) {
      _overlayEntry?.remove();
      _overlayEntry = null;
      if (mounted) {
        setState(() => _isMenuOpen = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<LibraryBloc, LibraryState>(
        buildWhen: (prev, curr) => prev.filter != curr.filter,
        builder: (context, state) {
          final theme = locator<ThemeManager>().current;
          final sortBy = state.filter.sortBy;
          final isAsc = state.filter.sortOrder == SortOrder.ascending;

          return CompositedTransformTarget(
            link: _layerLink,
            child: GestureDetector(
              onTap: _toggleMenu,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _isMenuOpen
                      ? theme.primary.withValues(alpha: 0.15)
                      : theme.onSurface.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isMenuOpen
                        ? theme.primary.withValues(alpha: 0.3)
                        : Colors.white.withValues(alpha: 0.05),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sort_rounded,
                      size: 16,
                      color: _isMenuOpen
                          ? theme.primary
                          : theme.onSurface.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      sortBy.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _isMenuOpen
                            ? theme.primary
                            : theme.onSurface.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      duration: const Duration(milliseconds: 200),
                      turns: isAsc ? 0 : 0.5,
                      child: Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 18,
                        color: _isMenuOpen
                            ? theme.primary
                            : theme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

/// 媒体库排序下拉菜单 - 采用 IOSBlurContainer 实现极致毛玻璃感
class LibrarySortDropdown extends StatelessWidget {
  const LibrarySortDropdown({
    super.key,
    required this.onClose,
    required this.bloc,
  });

  final VoidCallback onClose;
  final LibraryBloc bloc;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface, // 完全不透光
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(8),
      child: BlocBuilder<LibraryBloc, LibraryState>(
        bloc: bloc,
        builder: (context, state) {
          final themeInner = locator<ThemeManager>().current;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  '排序依据',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: themeInner.onSurface.withValues(alpha: 0.4),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              ...LibrarySortBy.values.map((option) {
                final isSelected = state.filter.sortBy == option;
                return _buildOptionItem(context, themeInner, option, isSelected, state);
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOptionItem(
    BuildContext context,
    AppTheme theme,
    LibrarySortBy option,
    bool isSelected,
    LibraryState state,
  ) =>
      Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            LibraryFilterState newFilter;
            if (isSelected) {
              // 再次点击同一项，翻转顺序
              newFilter = state.filter.copyWith(
                sortOrder: state.filter.sortOrder == SortOrder.ascending
                    ? SortOrder.descending
                    : SortOrder.ascending,
              );
            } else {
              // 点击新项，默认降序（通常符合媒体库使用习惯）
              newFilter = state.filter.copyWith(
                sortBy: option,
                sortOrder: SortOrder.descending,
              );
            }
            bloc.add(LibraryFilterChanged(newFilter));
            onClose();
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? theme.primary : theme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                if (isSelected) ...[
                  Icon(
                    state.filter.sortOrder == SortOrder.ascending
                        ? Icons.north_rounded
                        : Icons.south_rounded,
                    size: 14,
                    color: theme.primary.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: theme.primary,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}
