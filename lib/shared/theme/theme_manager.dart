import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/utils/logger.dart';

class ThemeManager extends ChangeNotifier with WidgetsBindingObserver {
  ThemeManager() {
    loadSettings();
    WidgetsBinding.instance.addObserver(this);
  }

  // --- 主题列表 ---
  final List<AppTheme> _availableThemes = [
    AppleLightTheme(), // 白天 (index 0)
    AppleDarkTheme(),  // 黑夜 (index 1)
  ];

  ThemeMode _themeMode = ThemeMode.dark;
  late AppTheme _currentTheme = _availableThemes[1];

  // --- 方法 ---

  @override
  void didChangePlatformBrightness() {
    if (_themeMode == ThemeMode.system) {
      _updateCurrentThemeBySystem();
      notifyListeners();
    }
  }

  void _updateCurrentThemeBySystem() {
    final brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    _currentTheme = brightness == Brightness.dark
        ? AppleDarkTheme()
        : AppleLightTheme();
  }

  void _updateThemeMode() {
    if (_themeMode == ThemeMode.system) {
      _updateCurrentThemeBySystem();
    } else {
      _currentTheme = (_themeMode == ThemeMode.dark)
          ? AppleDarkTheme()
          : AppleLightTheme();
    }
  }

  // Getters
  AppTheme get current => _currentTheme;
  ThemeMode get themeMode => _themeMode;
  ThemeData get themeData => _currentTheme.themeData;
  List<AppTheme> get availableThemes => List.unmodifiable(_availableThemes);

  @override
  void notifyListeners() {
    super.notifyListeners();
    updateSystemUiOverlayStyle();
  }

  /// 强制更新系统 UI 状态栏与导航栏样式
  void updateSystemUiOverlayStyle() {
    final isDark = current.isDark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }

  /// 设置主题模式 (白天/黑夜/系统)
  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      _updateThemeMode();
      _saveSettings();
      notifyListeners();
    }
  }

  // 通过 ID 切换主题
  void switchThemeById(String id) {
    if (id == 'ios_light') {
      setThemeMode(ThemeMode.light);
    } else if (id == 'ios_dark') {
      setThemeMode(ThemeMode.dark);
    }
  }

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedModeIndex = prefs.getInt('theme_mode_index');
      if (savedModeIndex != null) {
        _themeMode = ThemeMode.values[savedModeIndex];
      } else {
        final savedThemeId = prefs.getString('theme_id');
        if (savedThemeId == 'ios_dark') {
          _themeMode = ThemeMode.dark;
        }
      }

      _updateThemeMode();
      notifyListeners();
    } catch (e) {
      LogService().e('加载主题设置失败', error: e, tag: 'ThemeManager');
    }
  }

  // 持久化设置
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_mode_index', _themeMode.index);
    await prefs.setString('theme_id', _currentTheme.id);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
