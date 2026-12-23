import 'dart:convert';
import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'scanner_screen.dart';
import 'local_video_player_dialog.dart';
import 'bin_screen.dart';

void main() {
  runApp(const RogerTagApp());
}

class RogerTagApp extends StatelessWidget {
  const RogerTagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RogerTag',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const LookupScreen(),
    );
  }
}

class MediaItem {
  final String type; // 'link', 'video', 'document', 'note'
  final String label;
  final String value;

  const MediaItem({
    required this.type,
    required this.label,
    required this.value,
  });

  Map<String, dynamic> toJson() => {
    'type': type,
    'label': label,
    'value': value,
  };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
    type: json['type'] as String? ?? 'link',
    label: json['label'] as String? ?? '',
    value: json['value'] as String? ?? '',
  );
}

class RogerTag {
  final String code;
  String title;
  final List<MediaItem> items;

  RogerTag({required this.code, required this.title, required this.items});

  Map<String, dynamic> toJson() => {
    'title': title,
    'items': items.map((item) => item.toJson()).toList(),
  };

  factory RogerTag.fromJson(String code, Map<String, dynamic> json) {
    // Auto-migrate legacy single-URL format {'title': ..., 'url': ...}
    if (json.containsKey('url') && !json.containsKey('items')) {
      return RogerTag(
        code: code,
        title: json['title'] as String? ?? 'Untitled Tag',
        items: [
          MediaItem(
            type: 'link',
            label: 'Saved Link',
            value: json['url'] as String? ?? '',
          ),
        ],
      );
    }

    final rawItems = (json['items'] as List<dynamic>? ?? []);
    return RogerTag(
      code: code,
      title: json['title'] as String? ?? 'Untitled Tag',
      items: rawItems
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

IconData iconForMediaType(String type) {
  switch (type) {
    case 'video':
      return Icons.play_circle_outline;
    case 'document':
      return Icons.description_outlined;
    case 'note':
      return Icons.sticky_note_2_outlined;
    case 'image':
      return Icons.image_outlined;
    default:
      return Icons.link;
  }
}

String labelForMediaType(String type) {
  switch (type) {
    case 'video':
      return 'Video';
    case 'document':
      return 'Document';
    case 'note':
      return 'Note';
    case 'image':
      return 'Image';
    default:
      return 'Link';
  }
}

Future<void> openExternalUrl(BuildContext context, String rawUrl) async {
  final formatted =
      rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
      ? rawUrl
      : 'https://$rawUrl';
  final uri = Uri.tryParse(formatted);
  if (uri == null) return;

  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Could not open $formatted')));
  }
}

Future<List<String>> pickAndSaveLocalImages(
  ImageSource source, {
  bool allowMultiple = true,
}) async {
  final picker = ImagePicker();
  final List<XFile> pickedList;

  if (source == ImageSource.camera || !allowMultiple) {
    final single = await picker.pickImage(source: source, imageQuality: 85);
    if (single == null) return [];
    pickedList = [single];
  } else {
    pickedList = await picker.pickMultiImage(imageQuality: 85);
    if (pickedList.isEmpty) return [];
  }

  final docsDir = await getApplicationDocumentsDirectory();
  final imagesDir = Directory('${docsDir.path}/rogertag_images');
  if (!await imagesDir.exists()) {
    await imagesDir.create(recursive: true);
  }

  final savedPaths = <String>[];
  for (var i = 0; i < pickedList.length; i++) {
    final picked = pickedList[i];
    final fileName =
        'img_${DateTime.now().microsecondsSinceEpoch}_${i}_${picked.name}';
    final savedFile = await File(
      picked.path,
    ).copy('${imagesDir.path}/$fileName');
    savedPaths.add(savedFile.path);
  }
  return savedPaths;
}

Future<List<String>> pickAndSaveLocalVideos(
  ImageSource source, {
  bool allowMultiple = true,
}) async {
  final docsDir = await getApplicationDocumentsDirectory();
  final videosDir = Directory('${docsDir.path}/rogertag_videos');
  if (!await videosDir.exists()) {
    await videosDir.create(recursive: true);
  }

  final savedPaths = <String>[];
  if (source == ImageSource.camera || !allowMultiple) {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(source: source);
    if (picked == null) return [];

    final fileName =
        'vid_${DateTime.now().microsecondsSinceEpoch}_0_${picked.name}';
    final savedFile = await File(
      picked.path,
    ).copy('${videosDir.path}/$fileName');
    savedPaths.add(savedFile.path);
  } else {
    final files = await FilePicker.pickFiles(type: FileType.video);
    if (files.isEmpty) return [];

    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      if (file.path == null) continue;

      final fileName =
          'vid_${DateTime.now().microsecondsSinceEpoch}_${i}_${file.name}';
      final savedFile = await File(
        file.path!,
      ).copy('${videosDir.path}/$fileName');
      savedPaths.add(savedFile.path);
    }
  }
  return savedPaths;
}

Future<List<({String path, String name})>> pickAndSaveLocalDocuments({
  bool allowMultiple = true,
}) async {
  final List<PlatformFile> files;
  if (!allowMultiple) {
    final single = await FilePicker.pickFile(type: FileType.any);
    if (single == null) return [];
    files = [single];
  } else {
    files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return [];
  }

  final appDir = await getApplicationDocumentsDirectory();
  final docsDir = Directory(
    '${appDir.path}${Platform.pathSeparator}rogertag_docs',
  );
  if (!await docsDir.exists()) {
    await docsDir.create(recursive: true);
  }

  final savedDocs = <({String path, String name})>[];
  for (var i = 0; i < files.length; i++) {
    final picked = files[i];
    final sourcePath = picked.path;
    if (sourcePath == null) continue;

    final fileName =
        '${DateTime.now().microsecondsSinceEpoch}_${i}_${picked.name}';
    final destPath = '${docsDir.path}${Platform.pathSeparator}$fileName';
    await File(sourcePath).copy(destPath);
    savedDocs.add((path: destPath, name: picked.name));
  }
  return savedDocs;
}

Future<bool> confirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

bool isLocalMediaItem(MediaItem item) {
  if (item.type == 'image') return true;
  if (item.type == 'video' || item.type == 'document') {
    return !item.value.startsWith('http://') &&
        !item.value.startsWith('https://');
  }
  return false;
}

Future<void> deleteLocalFileIfExists(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}

class BinnedEntry {
  final String id;
  final String kind; // 'tag' or 'item'
  final DateTime deletedAt;
  final RogerTag? tag;
  final String? parentTagCode;
  final String? parentTagTitle;
  final MediaItem? item;

