import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/details/presentation/utils/item_navigation_helper.dart';
import 'package:xremby/features/home/presentation/home_ui_delegate.dart';
import 'package:xremby/features/home/presentation/manager/home_bloc.dart';
import 'package:xremby/features/home/presentation/manager/home_event.dart';
import 'package:xremby/features/home/presentation/manager/home_state.dart';
import 'package:xremby/features/home/presentation/mobile/home_mobile_view.dart';
import 'package:xremby/features/library/presentation/pages/library_page.dart';
import 'package:xremby/features/player/presentation/pages/player_page.dart';

/// 移动端首页 (Android 专属)
/// 
/// 彻底移除了桌面端适配逻辑，专注于触控交互与 8px 布局。
class MobileHomePage extends StatefulWidget {
  const MobileHomePage({super.key});

  @override
  State<MobileHomePage> createState() => _MobileHomePageState();
}

class _MobileHomePageState extends State<MobileHomePage> with AutomaticKeepAliveClientMixin {
  DateTime? _lastPressedAt;
  
  @override
  bool get wantKeepAlive => true;

  Future<void> _handleItemTap(BuildContext context, EmbyItem item, {String? heroTag}) async {
    if (!mounted) return;
    final homeBloc = context.read<HomeBloc>();

    if (['Movie', 'Series', 'Episode', 'Video'].contains(item.type)) {
      await ItemNavigationHelper.pushItemDetail(
        context,
        item,
        heroTag: heroTag ?? '_home',
      );
    } else {
      final String collectionType = item.collectionType ?? 'folders';
      if (!context.mounted) return;
      await AppRouter.push<void>(
        context,
        LibraryPage(
          parentId: item.id,
          title: item.name,
          collectionType: collectionType,
        ),
      );
    }
    if (!mounted) return;
    homeBloc.add(const HomeRefreshRequested(isSilent: true));
  }

  Future<void> _handlePlayNow(BuildContext context, EmbyItem item, {String? heroTag}) async {
    if (!mounted) return;
    final homeBloc = context.read<HomeBloc>();

    if (['Movie', 'Episode', 'Video'].contains(item.type)) {
      if (!context.mounted) return;
      await AppRouter.push<void>(
        context,
        PlayerPage(item),
      );
      if (!mounted) return;
      homeBloc.add(const HomeRefreshRequested(isSilent: true));
    } else if (item.type == 'Series') {
      try {
        final nextUpMap = await locator.embyRepository.getNextUp(item.id);
        if (nextUpMap != null && context.mounted) {
          final targetEpisode = EmbyItem.fromJson(nextUpMap);
          if (!mounted) return;
          await AppRouter.push<void>(
            context,
            PlayerPage(targetEpisode),
          );
          if (!mounted) return;
          homeBloc.add(const HomeRefreshRequested(isSilent: true));
          return;
        }
      } catch (_) {}
      if (!mounted) return;
      homeBloc.add(const HomeRefreshRequested(isSilent: true));
    } else {
      await _handleItemTap(context, item, heroTag: heroTag);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return BlocProvider(
      create: (context) => locator.homeBloc..add(HomeStarted()),
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          final bloc = context.read<HomeBloc>();
          final snapshot = state.snapshot;
          
          final delegate = HomeUIDelegate(
            snapshotStream: bloc.stream.map((s) => s.snapshot),
            currentSnapshot: snapshot,
            shouldLoadLatest: true,
            latestItemsNotifiers: const {},
            libraryTotalCountNotifiers: const {},
            loadLatestForLibrary: (_) {}, 
            handleItemTap: (item, {heroTag}) => _handleItemTap(context, item, heroTag: heroTag),
            handlePlayNow: (item, {heroTag}) => _handlePlayNow(context, item, heroTag: heroTag),
            onRefresh: ({forceRefresh = false}) async => bloc.add(const HomeRefreshRequested()),
          );

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              final now = DateTime.now();
              if (_lastPressedAt == null || now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
                _lastPressedAt = now;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('再按一次退出应用'),
                    duration: Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } else {
                SystemNavigator.pop();
              }
            },
            child: HomeMobileView(delegate: delegate),
          );
        },
      ),
    );
  }
}
