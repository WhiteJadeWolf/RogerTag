import 'package:flutter/material.dart';
import '../core/app_settings.dart';

class AppThemePalette {
  final String id;
  final String name;
  final String subtitle;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color primary;
  final Color secondary;
  final Color onPrimary;
  final Color border;

  const AppThemePalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.primary,
    required this.secondary,
    required this.onPrimary,
    required this.border,
  });

  ThemeData toThemeData({String? fontFamily}) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: secondary,
      onPrimaryContainer: const Color(0xFF1E1E1E),
      secondary: secondary,
      onSecondary: const Color(0xFF1E1E1E),
      error: isDark ? const Color(0xFFE57373) : const Color(0xFFB3261E),
      onError: isDark ? Colors.black : Colors.white,
      surface: surface,
      onSurface: primary,
      onSurfaceVariant: secondary,
      outline: border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: primary,
        titleTextStyle: TextStyle(
          color: primary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.transparent,
        hintStyle: TextStyle(color: secondary.withValues(alpha: 0.85)),
        labelStyle: TextStyle(color: secondary),
        prefixStyle: TextStyle(
          color: primary,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: secondary.withValues(alpha: 0.75)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: secondary.withValues(alpha: 0.22),
        side: BorderSide(color: secondary.withValues(alpha: 0.55)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(color: primary, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class AppThemes {
  static const warmEspresso = AppThemePalette(
    id: 'warm_espresso',
    name: 'Warm Espresso',
    subtitle: 'Cream, clay, and charcoal',
    brightness: Brightness.dark,
    primary: Color(0xFFF5DABF),
    secondary: Color(0xFFC29B87),
    background: Color(0xFF1E1E1E),
    surface: Color(0xFF2E2E2E),
    onPrimary: Color(0xFF1E1E1E),
    border: Color(0xFF423C38),
  );

  static const midnightSlate = AppThemePalette(
    id: 'midnight_slate',
    name: 'Midnight Slate',
    subtitle: 'Cool blue-grey dark mode',
    brightness: Brightness.dark,
    primary: Color(0xFFDCE6F2),
    secondary: Color(0xFF8CA6C5),
    background: Color(0xFF161B22),
    surface: Color(0xFF222A35),
    onPrimary: Color(0xFF161B22),
    border: Color(0xFF334155),
  );

  static const forestInk = AppThemePalette(
    id: 'forest_ink',
    name: 'Forest Ink',
    subtitle: 'Muted sage on deep pine',
    brightness: Brightness.dark,
    primary: Color(0xFFE3EAD8),
    secondary: Color(0xFF9EB08D),
    background: Color(0xFF19201B),
    surface: Color(0xFF242E27),
    onPrimary: Color(0xFF19201B),
    border: Color(0xFF354539),
  );

  static const amoledCream = AppThemePalette(
    id: 'amoled_cream',
    name: 'AMOLED Cream',
    subtitle: 'Pure black with warm cream accents',
    brightness: Brightness.dark,
    primary: Color(0xFFF5DABF),
    secondary: Color(0xFFA8998B),
    background: Color(0xFF000000),
    surface: Color(0xFF0F0F0F),
    onPrimary: Color(0xFF000000),
    border: Color(0xFF262626),
  );

  static const deepPlum = AppThemePalette(
    id: 'deep_plum',
    name: 'Deep Plum',
    subtitle: 'Muted rosewood and warm dusk',
    brightness: Brightness.dark,
    primary: Color(0xFFF0DAE6),
    secondary: Color(0xFFB892A8),
    background: Color(0xFF1B1519),
    surface: Color(0xFF271F24),
    onPrimary: Color(0xFF1B1519),
    border: Color(0xFF3E3039),
  );

  static const oceanTeal = AppThemePalette(
    id: 'ocean_teal',
    name: 'Ocean Teal',
    subtitle: 'Seafoam ink on abyssal slate',
    brightness: Brightness.dark,
    primary: Color(0xFFD7ECEA),
    secondary: Color(0xFF7CAFA9),
    background: Color(0xFF121C1D),
    surface: Color(0xFF1C292B),
    onPrimary: Color(0xFF121C1D),
    border: Color(0xFF2D4144),
  );

  static const warmPaper = AppThemePalette(
    id: 'warm_paper',
    name: 'Warm Paper',
    subtitle: 'Daylight parchment light mode',
    brightness: Brightness.light,
    primary: Color(0xFF2C2520),
    secondary: Color(0xFF7D6354),
    background: Color(0xFFF6F1E9),
    surface: Color(0xFFFFFCF7),
    onPrimary: Color(0xFFFFFCF7),
    border: Color(0xFFDCD2C4),
  );

  static const phosphorAmber = AppThemePalette(
    id: 'phosphor_amber',
    name: 'Phosphor Amber',
    subtitle: 'Retro terminal gold on matte graphite',
    brightness: Brightness.dark,
    primary: Color(0xFFE8D5B7),
    secondary: Color(0xFFD49A6A),
    background: Color(0xFF161513),
    surface: Color(0xFF22201C),
    onPrimary: Color(0xFF161513),
    border: Color(0xFF36322C),
  );

  static const slateDay = AppThemePalette(
    id: 'slate_day',
    name: 'Slate Day',
    subtitle: 'Airy daylight gray-blue light mode',
    brightness: Brightness.light,
    primary: Color(0xFF263038),
    secondary: Color(0xFF5D7687),
    background: Color(0xFFEEF2F5),
    surface: Color(0xFFFAFBFD),
    onPrimary: Color(0xFFFAFBFD),
    border: Color(0xFFD2DCE2),
  );

  static const duskLavender = AppThemePalette(
    id: 'dusk_lavender',
    name: 'Dusk Lavender',
    subtitle: 'Soft periwinkle and fog on night violet',
    brightness: Brightness.dark,
    primary: Color(0xFFE0DEF4),
    secondary: Color(0xFF9D94C2),
    background: Color(0xFF191724),
    surface: Color(0xFF232033),
    onPrimary: Color(0xFF191724),
    border: Color(0xFF35314B),
  );

  static const amoledCyan = AppThemePalette(
    id: 'amoled_cyan',
    name: 'AMOLED Cyan',
    subtitle: 'Pure black with muted glacier teal',
    brightness: Brightness.dark,
    primary: Color(0xFFCDE0E3),
    secondary: Color(0xFF6B9CA3),
    background: Color(0xFF000000),
    surface: Color(0xFF0E1213),
    onPrimary: Color(0xFF0E1213),
    border: Color(0xFF212B2D),
  );

  static const amoledSage = AppThemePalette(
    id: 'amoled_sage',
    name: 'AMOLED Sage',
    subtitle: 'Pure black with dusty olive green',
    brightness: Brightness.dark,
    primary: Color(0xFFD5DCCD),
    secondary: Color(0xFF7D9473),
    background: Color(0xFF000000),
    surface: Color(0xFF0E110D),
    onPrimary: Color(0xFF0E110D),
    border: Color(0xFF222920),
  );

  static const amoledIris = AppThemePalette(
    id: 'amoled_iris',
    name: 'AMOLED Iris',
    subtitle: 'Pure black with soft muted violet',
    brightness: Brightness.dark,
    primary: Color(0xFFD8D3E6),
    secondary: Color(0xFF8C80AD),
    background: Color(0xFF000000),
    surface: Color(0xFF100E14),
    onPrimary: Color(0xFF100E14),
    border: Color(0xFF262230),
  );

  static const amoledAmber = AppThemePalette(
    id: 'amoled_amber',
    name: 'AMOLED Amber',
    subtitle: 'Pure black with warm muted gold',
    brightness: Brightness.dark,
    primary: Color(0xFFE0D2BC),
    secondary: Color(0xFFB58A5B),
    background: Color(0xFF000000),
    surface: Color(0xFF12100C),
    onPrimary: Color(0xFF12100C),
    border: Color(0xFF2B251D),
  );

  static String _d(List<int> b, [int k = 0x5A]) =>
      String.fromCharCodes(b.map((e) => e ^ k));

  // id='Jackie', name='V', subtitle="Night City HUD"
  static final AppThemePalette _extPalette = AppThemePalette(
    id: _d([16, 59, 57, 49, 51, 63]),
    name: _d([12]),
    subtitle: _d([20, 51, 61, 50, 46, 122, 25, 51, 46, 35, 122, 18, 15, 30]),
    brightness: Brightness.dark,
    primary: const Color(0xFFFF5D56),
    secondary: const Color(0xFF47E3DA),
    background: const Color(0xFF0B0A0D),
    surface: const Color(0xFF141115),
    onPrimary: const Color(0xFF0B0A0D),
    border: const Color(0xFF592528),
  );

  // id='Silverhand', name='Johnny', subtitle="Silverhand's Iconic HUD"
  static final AppThemePalette _extPalette2 = AppThemePalette(
    id: _d([9, 51, 54, 44, 63, 40, 50, 59, 52, 62]),
    name: _d([16, 53, 50, 52, 52, 35]),
    subtitle: _d([
      9,
      51,
      54,
      44,
      63,
      40,
      50,
      59,
      52,
      62,
      125,
      41,
      122,
      19,
      57,
      53,
      52,
      51,
      57,
      122,
      18,
      15,
      30,
    ]),
    brightness: Brightness.dark,
    primary: const Color(0xFFE7EC6E),
    secondary: const Color(0xFF6E8EFF),
    background: const Color(0xFF0D0F07),
    surface: const Color(0xFF1D2111),
    onPrimary: const Color(0xFF0D0F07),
    border: const Color(0xFF4A5026),
  );

  static const List<AppThemePalette> all = [
    amoledCream,
    amoledAmber,
    amoledCyan,
    amoledIris,
    amoledSage,
    phosphorAmber,
    warmEspresso,
    oceanTeal,
    midnightSlate,
    forestInk,
    deepPlum,
    duskLavender,
    slateDay,
    warmPaper,
  ];

  static List<AppThemePalette> get available => [
    ...all,
    if (AppSettings.extendedUiMode.value) ...[_extPalette, _extPalette2],
  ];

  static AppThemePalette byId(String? id) {
    return available.firstWhere((t) => t.id == id, orElse: () => warmEspresso);
  }
}
