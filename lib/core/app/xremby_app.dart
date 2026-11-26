import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/router/app_router.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/ui/mobile/core/global_loading_overlay.dart';
import 'package:xremby/ui/mobile/core/mobile_background.dart';
import 'package:xremby/ui/mobile/root/mobile_root_page.dart';

/// 全局应用的基础组件与路由配置 (移动端专用)
class XrembyApp extends StatelessWidget {
  const XrembyApp({
    super.key,
    this.initFuture,
  });

  final Future<bool>? initFuture;

  @override
      Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
      final themeMgr = locator<ThemeManager>();
      final isDark = themeMgr.current.isDark;
      final systemUiStyle = SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      );

      return BlocProvider.value(
        value: locator<SettingsCubit>(),
        child: MaterialApp(
          navigatorKey: AppRouter.navigatorKey,
          title: 'xremby',
          theme: themeMgr.availableThemes[0].themeData,
          darkTheme: themeMgr.availableThemes[1].themeData,
          themeMode: themeMgr.themeMode,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            scrollbars: false,
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
              PointerDeviceKind.stylus,
            },
          ),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: systemUiStyle.copyWith(
              systemNavigationBarDividerColor: Colors.transparent,
            ),
            child: GlobalLoadingOverlay(child: child!),
          ),
          home: FutureBuilder<bool>(
            future: initFuture,
            builder: (context, snapshot) {
              Widget content;
              if (snapshot.connectionState == ConnectionState.waiting) {
                content = const _SplashLoadingView(key: ValueKey('loading'));
              } else if (snapshot.hasError) {
                content = _ErrorScreen(
                  key: const ValueKey('error'),
                  error: snapshot.error.toString(),
                );
              } else {
                // 直接进入移动端主页
                content = const MobileRootPage(key: ValueKey('mobile_root'));
              }

              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: content,
              );
            },
          ),
        ),
      );
    },
  );
}

class _SplashLoadingView extends StatelessWidget {
  const _SplashLoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Positioned.fill(
              child: MobileBackground(),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoActivityIndicator(
                    radius: 14.0,
                    color: Colors.white54,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            'Initialization Error: $error',
            style: const TextStyle(color: Colors.red),
          ),
        ),
      );
}
