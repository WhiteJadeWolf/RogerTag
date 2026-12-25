import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_themes.dart';

class ThemeController extends ChangeNotifier {
  static const String _themeKey = 'rogertag_theme_id';

  AppThemePalette _current = AppThemes.warmEspresso;
  AppThemePalette get current => _current;
  ThemeData get themeData => _current.toThemeData();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(_themeKey);
    _current = AppThemes.byId(savedId);
    notifyListeners();
  }

  Future<void> setTheme(AppThemePalette palette) async {
    if (_current.id == palette.id) return;
    _current = palette;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, palette.id);
  }
}