  BinnedEntry({
    required this.id,
    required this.kind,
    required this.deletedAt,
    this.tag,
    this.parentTagCode,
    this.parentTagTitle,
    this.item,
  });

  int get daysRemaining {
    final elapsed = DateTime.now().difference(deletedAt).inDays;
    return (30 - elapsed).clamp(0, 30);
  }

  bool get isExpired => DateTime.now().difference(deletedAt).inDays >= 30;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'deletedAt': deletedAt.toIso8601String(),
    if (tag != null) ...{'tagCode': tag!.code, 'tag': tag!.toJson()},
    if (parentTagCode != null) 'parentTagCode': parentTagCode,
    if (parentTagTitle != null) 'parentTagTitle': parentTagTitle,
    if (item != null) 'item': item!.toJson(),
  };

  factory BinnedEntry.fromJson(Map<String, dynamic> json) => BinnedEntry(
    id: json['id'] as String,
    kind: json['kind'] as String,
    deletedAt: DateTime.parse(json['deletedAt'] as String),
    tag: json['tag'] != null
        ? RogerTag.fromJson(
            json['tagCode'] as String,
            json['tag'] as Map<String, dynamic>,
          )
        : null,
    parentTagCode: json['parentTagCode'] as String?,
    parentTagTitle: json['parentTagTitle'] as String?,
    item: json['item'] != null
        ? MediaItem.fromJson(json['item'] as Map<String, dynamic>)
        : null,
  );
}

class LookupScreen extends StatefulWidget {
  const LookupScreen({super.key});

  @override
  State<LookupScreen> createState() => _LookupScreenState();
}

class _LookupScreenState extends State<LookupScreen> {
  final TextEditingController _controller = TextEditingController();
  final Random _random = Random();

  static const String _safeChars = 'ABCDEFGHJKMNPQRTWXY2346789';
  static const String _storageKey = 'rogertag_saved_tags';
  static const _binKey = 'rogertag_bin';
  List<BinnedEntry> _bin = [];

  final Map<String, RogerTag> _tags = {
    '#A4K9': RogerTag(
      code: '#A4K9',
      title: 'Lecture: Backpropagation',
      items: [
        const MediaItem(
          type: 'link',
          label: '3Blue1Brown Backprop',
          value: 'https://www.youtube.com/watch?v=Ilg3gGewQ5U',
        ),
        const MediaItem(
          type: 'note',
          label: 'Core intuition',
          value: 'Chain rule propagates gradients backwards layer by layer.',
        ),
      ],
    ),
    '#72PW': RogerTag(
      code: '#72PW',
      title: 'Markdown Reference',
      items: [
        const MediaItem(
          type: 'document',
          label: 'Cheat Sheet',
          value: 'https://www.markdownguide.org/cheat-sheet/',
        ),
      ],
    ),
  };

