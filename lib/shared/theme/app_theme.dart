import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// --- 1. 主题接口定义 (抽象基类) ---
abstract class AppTheme {
  // 基础标准
  static const double defaultLargeTitleFontSize = 24.0;

  String get name;
  String get id;
  bool get isDark;

  // 基础色板
  Color get primary;
  Color get secondary; // 次要强调色 (通常是粉色/紫色)
  Color get accent; // 点缀色 (金色/亮黄)
  Color get background;
  /// 获取当前主题的主背景色名称（用于设置界面展示）
  String get backgroundName;
  Color get surface;
  Color get surfaceVariant;
  Color get error;

  // 文本颜色
  Color get onPrimary;
  Color get onBackground;
  Color get onSurface;
  Color get onSurfaceVariant;

  // --- 高级视觉属性 ---

  // 主色调渐变
  LinearGradient get primaryGradient;

  // 玻璃态装饰
  BoxDecoration get glassDecoration;

  // 悬浮卡片装饰
  BoxDecoration get floatingCardDecoration;

  // 标题字体样式 (大号、带阴影、科幻风)
  TextStyle get titleStyle;

  // iOS 风格大标题样式 (28px, Extra Bold)
  TextStyle get largeTitleStyle;

  // 背景图片路径 (null 表示使用纯色/动态背景)
  String? get backgroundImage;

  // 顶部栏装饰 (插件/搜索/设置按钮背景)
  BoxDecoration get topBarDecoration;

  BoxDecoration get cardDecoration;

  BoxDecoration get tabDecoration;

  TextStyle get tabSelectedStyle;

  TextStyle get tabUnselectedStyle;

  // --- 液态玻璃 (Liquid Glass) 属性 ---
  /// 液态玻璃背景色（半透明）
  Color get liquidGlassColor;
  /// 液态玻璃边框色（微光）
  Color get liquidGlassBorderColor;
  /// 液态玻璃模糊半径
  double get liquidGlassBlurSigma;

  ThemeData get themeData;

  /// 获取生成的 ThemeData
  ThemeData getThemeData();
}

// --- 3. 「白天」主题实现 (iOS Light Mode) ---
class AppleLightTheme extends AppTheme {
  AppleLightTheme();

  @override
  String get name => '白天';
  @override
  String get id => 'ios_light';
  @override
  bool get isDark => false;

  @override
  Color get primary => const Color(0xFF007AFF); // iOS Blue
  @override
  Color get secondary => const Color(0xFF5856D6); // iOS Purple
  @override
  Color get accent => const Color(0xFFFF9500); // iOS Orange
  @override
  Color get background => const Color(0xFFFFFFFF); // 纯白色背景
  @override
  String get backgroundName => '正白色';
  @override
  Color get surface => const Color(0xFFFFFFFF); // Pure White Surface
  @override
  Color get surfaceVariant => const Color(0xFFF2F2F7); // iOS Default Secondary
  @override
  Color get error => const Color(0xFFFF3B30); // iOS Red

  @override
  Color get onPrimary => Colors.white;
  @override
  Color get onBackground => const Color(0xFF000000); // Black Text
  @override
  Color get onSurface => const Color(0xFF000000);
  @override
  Color get onSurfaceVariant => const Color(0xFF8E8E93); // iOS Secondary Label

  @override
  LinearGradient get primaryGradient => LinearGradient(
    colors: [primary, const Color(0xFF005ECB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  BoxDecoration get glassDecoration => BoxDecoration(
    color: Colors.white.withValues(alpha: 0.7),
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 0.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );

  @override
  BoxDecoration get floatingCardDecoration => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: const Color(0xFFE5E5EA), width: 0.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.08),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );

  @override
  TextStyle get titleStyle => const TextStyle(
    fontSize: AppTheme.defaultLargeTitleFontSize,
    fontWeight: FontWeight.w700,
    color: Colors.black,
    letterSpacing: 0.3,
  );

  @override
  TextStyle get largeTitleStyle => const TextStyle(
    fontSize: AppTheme.defaultLargeTitleFontSize,
    fontWeight: FontWeight.w800,
    color: Colors.black,
    letterSpacing: -0.5,
  );

  @override
  String? get backgroundImage => null;

  @override
  BoxDecoration get topBarDecoration => BoxDecoration(
    color: Colors.white.withValues(alpha: 0.9),
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: const Color(0xFFE5E5EA), width: 0.5),
  );

