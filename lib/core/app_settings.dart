import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../appearance/app_themes.dart';
import '../appearance/app_fonts.dart';

export '../appearance/app_themes.dart';
export '../appearance/app_fonts.dart';

class AppSettings {
  static String appVersion = '';

  static const String _themeKey = 'rogertag_theme_id';
  static const String _reduceAnimationsKey = 'rogertag_reduce_animations';
  static const _fixAppTitleKey = 'fix_app_title_font';
  static const _extendedKey = 'ui_extended_profile';
  static const _openTagAutoKey = 'open_tag_automatically';
  static const _openAttachmentKey = 'open_single_attachment';

  static final FontService fontService = FontService();
  static final ValueNotifier<bool> fixAppTitleFont = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> extendedUiMode = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> openTagAutomatically = ValueNotifier(false);
  static final ValueNotifier<bool> openSingleAttachment = ValueNotifier(false);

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
    final info = await PackageInfo.fromPlatform();
    appVersion = 'v${info.version} (${info.buildNumber})';
    reduceAnimations.value = prefs.getBool(_reduceAnimationsKey) ?? false;
    extendedUiMode.value = prefs.getBool(_extendedKey) ?? false;
    openTagAutomatically.value = prefs.getBool(_openTagAutoKey) ?? false;
    openSingleAttachment.value = openTagAutomatically.value
        ? (prefs.getBool(_openAttachmentKey) ?? false)
        : false;
    await fontService.load(prefs);
    theme.value = AppThemes.byId(prefs.getString(_themeKey));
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

  static Future<void> enableExtendedUi() async {
    if (extendedUiMode.value) return;
    extendedUiMode.value = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_extendedKey, true);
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

  static Future<void> setOpenTagAutomatically(bool value) async {
    openTagAutomatically.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_openTagAutoKey, value);

    if (!value && openSingleAttachment.value) {
      openSingleAttachment.value = false;
      await prefs.setBool(_openAttachmentKey, false);
    }
  }

  static Future<void> setOpenSingleAttachment(bool value) async {
    // only allow turning on if "Open Tag automatically" is already on
    if (value && !openTagAutomatically.value) return;

    openSingleAttachment.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_openAttachmentKey, value);
  }

  /// helper for custom implicit/explicit animations.
  static Duration animDuration(BuildContext context, int milliseconds) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);
  }
}
