import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../appearance/app_themes.dart';
import '../appearance/app_fonts.dart';

export '../appearance/app_themes.dart';
export '../appearance/app_fonts.dart';

class AppSettings {
  static const String _themeKey = 'rogertag_theme_id';
  static const String _reduceAnimationsKey = 'rogertag_reduce_animations';
  static const _fixAppTitleKey = 'fix_app_title_font';

  static final FontService fontService = FontService();
  static final ValueNotifier<bool> fixAppTitleFont = ValueNotifier<bool>(true);

  static final ValueNotifier<AppThemePalette> theme =
      ValueNotifier<AppThemePalette>(AppThemes.warmEspresso);
  static final ValueNotifier<bool> reduceAnimations = ValueNotifier<bool>(
    false,
  );
  static final ValueNotifier<String?> fontFamily = ValueNotifier<String?>(null);

  static ThemeData get themeData {
    final family = fontFamily.value;
    final base = theme.value.toThemeData(fontFamily: family);
    if (family == null) return base;

    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: family),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: family),
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle:
            (base.appBarTheme.titleTextStyle ?? base.textTheme.titleLarge)
                ?.copyWith(fontFamily: family),
      ),
    );
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    theme.value = AppThemes.byId(prefs.getString(_themeKey));
    reduceAnimations.value = prefs.getBool(_reduceAnimationsKey) ?? false;
    await fontService.load(prefs);
    fontFamily.value = fontService.activeFontFamily;
    fontService.addListener(() {
      fontFamily.value = fontService.activeFontFamily;
    });
    fixAppTitleFont.value = prefs.getBool(_fixAppTitleKey) ?? true;
  }

  static Future<void> setTheme(AppThemePalette palette) async {
    if (theme.value.id == palette.id) return;
    theme.value = palette;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, palette.id);
  }

  static Future<void> setReduceAnimations(bool value) async {
    if (reduceAnimations.value == value) return;
    reduceAnimations.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reduceAnimationsKey, value);
  }

  static Future<void> setFont(String id) async {
    await fontService.selectFont(id);
  }

  static Future<void> setFixAppTitleFont(bool value) async {
    fixAppTitleFont.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fixAppTitleKey, value);
  }

  static Future<bool> importCustomFont() async {
    return fontService.importCustomFont();
  }

  static Future<void> removeCustomFont(String id) async {
    await fontService.removeCustomFont(id);
    fontFamily.value = fontService.activeFontFamily;
  }

  /// helper for custom implicit/explicit animations.
  static Duration animDuration(BuildContext context, int milliseconds) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);
  }
}