  @override
  BoxDecoration get cardDecoration => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFE5E5EA), width: 0.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.02),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ],
  );

  @override
  BoxDecoration get tabDecoration => BoxDecoration(
    color: const Color(0xFFE5E5EA).withValues(alpha: 0.8),
    borderRadius: BorderRadius.circular(12),
  );

  @override
  TextStyle get tabSelectedStyle => TextStyle(
    color: primary,
    fontWeight: FontWeight.w600,
    fontSize: 14,
  );

  @override
  TextStyle get tabUnselectedStyle => const TextStyle(
    color: Color(0xFF8E8E93),
    fontWeight: FontWeight.normal,
    fontSize: 14,
  );

  // --- 液态玻璃 ---
  @override
  Color get liquidGlassColor => Colors.white.withValues(alpha: 0.85); // 提高不透明度使其更亮
  @override
  Color get liquidGlassBorderColor => Colors.white.withValues(alpha: 0.5);
  @override
  double get liquidGlassBlurSigma => 16.0; // 稍微降低模糊强度，减少环境色干扰

  @override
  ThemeData getThemeData() =>
      _buildBaseTheme(this, Brightness.light);

  @override
  ThemeData get themeData => getThemeData();
}

// --- 5. 共享的 ThemeData 构建逻辑 ---
ThemeData _buildBaseTheme(AppTheme theme, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final primaryColor = theme.primary;
  
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: theme.background,
    primaryColor: primaryColor,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: primaryColor,
      onPrimary: theme.onPrimary,
      secondary: theme.secondary,
      onSecondary: theme.onPrimary,
      error: theme.error,
      onError: Colors.white,
      surface: theme.surface,
      onSurface: theme.onSurface,
      surfaceContainerHighest: theme.surfaceVariant,
      onSurfaceVariant: theme.onSurfaceVariant,
    ),
    useMaterial3: true,

    // --- 1. AppBar 主题 ---
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: theme.onSurface, size: 24),
      actionsIconTheme: IconThemeData(color: theme.onSurface, size: 24),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: theme.onSurface,
        letterSpacing: -0.5,
      ),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    ),

    // --- 2. 文本主题 ---
    textTheme: TextTheme(
      displayLarge: TextStyle(color: theme.onSurface, fontWeight: FontWeight.bold),
      displayMedium: TextStyle(color: theme.onSurface, fontWeight: FontWeight.bold),
      displaySmall: TextStyle(color: theme.onSurface, fontWeight: FontWeight.bold),
      headlineLarge: TextStyle(color: theme.onSurface, fontWeight: FontWeight.bold),
      headlineMedium: TextStyle(color: theme.onSurface, fontWeight: FontWeight.bold),
      headlineSmall: TextStyle(color: theme.onSurface, fontWeight: FontWeight.bold),
      titleLarge: TextStyle(
        color: theme.onSurface,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
      titleMedium: TextStyle(color: theme.onSurface, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(color: theme.onSurface, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: theme.onSurface),
      bodyMedium: TextStyle(
        color: theme.onSurface,
      ),
      bodySmall: TextStyle(color: theme.onSurfaceVariant),
      labelLarge: TextStyle(color: theme.onSurfaceVariant, fontWeight: FontWeight.w500),
      labelMedium: TextStyle(color: theme.onSurfaceVariant),
      labelSmall: TextStyle(color: theme.onSurfaceVariant),
    ),

    // --- 3. 卡片主题 ---
    cardTheme: CardThemeData(
      color: theme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark 
              ? Colors.white.withValues(alpha: 0.08) 
              : Colors.black.withValues(alpha: 0.05),
          width: 0.5,
        ),
      ),
    ),

    // --- 4. 输入框主题 ---
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark 
          ? theme.surfaceVariant.withValues(alpha: 0.3) 
          : theme.surfaceVariant.withValues(alpha: 0.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor.withValues(alpha: 0.5), width: 1.5),
      ),
      prefixIconColor: theme.onSurfaceVariant,
      labelStyle: TextStyle(color: theme.onSurfaceVariant),
      hintStyle: TextStyle(color: theme.onSurfaceVariant.withValues(alpha: 0.6)),
    ),

    // --- 5. 按钮主题 ---
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: theme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),

    // --- 6. 分割线主题 ---
    dividerTheme: DividerThemeData(
      color: theme.onSurface.withValues(alpha: 0.08),
      thickness: 0.5,
      space: 1,
    ),

    // --- 7. TabBar 主题 ---
    tabBarTheme: TabBarThemeData(
      labelColor: primaryColor,
      unselectedLabelColor: theme.onSurfaceVariant,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
      indicatorSize: TabBarIndicatorSize.label,
      indicatorColor: primaryColor,
      dividerColor: Colors.transparent,
    ),

    // --- 8. 导航栏主题 ---
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: theme.surface,
      selectedItemColor: primaryColor,
      unselectedItemColor: theme.onSurfaceVariant,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
    ),

    iconTheme: IconThemeData(color: primaryColor, size: 24),

    // --- 9. SnackBar 主题 ---
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFF1C1C1E),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      actionTextColor: primaryColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),

    // --- 10. 全局转场主题 (强制所有平台使用 iOS 风格平滑转场) ---
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