  RogerTag? _result;
  String _statusMessage = 'Scan a code, type one, or pick a saved tag below';

  @override
  void initState() {
    super.initState();
    _loadTags();
    _loadAndPurgeBin();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _generateCode() {
    String code;
    do {
      final body = List.generate(
        4,
        (_) => _safeChars[_random.nextInt(_safeChars.length)],
      ).join();
      code = '#$body';
    } while (_tags.containsKey(code));
    return code;
  }

  String? _findBestTagMatch(String scanned) {
    final upper = scanned.trim().toUpperCase();
    if (_tags.containsKey(upper)) return upper;

    String? bestMatch;
    int matches = 0;
    for (final key in _tags.keys) {
      if (key.length != upper.length) continue;
      int diffs = 0;
      for (int i = 0; i < key.length; i++) {
        if (key[i] != upper[i]) diffs++;
        if (diffs > 1) break;
      }
      if (diffs == 1) {
        bestMatch = key;
        matches++;
      }
    }
    return matches == 1 ? bestMatch : null;
  }

  void _lookupCode(String input) {
    final cleaned = input.trim().toUpperCase().replaceFirst(RegExp(r'^#+'), '');
    setState(() {
      if (cleaned.isEmpty) {
        _result = null;
        _statusMessage = 'Scan a code, type one, or pick a saved tag below';
        return;
      }
      final code = '#$cleaned';
      final matchedKey = _findBestTagMatch(code);
      if (matchedKey != null) {
        _result = _tags[matchedKey];
        _statusMessage = matchedKey == code
            ? 'Tag Found!'
            : 'Auto-corrected "$code" -> $matchedKey';
      } else {
        _result = null;
        _statusMessage = 'No tag found for "$code"';
      }
    });
  }

  Future<void> _loadTags() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    setState(() {
      _tags.clear();
      decoded.forEach((key, value) {
        _tags[key] = RogerTag.fromJson(
          key,
          Map<String, dynamic>.from(value as Map),
        );
      });
    });
  }

  Future<void> _saveTags() async {
    final prefs = await SharedPreferences.getInstance();
    final serialized = _tags.map((key, tag) => MapEntry(key, tag.toJson()));
    await prefs.setString(_storageKey, jsonEncode(serialized));
  }

  Future<void> _openScanner() async {
    final scannedCode = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );

    if (scannedCode != null && scannedCode.isNotEmpty) {
      _controller.text = scannedCode.replaceFirst(RegExp(r'^#+'), '');
      _lookupCode(scannedCode);
    }
  }

  Future<void> _deleteTag(String code) async {
    final tag = _tags[code];
    if (tag == null) return;

    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Move Tag to Bin?',
      message:
          'Move "${tag.title}" ($code) and all of its attachments to the Bin? You can restore it within 30 days.',
    );
    if (!confirmed) return;

    setState(() {
      _tags.remove(code);
      _bin.insert(
        0,
        BinnedEntry(
          id: 'tag_${DateTime.now().millisecondsSinceEpoch}',
          kind: 'tag',
          deletedAt: DateTime.now(),
          tag: tag,
        ),
      );
      if (_result?.code == code) {
        _result = null;
        _statusMessage = 'Moved $code to Bin';
      }
    });
    _saveTags();
    _saveBin();
  }

  Future<void> _openTagDetail(RogerTag tag) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TagDetailScreen(
          tag: tag,
          onSave: _saveTags,
          onDeleteTag: () async {
            await _deleteTag(tag.code);
            if (mounted && !_tags.containsKey(tag.code)) {
              Navigator.pop(context);
            }
          },
          onMoveItemToBin: (item) {
            setState(() {
              _bin.insert(
                0,
                BinnedEntry(
                  id: 'item_${DateTime.now().millisecondsSinceEpoch}',
                  kind: 'item',
                  deletedAt: DateTime.now(),
                  parentTagCode: tag.code,
                  parentTagTitle: tag.title,
                  item: item,
                ),
              );
            });
            _saveBin();
          },
          onRenameTag: (newTitle) {
            setState(() {
              tag.title = newTitle;
            });
            _saveTags();
          },
        ),
      ),
    );
    // Refresh item counts and search match when returning
    setState(() {
      if (_result?.code == tag.code && !_tags.containsKey(tag.code)) {
        _result = null;
      }
    });
  }

  Future<void> _saveBin() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_bin.map((e) => e.toJson()).toList());
    await prefs.setString(_binKey, encoded);
  }

  Future<void> _loadAndPurgeBin() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_binKey);
    if (raw == null || raw.isEmpty) return;

    final decoded = (jsonDecode(raw) as List<dynamic>)
        .map((e) => BinnedEntry.fromJson(e as Map<String, dynamic>))
        .toList();

    final kept = <BinnedEntry>[];
    bool purgedAny = false;

    for (final entry in decoded) {
      if (entry.isExpired) {
        await _deleteFilesForEntry(entry);
        purgedAny = true;
      } else {
        kept.add(entry);
      }
    }

    if (mounted) {
      setState(() => _bin = kept);
    }
    if (purgedAny) {
      await _saveBin();
    }
  }

  Future<void> _deleteFilesForEntry(BinnedEntry entry) async {
    if (entry.kind == 'tag' && entry.tag != null) {
      for (final item in entry.tag!.items) {
        if (isLocalMediaItem(item)) {
          await deleteLocalFileIfExists(item.value);
        }
      }
    } else if (entry.kind == 'item' && entry.item != null) {
      if (isLocalMediaItem(entry.item!)) {
        await deleteLocalFileIfExists(entry.item!.value);
      }
    }
  }

  Future<void> _permanentlyDeleteBinEntry(BinnedEntry entry) async {
    await _deleteFilesForEntry(entry);
    setState(() => _bin.removeWhere((e) => e.id == entry.id));
    await _saveBin();
  }

  Future<void> _emptyBin() async {
    for (final entry in _bin) {
      await _deleteFilesForEntry(entry);
    }
    setState(() => _bin.clear());
    await _saveBin();
  }

  String _restoreBinEntry(BinnedEntry entry) {
    String message = 'Restored from Bin.';

    setState(() {
      if (entry.kind == 'tag' && entry.tag != null) {
        _tags[entry.tag!.code] = entry.tag!;
        _bin.removeWhere((e) => e.id == entry.id);
        message = 'Restored tag "${entry.tag!.title}" (${entry.tag!.code}).';
      } else if (entry.kind == 'item' &&
          entry.item != null &&
          entry.parentTagCode != null) {
        final parentCode = entry.parentTagCode!;
        final activeParent = _tags[parentCode];

        if (activeParent != null) {
          // parent tag still active
          activeParent.items.add(entry.item!);
          _bin.removeWhere((e) => e.id == entry.id);
          message =
              'Restored "${entry.item!.label}" to "${activeParent.title}" ($parentCode).';
        } else {
          // parent tag also in Bin
          final binnedParentIndex = _bin.indexWhere(
            (e) => e.kind == 'tag' && e.tag?.code == parentCode,
          );

          if (binnedParentIndex != -1) {
            final binnedParentEntry = _bin[binnedParentIndex];
            final restoredTag = binnedParentEntry.tag!;
            restoredTag.items.add(entry.item!);

            _tags[parentCode] = restoredTag;
            _bin.removeWhere(
              (e) => e.id == entry.id || e.id == binnedParentEntry.id,
            );
            message =
                'Restored "${entry.item!.label}" along with its parent tag "${restoredTag.title}" ($parentCode).';
          } else {
            // Fallback: parent tag was permanently deleted — recreate it so the item isn't stranded
            final newCode = _tags.containsKey(parentCode)
                ? _generateCode()
                : parentCode;
            final title = entry.parentTagTitle ?? 'Restored Tag';

            _tags[newCode] = RogerTag(
              code: newCode,
              title: title,
              items: [entry.item!],
            );
            _bin.removeWhere((e) => e.id == entry.id);
            message =
                'Parent tag was deleted, so "${entry.item!.label}" was restored to a new tag "$title" ($newCode).';
          }
        }
      }
      _bin.removeWhere((e) => e.id == entry.id);
    });
    _saveTags();
    _saveBin();
    return message;
  }

  void _showAddTagDialog() {
    final titleController = TextEditingController();
    final itemLabelController = TextEditingController();
    final itemValueController = TextEditingController();
    String selectedType = 'link';
    List<String> pickedImagePaths = [];
    List<String> pickedVideoPaths = [];
    List<String> pickedDocPaths = [];
    List<String> pickedDocNames = [];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New RogerTag'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Tag Title',
                    hintText: 'e.g. DSA Notes',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'First Media Type (optional)',
                  ),
                  items: const ['image', 'video', 'document', 'link', 'note']
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(labelForMediaType(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        selectedType = value;
                        pickedImagePaths.clear();
                        pickedVideoPaths.clear();
                        pickedDocPaths.clear();
                        pickedDocNames.clear();
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: itemLabelController,
                  decoration: const InputDecoration(
                    labelText: 'Media Label',
                    hintText: 'e.g. Whiteboard Photo',
                  ),
                ),
                const SizedBox(height: 12),
                if (selectedType == 'image') ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalImages(
                              ImageSource.gallery,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedImagePaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalImages(
                              ImageSource.camera,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedImagePaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Camera'),
                        ),
                      ),
                    ],
                  ),
                  if (pickedImagePaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 100,
                      width: 260,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: pickedImagePaths.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final imgPath = pickedImagePaths[index];
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(imgPath),
                                  height: 100,
                                  width: 100,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () async {
                                    final removed = pickedImagePaths[index];
                                    setDialogState(
                                      () => pickedImagePaths.removeAt(index),
                                    );
                                    await deleteLocalFileIfExists(removed);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${pickedImagePaths.length} image(s) selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ] else if (selectedType == 'video') ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalVideos(
                              ImageSource.gallery,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedVideoPaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.video_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalVideos(
                              ImageSource.camera,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedVideoPaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.videocam_outlined),
                          label: const Text('Record'),
                        ),
                      ),
                    ],
                  ),
                  if (pickedVideoPaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${pickedVideoPaths.length} video(s) selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    ...pickedVideoPaths.asMap().entries.map((entry) {
                      final index = entry.key;
                      final videoPath = entry.value;
                      return Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              videoPath.split(Platform.pathSeparator).last,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              final removed = pickedVideoPaths[index];
                              setDialogState(
                                () => pickedVideoPaths.removeAt(index),
                              );
                              await deleteLocalFileIfExists(removed);
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                ] else if (selectedType == 'document') ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      final docs = await pickAndSaveLocalDocuments();
                      if (docs.isNotEmpty) {
                        setDialogState(() {
                          for (final doc in docs) {
                            pickedDocPaths.add(doc.path);
                            pickedDocNames.add(doc.name);
                          }
                          if (itemLabelController.text.trim().isEmpty &&
                              pickedDocNames.length == 1) {
                            itemLabelController.text = pickedDocNames.first;
                          }
                        });
                      }
                    },
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      pickedDocNames.isEmpty
                          ? 'Pick Document(s)'
                          : 'Add More Document(s)',
                    ),
                  ),
                  if (pickedDocNames.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${pickedDocNames.length} document(s) selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    ...pickedDocNames.asMap().entries.map((entry) {
                      final index = entry.key;
                      final docName = entry.value;
                      return Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              docName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              final removedPath = pickedDocPaths[index];
                              setDialogState(() {
                                pickedDocPaths.removeAt(index);
                                pickedDocNames.removeAt(index);
                              });
                              await deleteLocalFileIfExists(removedPath);
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                ] else
                  TextField(
                    controller: itemValueController,
                    maxLines: selectedType == 'note' ? 3 : 1,
                    decoration: InputDecoration(
                      labelText: selectedType == 'note' ? 'Note Text' : 'URL',
                      hintText: selectedType == 'note'
                          ? 'Write a quick reminder...'
                          : 'https://...',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                for (final path in [
                  ...pickedImagePaths,
                  ...pickedVideoPaths,
                  ...pickedDocPaths,
                ]) {
                  await deleteLocalFileIfExists(path);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim();
                final itemLabel = itemLabelController.text.trim();
                if (title.isEmpty) return;

                final List<String> itemValues;
                if (selectedType == 'image') {
                  itemValues = pickedImagePaths;
                } else if (selectedType == 'video') {
                  itemValues = pickedVideoPaths;
                } else if (selectedType == 'document') {
                  itemValues = pickedDocPaths;
                } else {
                  final textValue = itemValueController.text.trim();
                  itemValues = textValue.isEmpty ? [] : [textValue];
                }

                final newCode = _generateCode();
                final initialItems = <MediaItem>[];
                for (var i = 0; i < itemValues.length; i++) {
                  final value = itemValues[i];
                  if (value.isEmpty) continue;

                  final label = itemLabel.isNotEmpty
                      ? (itemValues.length > 1
                            ? '$itemLabel ${i + 1}'
                            : itemLabel)
                      : (selectedType == 'document'
                            ? pickedDocNames[i]
                            : labelForMediaType(selectedType));

                  initialItems.add(
                    MediaItem(type: selectedType, label: label, value: value),
                  );
                }

                setState(() {
                  _tags[newCode] = RogerTag(
                    code: newCode,
                    title: title,
                    items: initialItems,
                  );
                  _controller.text = newCode.replaceFirst('#', '');
                  _lookupCode(newCode);
                });
                _saveTags();
                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text('Saved! Write $newCode on your paper.'),
                  ),
                );
              },
              child: const Text('Generate Code'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagCard(RogerTag tag, {bool highlighted = false}) {
    final count = tag.items.length;
    final subtitleText = count == 1
        ? '1 item attached'
        : '$count items attached';
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      color: highlighted
          ? colorScheme.primaryContainer.withValues(alpha: 0.35)
          : null,
      child: ListTile(
        leading: Container(
          width: 78,
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(7),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              tag.code,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimaryContainer,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        title: Text(
          tag.title,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.fade,
        ),
        subtitle: Text(
          subtitleText,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Move to Bin',
          onPressed: () => _deleteTag(tag.code),
        ),
        onTap: () => _openTagDetail(tag),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedTagsList = _tags.values.toList().reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('RogerTag'),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _bin.isNotEmpty,
              label: Text('${_bin.length}'),
              child: const Icon(Icons.auto_delete_outlined),
            ),
            tooltip: 'Open Bin',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BinScreen(
                  entries: _bin,
                  onRestore: _restoreBinEntry,
                  onDeleteForever: _permanentlyDeleteBinEntry,
                  onEmptyBin: _emptyBin,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTagDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Tag'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onChanged: _lookupCode,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Enter Tag Code',
                      prefixText: '# ',
                      prefixStyle: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                      hintText: 'A4K9',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _openScanner,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Scan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _statusMessage,
              style: TextStyle(color: Colors.grey[400], fontSize: 14),
            ),
            if (_result != null) ...[
              const SizedBox(height: 12),
              _buildTagCard(_result!, highlighted: true),
            ],
            const SizedBox(height: 20),
            Text(
              'Saved Tags (${savedTagsList.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: savedTagsList.isEmpty
                  ? Center(
                      child: Text(
                        'No saved tags yet. Tap "New Tag" to create one.',
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: savedTagsList.length,
                      itemBuilder: (context, index) {
                        return _buildTagCard(savedTagsList[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class TagDetailScreen extends StatefulWidget {
  final RogerTag tag;
  final Future<void> Function() onSave;
  final VoidCallback onDeleteTag;
  final void Function(MediaItem item) onMoveItemToBin;
  final void Function(String newTitle) onRenameTag;

  const TagDetailScreen({
    super.key,
    required this.tag,
    required this.onSave,
    required this.onDeleteTag,
    required this.onMoveItemToBin,
    required this.onRenameTag,
  });

  @override
  State<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends State<TagDetailScreen> {
  void _showImagePreview(String label, String imagePath) {
    final file = File(imagePath);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image file not found on device.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(label),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ],
            ),
            Flexible(
              child: InteractiveViewer(
                child: Image.file(file, fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddMediaDialog() {
    final labelController = TextEditingController();
    final valueController = TextEditingController();
    String selectedType = 'link';
    List<String> pickedImagePaths = [];
    List<String> pickedVideoPaths = [];
    List<String> pickedDocPaths = [];
    List<String> pickedDocNames = [];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Media Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const ['image', 'video', 'document', 'link', 'note']
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(labelForMediaType(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        selectedType = value;
                        pickedImagePaths.clear();
                        pickedVideoPaths.clear();
                        pickedDocPaths.clear();
                        pickedDocNames.clear();
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: labelController,
                  decoration: const InputDecoration(
                    labelText: 'Label',
                    hintText: 'e.g. Whiteboard Photo',
                  ),
                ),
                const SizedBox(height: 12),
                if (selectedType == 'image') ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalImages(
                              ImageSource.gallery,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedImagePaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalImages(
                              ImageSource.camera,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedImagePaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Camera'),
                        ),
                      ),
                    ],
                  ),
                  if (pickedImagePaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 100,
                      width: 260,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: pickedImagePaths.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final imgPath = pickedImagePaths[index];
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(imgPath),
                                  height: 100,
                                  width: 100,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () async {
                                    final removed = pickedImagePaths[index];
                                    setDialogState(
                                      () => pickedImagePaths.removeAt(index),
                                    );
                                    await deleteLocalFileIfExists(removed);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${pickedImagePaths.length} image(s) selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ] else if (selectedType == 'video') ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalVideos(
                              ImageSource.gallery,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedVideoPaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.video_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalVideos(
                              ImageSource.camera,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => pickedVideoPaths.addAll(paths),
                              );
                            }
                          },
                          icon: const Icon(Icons.videocam_outlined),
                          label: const Text('Record'),
                        ),
                      ),
                    ],
                  ),
                  if (pickedVideoPaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${pickedVideoPaths.length} video(s) selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    ...pickedVideoPaths.asMap().entries.map((entry) {
                      final index = entry.key;
                      final videoPath = entry.value;
                      return Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              videoPath.split(Platform.pathSeparator).last,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              final removed = pickedVideoPaths[index];
                              setDialogState(
                                () => pickedVideoPaths.removeAt(index),
                              );
                              await deleteLocalFileIfExists(removed);
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                ] else if (selectedType == 'document') ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      final docs = await pickAndSaveLocalDocuments();
                      if (docs.isNotEmpty) {
                        setDialogState(() {
                          for (final doc in docs) {
                            pickedDocPaths.add(doc.path);
                            pickedDocNames.add(doc.name);
                          }
                          if (labelController.text.trim().isEmpty &&
                              pickedDocNames.length == 1) {
                            labelController.text = pickedDocNames.first;
                          }
                        });
                      }
                    },
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      pickedDocNames.isEmpty
                          ? 'Pick Document(s)'
                          : 'Add More Document(s)',
                    ),
                  ),
                  if (pickedDocNames.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${pickedDocNames.length} document(s) selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    ...pickedDocNames.asMap().entries.map((entry) {
                      final index = entry.key;
                      final docName = entry.value;
                      return Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              docName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              final removedPath = pickedDocPaths[index];
                              setDialogState(() {
                                pickedDocPaths.removeAt(index);
                                pickedDocNames.removeAt(index);
                              });
                              await deleteLocalFileIfExists(removedPath);
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                ] else
                  TextField(
                    controller: valueController,
                    maxLines: selectedType == 'note' ? 3 : 1,
                    decoration: InputDecoration(
                      labelText: selectedType == 'note' ? 'Note Text' : 'URL',
                      hintText: selectedType == 'note'
                          ? 'Write a quick note...'
                          : 'https://...',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                for (final path in [
                  ...pickedImagePaths,
                  ...pickedVideoPaths,
                  ...pickedDocPaths,
                ]) {
                  await deleteLocalFileIfExists(path);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final label = labelController.text.trim();
                final List<String> itemValues;
                if (selectedType == 'image') {
                  itemValues = pickedImagePaths;
                } else if (selectedType == 'video') {
                  itemValues = pickedVideoPaths;
                } else if (selectedType == 'document') {
                  itemValues = pickedDocPaths;
                } else {
                  final textValue = valueController.text.trim();
                  itemValues = textValue.isEmpty ? [] : [textValue];
                }
                if (itemValues.isEmpty) return;

                setState(() {
                  for (var i = 0; i < itemValues.length; i++) {
                    final value = itemValues[i];
                    if (value.isEmpty) continue;

                    final itemLabel = label.isNotEmpty
                        ? (itemValues.length > 1 ? '$label ${i + 1}' : label)
                        : (selectedType == 'document'
                              ? pickedDocNames[i]
                              : labelForMediaType(selectedType));

                    widget.tag.items.add(
                      MediaItem(
                        type: selectedType,
                        label: itemLabel,
                        value: value,
                      ),
                    );
                  }
                });
                widget.onSave();
                Navigator.pop(dialogContext);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRenameTagDialog() {
    final controller = TextEditingController(text: widget.tag.title);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tag Title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final newTitle = controller.text.trim();
              if (newTitle.isEmpty) return;
              widget.onRenameTag(newTitle);
              setState(() {});
              Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditMediaDialog(int index) {
    final item = widget.tag.items[index];
    final isLocalImage = item.type == 'image';
    final isLocalVideo =
        item.type == 'video' &&
        !item.value.startsWith('http://') &&
        !item.value.startsWith('https://');
    final isLocalDoc =
        item.type == 'document' &&
        !item.value.startsWith('http://') &&
        !item.value.startsWith('https://');
    final isLocalFile = isLocalImage || isLocalVideo || isLocalDoc;

    final labelController = TextEditingController(text: item.label);
    final valueController = TextEditingController(
      text: isLocalFile ? '' : item.value,
    );
    String? replacementPath;
    String? replacementName;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit ${labelForMediaType(item.type)}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: labelController,
                  decoration: const InputDecoration(labelText: 'Label'),
                ),
                const SizedBox(height: 12),
                if (isLocalImage) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalImages(
                              ImageSource.gallery,
                              allowMultiple: false,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => replacementPath = paths.first,
                              );
                            }
                          },
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Replace'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalImages(
                              ImageSource.camera,
                              allowMultiple: false,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => replacementPath = paths.first,
                              );
                            }
                          },
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Camera'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(replacementPath ?? item.value),
                      height: 140,
                      width: 260,
                      fit: BoxFit.cover,
                    ),
                  ),
                ] else if (isLocalVideo) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalVideos(
                              ImageSource.gallery,
                              allowMultiple: false,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => replacementPath = paths.first,
                              );
                            }
                          },
                          icon: const Icon(Icons.video_library_outlined),
                          label: const Text('Replace'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final paths = await pickAndSaveLocalVideos(
                              ImageSource.camera,
                              allowMultiple: false,
                            );
                            if (paths.isNotEmpty) {
                              setDialogState(
                                () => replacementPath = paths.first,
                              );
                            }
                          },
                          icon: const Icon(Icons.videocam_outlined),
                          label: const Text('Record'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    replacementPath != null
                        ? 'New video: ${replacementPath!.split(Platform.pathSeparator).last}'
                        : 'Keeping current video',
                    overflow: TextOverflow.ellipsis,
                  ),
                ] else if (isLocalDoc) ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      final docs = await pickAndSaveLocalDocuments(
                        allowMultiple: false,
                      );
                      if (docs.isNotEmpty) {
                        setDialogState(() {
                          replacementPath = docs.first.path;
                          replacementName = docs.first.name;
                        });
                      }
                    },
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      replacementName != null
                          ? 'Selected: $replacementName'
                          : 'Replace Document',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    replacementName != null
                        ? 'New document will replace the current file on Save.'
                        : 'Keeping current document',
                    overflow: TextOverflow.ellipsis,
                  ),
                ] else
                  TextField(
                    controller: valueController,
                    maxLines: item.type == 'note' ? 4 : 1,
                    decoration: InputDecoration(
                      labelText: item.type == 'note' ? 'Note Text' : 'URL',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                if (replacementPath != null) {
                  await deleteLocalFileIfExists(replacementPath!);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final newLabel = labelController.text.trim();
                final newValue = isLocalFile
                    ? (replacementPath ?? item.value)
                    : valueController.text.trim();
                if (newValue.isEmpty) return;

                final oldPathToDelete = (isLocalFile && replacementPath != null)
                    ? item.value
                    : null;

                setState(() {
                  widget.tag.items[index] = MediaItem(
                    type: item.type,
                    label: newLabel.isEmpty
                        ? labelForMediaType(item.type)
                        : newLabel,
                    value: newValue,
                  );
                });
                await widget.onSave();
                if (oldPathToDelete != null) {
                  await deleteLocalFileIfExists(oldPathToDelete);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteMediaItem(int index) async {
    final item = widget.tag.items[index];
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Move attachment to Bin?',
      message:
          'Move "${item.label}" (${labelForMediaType(item.type)}) to the Bin? You can restore it within 30 days.',
    );
    if (!confirmed) return;

    setState(() {
      widget.tag.items.removeAt(index);
    });
    widget.onMoveItemToBin(item);
    widget.onSave();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                widget.tag.code,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Tooltip(
                message: widget.tag.title,
                triggerMode: TooltipTriggerMode.tap,
                preferBelow: true,
                showDuration: const Duration(seconds: 3),
                child: Text(
                  widget.tag.title,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Rename Tag',
            onPressed: _showRenameTagDialog,
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            tooltip: 'Move Tag to Bin',
            onPressed: widget.onDeleteTag,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMediaDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Media'),
      ),
      body: widget.tag.items.isEmpty
          ? Center(
              child: Text(
                'No media items yet. Tap "Add Media" to attach one.',
                style: TextStyle(color: Colors.grey[500]),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: widget.tag.items.length,
              itemBuilder: (context, index) {
                final item = widget.tag.items[index];
                final isNote = item.type == 'note';
                final isImage = item.type == 'image';
                final isVideo =
                    item.type == 'video' &&
                    !item.value.startsWith('http://') &&
                    !item.value.startsWith('https://');
                final isLocalDoc =
                    item.type == 'document' &&
                    !item.value.startsWith('http://') &&
                    !item.value.startsWith('https://');

                return Card(
                  child: ListTile(
                    leading: isImage && File(item.value).existsSync()
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.file(
                              File(item.value),
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Icon(iconForMediaType(item.type)),
                    title: Text(item.label),
                    subtitle: Text(
                      isImage
                          ? 'Image (tap to view)'
                          : isVideo
                          ? 'Video (tap to play)'
                          : isLocalDoc
                          ? 'Document (tap to open)'
                          : item.value,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isNote && !isImage && !isVideo)
                          const Icon(Icons.open_in_new, size: 18),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          tooltip: 'Edit item',
                          onPressed: () => _showEditMediaDialog(index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Remove item',
                          onPressed: () => _deleteMediaItem(index),
                        ),
                      ],
                    ),
                    onTap: isNote
                        ? null
                        : isImage
                        ? () => _showImagePreview(item.label, item.value)
                        : isVideo
                        ? () => showDialog(
                            context: context,
                            builder: (_) => LocalVideoPlayerDialog(
                              label: item.label,
                              videoPath: item.value,
                            ),
                          )
                        : isLocalDoc
                        ? () => OpenFilex.open(item.value)
                        : () => openExternalUrl(context, item.value),
                  ),
                );
              },
            ),
    );
  }
}
