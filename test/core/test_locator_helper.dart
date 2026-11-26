import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/performance_service.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class MockSettingsCubit extends Mock implements SettingsCubit {}

class TestLocatorHelper {
  static void setup() {
    // 彻底重置 locator 并重新注册测试所需的最小依赖集
    locator.reset();
    
    final perf = PerformanceService();
    locator.registerSingleton<PerformanceService>(perf);
    
    final mockTheme = MockThemeManager();
    locator.registerSingleton<ThemeManager>(mockTheme);

    final mockSettings = MockSettingsCubit();
    // 设置默认状态，确保 LiquidGlassContainer 能正常运行
    when(() => mockSettings.state).thenReturn(const SettingsState());
    // 模拟 stream 以支持 context.select
    when(() => mockSettings.stream).thenAnswer((_) => Stream.value(const SettingsState()));
    
    locator.registerSingleton<SettingsCubit>(mockSettings);
  }
}

class MockThemeManager extends ChangeNotifier implements ThemeManager {
  @override
  AppTheme get current => AppleLightTheme();

  @override
  ThemeData get themeData => current.themeData;

  @override
  Future<void> loadSettings() async {}

  @override
  void updateSystemUiOverlayStyle() {}

  double get liquidGlassBlurSigma => 20.0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
