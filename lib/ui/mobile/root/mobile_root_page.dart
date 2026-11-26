import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/notifications/ui_notifications.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/features/home/presentation/mobile/home_page.dart';
import 'package:xremby/features/records/presentation/pages/record_page.dart';
import 'package:xremby/features/search/presentation/pages/mobile_search_page.dart';
import 'package:xremby/features/server/presentation/pages/server_list_page.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/pages/settings_page.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/components/navigation/mobile_bottom_nav.dart';
import 'package:xremby/shared/modules/lazy_page.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/ui/mobile/core/mobile_background.dart';

/// 移动端根页面 (Android 优化)
///
/// 遵循 8px 原理，保持底部导航与手势优化逻辑。
class MobileRootPage extends StatefulWidget {
  const MobileRootPage({super.key});

  @override
  State<MobileRootPage> createState() => _MobileRootPageState();
}

class _MobileRootPageState extends State<MobileRootPage> {
  late final ValueNotifier<int> _currentIndexNotifier;
  final ValueNotifier<bool> _isNavigationVisible = ValueNotifier<bool>(true);
  OverlayEntry? _searchOverlayEntry;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _currentIndexNotifier = ValueNotifier<int>(0);

    _pages = [
      LazyPage(
        pageBuilder: (context) => const MobileHomePage(),
        cacheKey: 'home',
      ),
      LazyPage(
        pageBuilder: (context) => const RecordPage(),
        cacheKey: 'records',
      ),
      LazyPage(
        pageBuilder: (context) => const ServerListPage(),
        cacheKey: 'server',
      ),
      LazyPage(
        pageBuilder: (context) => const SettingsPage(),
        cacheKey: 'settings',
      ),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUpdateOnStartup();
      _checkHwDecFallbackOnStartup();
    });
  }

  void _checkUpdateOnStartup() {
    if (!mounted) return;
    final settingsCubit = locator<SettingsCubit>();
    if (settingsCubit.state.isAutoCheckUpdateEnabled) {
      locator.updateService.checkAndShowUpdateDialog(context, showNoUpdateToast: false);
    }
  }

  void _checkHwDecFallbackOnStartup() {
    if (!mounted) return;
    final settingsCubit = locator<SettingsCubit>();
    if (settingsCubit.state.showHwDecFallbackWarning) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('检测到硬解兼容性问题，已自动切换为安全模式'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      settingsCubit.clearHwDecFallbackWarning();
    }
  }

  @override
  void dispose() {
    _currentIndexNotifier.dispose();
    _isNavigationVisible.dispose();
    _searchOverlayEntry?.remove();
    _searchOverlayEntry = null;
    super.dispose();
  }

  void _onNavigation(int index) {
    if (index == _currentIndexNotifier.value) return;
    _isNavigationVisible.value = true;
    _currentIndexNotifier.value = index;
  }

  void _showSearchOverlay() {
    // 移动端改为全屏页面跳转
    AppRouter.push<void>(context, const MobileSearchPage());
  }

  Widget _buildSearchButton(AppTheme theme) => GestureDetector(
    onTap: _showSearchOverlay,
    behavior: HitTestBehavior.opaque,
    child: LiquidGlassContainer(
      width: 48,
      height: 48,
      blurSigma: 0.0,
      shape: BoxShape.circle,
      backgroundColor: theme.liquidGlassColor.withValues(alpha: 0.94),
      borderColor: theme.onSurface.withValues(alpha: 0.1),
      child: Icon(Icons.search_rounded, color: theme.onSurface, size: 24),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: locator<ThemeManager>(),
    builder: (context, _) {
      final theme = locator<ThemeManager>().current;
      return BlocBuilder<SettingsCubit, SettingsState>(
        bloc: locator<SettingsCubit>(),
        builder: (context, settings) {
          final hasServers = locator.serverManager.hasServers;

          if (!hasServers) {
            return const ServerListPage();
          }

          return Scaffold(
            extendBodyBehindAppBar: true,
            extendBody: true,
            backgroundColor: theme.background,
            body: NotificationListener<Notification>(
              onNotification: (notification) {
                if (notification is ToggleNavigationNotification) {
                  _isNavigationVisible.value = notification.isVisible;
                  return true;
                } else if (notification is SwitchTabNotification) {
                  _onNavigation(notification.index);
                  return true;
                }
                return false;
              },
              child: Stack(
                children: [
                  const Positioned.fill(child: MobileBackground()),
                  Positioned.fill(
                    child: ValueListenableBuilder<int>(
                      valueListenable: _currentIndexNotifier,
                      builder: (context, currentIndex, _) => PopScope(
                        canPop: currentIndex == 0,
                        onPopInvokedWithResult: (didPop, result) {
                          if (didPop) return;
                          _isNavigationVisible.value = true;
                          _currentIndexNotifier.value = 0;
                        },
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: IndexedStack(
                                index: currentIndex,
                                children: _pages,
                              ),
                            ),
                            // 移动端底部导航
                            ValueListenableBuilder<bool>(
                              valueListenable: _isNavigationVisible,
                              builder: (context, isVisible, child) =>
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 300),
                                    left: 0,
                                    right: 0,
                                    bottom: isVisible ? 40 : -100,
                                    child: child!,
                                  ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    MobileBottomNav(
                                      currentIndex: currentIndex,
                                      onInternalNavigation: _onNavigation,
                                      isHistoryEnabled:
                                          !settings.isHistorySectionHidden,
                                    ),
                                    // [UI优化] 当记录模块隐藏（导航栏缩短）时，搜索按钮自动向左靠拢
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOutCubic,
                                      width: settings.isHistorySectionHidden ? 16 : 8,
                                    ),
                                    _buildSearchButton(theme),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
