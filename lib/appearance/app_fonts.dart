import 'dart:io';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppFontOption {
  final String id;
  final String label;
  final String? family; // null = system default

  const AppFontOption({required this.id, required this.label, this.family});
}

class CustomFontEntry {
  final String id; // unique id, e.g. 'custom_1735390000000'
  final String name; // display name (filename without extension)
  final String fileName; // stored filename inside support/fonts/
  final String family; // unique Flutter FontLoader family name

  const CustomFontEntry({
    required this.id,
    required this.name,
    required this.fileName,
    required this.family,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'fileName': fileName,
    'family': family,
  };

  factory CustomFontEntry.fromJson(Map<String, dynamic> json) =>
      CustomFontEntry(
        id: json['id'] as String,
        name: json['name'] as String,
        fileName: json['fileName'] as String,
        family: json['family'] as String,
      );
}

class FontService extends ChangeNotifier {
  static const _prefKeyId = 'app_font_id';
  static const _prefKeyCustomFonts = 'app_custom_fonts';

  static const List<AppFontOption> presets = [
    AppFontOption(id: 'system', label: 'System Default'),
    AppFontOption(id: 'inter', label: 'Inter', family: 'Inter'),
    AppFontOption(id: 'poppins', label: 'Poppins', family: 'Poppins'),
    AppFontOption(
      id: 'jetbrains_mono',
      label: 'JetBrains Mono',
      family: 'JetBrainsMono',
    ),
    AppFontOption(id: 'maple_mono', label: 'Maple Mono', family: 'MapleMono'),
    AppFontOption(
      id: 'merriweather',
      label: 'Merriweather',
      family: 'Merriweather',
    ),
  ];

  String _selectedId = 'system';
  List<CustomFontEntry> _customFonts = [];

  String get selectedId => _selectedId;
  List<CustomFontEntry> get customFonts => List.unmodifiable(_customFonts);

  /// Directory where imported .ttf / .otf files are stored.
  Future<Directory> getFontsDirectory() async {
    final dir = await getApplicationSupportDirectory();
    final fontDir = Directory(p.join(dir.path, 'fonts'));
    if (!fontDir.existsSync()) fontDir.createSync(recursive: true);
    return fontDir;
  }

  /// Font family name to pass directly into ThemeData(fontFamily: ...).
  /// Returns null when using the system default.
  String? get activeFontFamily {
    for (final preset in presets) {
      if (preset.id == _selectedId) return preset.family;
    }
    for (final custom in _customFonts) {
      if (custom.id == _selectedId) return custom.family;
    }
    return null;
  }

  /// Human-readable label for the Settings list tile subtitle.
  String get activeFontLabel {
    for (final preset in presets) {
      if (preset.id == _selectedId) return preset.label;
    }
    for (final custom in _customFonts) {
      if (custom.id == _selectedId) return custom.name;
    }
    return presets.first.label;
  }

  Future<void> load([SharedPreferences? existingPrefs]) async {
    final prefs = existingPrefs ?? await SharedPreferences.getInstance();
    _selectedId = prefs.getString(_prefKeyId) ?? 'system';

    final fontDir = await getFontsDirectory();
    final rawList = prefs.getString(_prefKeyCustomFonts);
    _customFonts = [];

    if (rawList != null && rawList.isNotEmpty) {
      final decoded = jsonDecode(rawList) as List<dynamic>;
      _customFonts = decoded
          .map((e) => CustomFontEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Load every existing custom font file into Flutter's FontLoader
    final validFonts = <CustomFontEntry>[];
    for (final entry in _customFonts) {
      final filePath = p.join(fontDir.path, entry.fileName);
      if (File(filePath).existsSync()) {
        final ok = await _registerCustomFont(entry.family, filePath);
        if (ok) validFonts.add(entry);
      }
    }
    _customFonts = validFonts;

    // Fallback to system default if selected custom font is missing
    final isPreset = presets.any((f) => f.id == _selectedId);
    final isCustom = _customFonts.any((f) => f.id == _selectedId);
    if (!isPreset && !isCustom) {
      _selectedId = 'system';
    }

    notifyListeners();
  }

  Future<void> selectFont(String id) async {
    if (_selectedId == id) return;
    _selectedId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyId, id);
    notifyListeners();
  }

  /// Opens a file picker for .ttf / .otf files, copies it to app support/fonts/,
  /// registers it with a unique FontLoader family, adds it to the list, and selects it.
  Future<bool> importCustomFont() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['ttf', 'otf'],
    );
    if (picked == null || picked.path == null) return false;

    final srcFile = File(picked.path!);
    final fontDir = await getFontsDirectory();

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final id = 'custom_$timestamp';
    final family = 'RogerTagCustomFont_$timestamp';
    final ext = p.extension(picked.name);
    final storedFileName = 'font_$timestamp$ext';
    final destPath = p.join(fontDir.path, storedFileName);

    await srcFile.copy(destPath);

    final loaded = await _registerCustomFont(family, destPath);
    if (!loaded) {
      if (File(destPath).existsSync()) await File(destPath).delete();
      return false;
    }

    final entry = CustomFontEntry(
      id: id,
      name: p.basenameWithoutExtension(picked.name),
      fileName: storedFileName,
      family: family,
    );

    _customFonts.add(entry);
    _selectedId = entry.id;

    final prefs = await SharedPreferences.getInstance();
    await _persist(prefs);

    notifyListeners();
    return true;
  }

  Future<void> removeCustomFont(String id) async {
    final idx = _customFonts.indexWhere((f) => f.id == id);
    if (idx == -1) return;

    final entry = _customFonts.removeAt(idx);
    final fontDir = await getFontsDirectory();
    final file = File(p.join(fontDir.path, entry.fileName));
    if (file.existsSync()) await file.delete();

    if (_selectedId == id) _selectedId = 'system';

    final prefs = await SharedPreferences.getInstance();
    await _persist(prefs);
    notifyListeners();
  }

  /// Metadata snapshot for saving inside your .zip backup JSON.
  Map<String, dynamic> toBackupJson() => {
    'selectedId': _selectedId,
    'customFonts': _customFonts.map((e) => e.toJson()).toList(),
  };

  /// Restores metadata after extracting font files into [getFontsDirectory()].
  Future<void> restoreFromBackup(Map<String, dynamic> json) async {
    final prefs = await SharedPreferences.getInstance();
    final rawFonts = json['customFonts'] as List<dynamic>? ?? [];
    await prefs.setString(_prefKeyCustomFonts, jsonEncode(rawFonts));
    await prefs.setString(
      _prefKeyId,
      (json['selectedId'] as String?) ?? 'system',
    );
    await load(prefs);
  }

  Future<void> _persist(SharedPreferences prefs) async {
    await prefs.setString(_prefKeyId, _selectedId);
    await prefs.setString(
      _prefKeyCustomFonts,
      jsonEncode(_customFonts.map((e) => e.toJson()).toList()),
    );
  }

  Future<bool> _registerCustomFont(String family, String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      return true;
    } catch (_) {
      return false;
    }
  }

  TextTheme applyTo(TextTheme base) {
    final family = activeFontFamily;
    if (family == null) return base;
    return base.apply(fontFamily: family);
  }
}
