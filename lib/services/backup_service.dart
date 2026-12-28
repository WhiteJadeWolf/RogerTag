import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/media_item.dart';
import '../core/app_settings.dart';

class BackupService {
  /// Exports tags, bin entries, font settings, custom font files, and all local media files into a .zip.
  /// Returns the saved path on success, or null if the user cancelled.
  static Future<String?> exportFullBackup({
    required List<Map<String, dynamic>> tagsJson,
    List<Map<String, dynamic>>? binnedJson,
  }) async {
    final now = DateTime.now();
    final stamp =
        '${now.year}-${_two(now.month)}-${_two(now.day)}_${_two(now.hour)}-${_two(now.minute)}';
    final fileName = 'rogertag_backup_$stamp.zip';

    final archive = Archive();
    final copiedPaths = <String, String>{};
    int fileIndex = 0;

    final clonedTags = _deepCopyList(tagsJson);
    final clonedBin = binnedJson != null ? _deepCopyList(binnedJson) : null;

    void collectFilesFromItem(Map<String, dynamic> itemMap) {
      final mediaItem = MediaItem.fromJson(itemMap);
      if (!isLocalMediaItem(mediaItem)) return;

      final rawPath = mediaItem.value;
      if (rawPath.isEmpty) return;

      if (copiedPaths.containsKey(rawPath)) {
        itemMap['backupFile'] = copiedPaths[rawPath];
        return;
      }

      final file = File(rawPath);
      if (!file.existsSync()) return;

      final ext = p.extension(rawPath);
      final base = p.basenameWithoutExtension(rawPath);
      final archivePath = 'files/${fileIndex}_$base$ext';
      fileIndex++;

      final bytes = file.readAsBytesSync();
      archive.addFile(ArchiveFile(archivePath, bytes.length, bytes));

      copiedPaths[rawPath] = archivePath;
      itemMap['backupFile'] = archivePath;
    }

    for (final tag in clonedTags) {
      final items = tag['items'];
      if (items is List) {
        for (final item in items.whereType<Map<String, dynamic>>()) {
          collectFilesFromItem(item);
        }
      }
    }

    if (clonedBin != null) {
      for (final entry in clonedBin) {
        final tag = entry['tag'];
        if (tag is Map<String, dynamic> && tag['items'] is List) {
          for (final item
              in (tag['items'] as List).whereType<Map<String, dynamic>>()) {
            collectFilesFromItem(item);
          }
        }
        final item = entry['item'];
        if (item is Map<String, dynamic>) {
          collectFilesFromItem(item);
        }
      }
    }

    final fontsDir = await AppSettings.fontService.getFontsDirectory();
    for (final entry in AppSettings.fontService.customFonts) {
      final fontFile = File(p.join(fontsDir.path, entry.fileName));
      if (fontFile.existsSync()) {
        final bytes = fontFile.readAsBytesSync();
        archive.addFile(
          ArchiveFile('custom_fonts/${entry.fileName}', bytes.length, bytes),
        );
      }
    }

    final payload = <String, dynamic>{
      'app': 'RogerTag',
      'version': 2,
      'exportedAt': now.toIso8601String(),
      'tags': clonedTags,
      'bin': ?clonedBin,
      'font': AppSettings.fontService.toBackupJson(),
      'fixAppTitleFont': AppSettings.fixAppTitleFont.value,
      'fileCount': copiedPaths.length,
    };

    final jsonBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    archive.addFile(ArchiveFile('backup.json', jsonBytes.length, jsonBytes));

    final zipData = ZipEncoder().encode(archive);
    final zipBytes = Uint8List.fromList(zipData);

    final savePath = await FilePicker.saveFile(
      dialogTitle: 'Save RogerTag Full Backup',
      fileName: fileName,
      bytes: zipBytes,
    );

    if (savePath != null) {
      return savePath.scheme == 'file'
          ? savePath.toFilePath()
          : savePath.toString();
    }

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      final dir = await getApplicationDocumentsDirectory();
      final fallbackFile = File(p.join(dir.path, fileName));
      await fallbackFile.writeAsBytes(zipBytes);
      return fallbackFile.path;
    }

    return null;
  }

  /// Picks a .zip backup, extracts local files into app storage,
  /// rewrites each item's `value` to the newly extracted file, and returns the payload.
  static Future<Map<String, dynamic>?> pickAndRestoreFullBackup() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select RogerTag Backup (.zip)',
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (picked == null) return null;

    final zipBytes = await picked.readAsBytes();

    final archive = ZipDecoder().decodeBytes(zipBytes);
    final jsonFile = archive.findFile('backup.json');
    if (jsonFile == null) {
      throw const FormatException('Missing backup.json inside archive.');
    }

    final jsonString = utf8.decode(jsonFile.content as List<int>);
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

    final docsDir = await getApplicationDocumentsDirectory();
    final restoreDir = Directory(p.join(docsDir.path, 'rogertag_media'));
    if (!restoreDir.existsSync()) {
      restoreDir.createSync(recursive: true);
    }

    final fontsDir = await AppSettings.fontService.getFontsDirectory();

    final extractedPaths = <String, String>{};
    for (final entry in archive) {
      if (!entry.isFile) continue;

      if (entry.name.startsWith('files/')) {
        final targetName = p.basename(entry.name);
        final outFile = File(p.join(restoreDir.path, targetName));
        await outFile.writeAsBytes(entry.content as List<int>);
        extractedPaths[entry.name] = outFile.path;
      } else if (entry.name.startsWith('custom_fonts/')) {
        final fontFileName = p.basename(entry.name);
        final outFile = File(p.join(fontsDir.path, fontFileName));
        await outFile.writeAsBytes(entry.content as List<int>, flush: true);
      }
    }

    final fontJson = decoded['font'];
    if (fontJson is Map<String, dynamic>) {
      await AppSettings.fontService.restoreFromBackup(fontJson);
      AppSettings.fontFamily.value = AppSettings.fontService.activeFontFamily;
    }

    final fixTitle = decoded['fixAppTitleFont'];
    if (fixTitle is bool) {
      await AppSettings.setFixAppTitleFont(fixTitle);
    }

    void rewriteItemValue(Map<String, dynamic> itemMap) {
      final backupRef = itemMap['backupFile'] as String?;
      if (backupRef != null && extractedPaths.containsKey(backupRef)) {
        itemMap['value'] = extractedPaths[backupRef];
        itemMap.remove('backupFile');
      }
    }

    final tags = decoded['tags'];
    if (tags is List) {
      for (final tag in tags.whereType<Map<String, dynamic>>()) {
        final items = tag['items'];
        if (items is List) {
          for (final item in items.whereType<Map<String, dynamic>>()) {
            rewriteItemValue(item);
          }
        }
      }
    }

    final bin = decoded['bin'];
    if (bin is List) {
      for (final entry in bin.whereType<Map<String, dynamic>>()) {
        final tag = entry['tag'];
        if (tag is Map<String, dynamic> && tag['items'] is List) {
          for (final item
              in (tag['items'] as List).whereType<Map<String, dynamic>>()) {
            rewriteItemValue(item);
          }
        }
        final item = entry['item'];
        if (item is Map<String, dynamic>) {
          rewriteItemValue(item);
        }
      }
    }

    return decoded;
  }

  static List<Map<String, dynamic>> _deepCopyList(
    List<Map<String, dynamic>> list,
  ) {
    return (jsonDecode(jsonEncode(list)) as List).cast<Map<String, dynamic>>();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