// --- 4. 「黑夜」主题实现 (macOS Dark Mode Style) ---
class AppleDarkTheme extends AppTheme {
  AppleDarkTheme();

  @override
  String get name => '黑夜';
  @override
  String get id => 'ios_dark';
  @override
  bool get isDark => true;

  @override
  Color get primary => const Color(0xFF0A84FF); // iOS Blue (Dark)
  @override
  Color get secondary => const Color(0xFF5E5CE6); // Indigo
  @override
  Color get accent => const Color(0xFFFF9F0A); // Orange
  @override
  Color get background => const Color(0xFF000000); // Pure Black
  @override
  String get backgroundName => '极暗色';
  @override
  Color get surface => const Color(0xFF1C1C1E); // macOS default dark surface
  @override
  Color get surfaceVariant => const Color(0xFF2C2C2E); // Elevated dark surface
  @override
  Color get error => const Color(0xFFFF453A); // iOS Red (Dark)

  @override
  Color get onPrimary => Colors.white;
  @override
  Color get onBackground => const Color(0xFFF2F2F7); // Off-white text
  @override
  Color get onSurface => const Color(0xFFFFFFFF); // Pure white text on surface
  @override
  Color get onSurfaceVariant => const Color(0xFFEBEBF5).withValues(alpha: 0.6); // Secondary label color

  @override
  LinearGradient get primaryGradient => LinearGradient(
    colors: [primary, const Color(0xFF0061D8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // 磨砂玻璃 - 类似 iOS 材质
  @override
  BoxDecoration get glassDecoration => BoxDecoration(
    color: const Color(
      0xFF1C1C1E,
    ).withValues(alpha: 0.65), // Thin dark material
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 0.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.4),
        blurRadius: 12,
        offset: const Offset(0, 8),
      ),
    ],
  );

  // 悬浮卡片
  @override
  BoxDecoration get floatingCardDecoration => BoxDecoration(
    color: const Color(0xFF2C2C2E), // Elevated material
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.5),
        blurRadius: 10,
        offset: const Offset(0, 6),
      ),
    ],
  );

  // 清晰锐利的无阴影字体
  @override
  TextStyle get titleStyle => const TextStyle(
    fontSize: AppTheme.defaultLargeTitleFontSize,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 0.3,
  );

  @override
  TextStyle get largeTitleStyle => const TextStyle(
    fontSize: AppTheme.defaultLargeTitleFontSize,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    letterSpacing: -0.5,
  );

  // 苹果暗黑自带纯黑背景，无需图片
  @override
  String? get backgroundImage => null;

  @override
  BoxDecoration get topBarDecoration => BoxDecoration(
    color: const Color(0xFF1C1C1E).withValues(alpha: 0.8),
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 0.5),
  );

  @override
  BoxDecoration get cardDecoration => BoxDecoration(
    color: const Color(0xFF1C1C1E),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 0.5),
  );

  @override
  BoxDecoration get tabDecoration => BoxDecoration(
    color: const Color(0xFF1C1C1E).withValues(alpha: 0.8),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 0.5),
  );

  @override
  TextStyle get tabSelectedStyle => TextStyle(
    color: primary, // Selected accent color
    fontWeight: FontWeight.w600,
    fontSize: 14,
  );

  @override
  TextStyle get tabUnselectedStyle => TextStyle(
    color: const Color(0xFFEBEBF5).withValues(alpha: 0.6),
    fontWeight: FontWeight.normal,
    fontSize: 14,
  );

  // --- 液态玻璃 ---
  @override
  Color get liquidGlassColor => const Color(0xFF1C1C1E).withValues(alpha: 0.55);
  @override
  Color get liquidGlassBorderColor => Colors.white.withValues(alpha: 0.12);
  @override
  double get liquidGlassBlurSigma => 20.0;

  @override
  ThemeData getThemeData() =>
      _buildBaseTheme(this, Brightness.dark);

  @override
  ThemeData get themeData => getThemeData();
}
