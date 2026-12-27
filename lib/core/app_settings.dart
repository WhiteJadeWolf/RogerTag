import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../appearance/app_themes.dart';

export '../appearance/app_themes.dart';

class AppSettings {
  static const String _themeKey = 'rogertag_theme_id';
  static const String _reduceAnimationsKey = 'rogertag_reduce_animations';

  static final ValueNotifier<AppThemePalette> theme =
      ValueNotifier<AppThemePalette>(AppThemes.warmEspresso);
  static final ValueNotifier<bool> reduceAnimations = ValueNotifier<bool>(
    false,
  );

  static ThemeData get themeData => theme.value.toThemeData();

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    theme.value = AppThemes.byId(prefs.getString(_themeKey));
    reduceAnimations.value = prefs.getBool(_reduceAnimationsKey) ?? false;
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

  /// helper for custom implicit/explicit animations.
  static Duration animDuration(BuildContext context, int milliseconds) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);
  }
}
