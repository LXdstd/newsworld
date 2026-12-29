import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'l10n.dart';

/// 设计系统：Premium Minimalism + Editorial。
/// 浅色：背景 #F7F6F2、卡片 #FFFFFF、主文字 #242424、次级 #929292、
/// 强调 #829B83、分割线 #EAE9E4。深色用柔和深灰，绝不用纯黑。
class AppColors {
  static const lightBg = Color(0xFFF7F6F2);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF242424);
  static const lightSecondary = Color(0xFF929292);
  static const accent = Color(0xFF829B83);
  static const lightDivider = Color(0xFFEAE9E4);

  static const darkBg = Color(0xFF1E1E1E);
  static const darkCard = Color(0xFF2A2A28);
  static const darkText = Color(0xFFEDEDE8);
  static const darkSecondary = Color(0xFF9A9A94);
  static const darkDivider = Color(0xFF3A3A36);
}

enum AppThemeMode { system, light, dark }

class AppSettings extends ChangeNotifier {
  AppThemeMode themeMode = AppThemeMode.system;
  double fontScale = 1.0; // 0.9 / 1.0 / 1.15 / 1.3
  bool ttsEnabled = true;
  // 语言偏好：system 跟随系统（默认）/ zh / en，存 settings 表 `language` 键。
  AppLanguage language = AppLanguage.system;

  /// 当前生效语言：显式选择直接用；跟随系统时英文系统 → en，其余 → zh。
  AppLanguage get effectiveLanguage => AppStrings.resolve(
      language, PlatformDispatcher.instance.locale.languageCode);

  /// 取界面文案（全部 UI 文案走这里，不留硬编码中文）。
  String tr(String key, [Map<String, Object>? params]) =>
      AppStrings.translate(key, effectiveLanguage, params);

  void setLanguage(AppLanguage l) {
    language = l;
    notifyListeners();
  }

  ThemeMode get flutterThemeMode => switch (themeMode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      };

  void setTheme(AppThemeMode m) {
    themeMode = m;
    notifyListeners();
  }

  void setFontScale(double s) {
    fontScale = s;
    notifyListeners();
  }

  void setTtsEnabled(bool v) {
    ttsEnabled = v;
    notifyListeners();
  }

  static ThemeData lightTheme(double fontScale) {
    const base = AppColors.lightText;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        surface: AppColors.lightCard,
        onSurface: base,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      dividerColor: AppColors.lightDivider,
      textTheme: _textTheme(base, fontScale),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBg,
        foregroundColor: base,
        elevation: 0,
        centerTitle: false,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.lightCard,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.lightSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  static ThemeData darkTheme(double fontScale) {
    const base = AppColors.darkText;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        surface: AppColors.darkCard,
        onSurface: base,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      dividerColor: AppColors.darkDivider,
      textTheme: _textTheme(base, fontScale),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: base,
        elevation: 0,
        centerTitle: false,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkCard,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.darkSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  static TextTheme _textTheme(Color color, double scale) {
    TextStyle s(double size, {FontWeight w = FontWeight.normal}) =>
        TextStyle(fontSize: size * scale, color: color, fontWeight: w);
    return TextTheme(
      displayLarge: s(30, w: FontWeight.w700),
      headlineMedium: s(22, w: FontWeight.w700),
      titleLarge: s(18, w: FontWeight.w600),
      titleMedium: s(16, w: FontWeight.w600),
      bodyLarge: s(16),
      bodyMedium: s(14),
      bodySmall: s(12),
    );
  }
}

/// 供各页面读取设置。
extension SettingsOf on BuildContext {
  AppSettings get settings => watch<AppSettings>();

  /// 取界面文案（build 内使用；回调里请先在 build 内取好 settings 再调用 tr）。
  String t(String key, [Map<String, Object>? params]) =>
      settings.tr(key, params);
}
