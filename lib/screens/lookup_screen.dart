import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bin_screen.dart';
import 'scanner_screen.dart';
import 'tag_detail_screen.dart';
import 'settings_screen.dart';

import '../models/binned_entry.dart';
import '../models/media_item.dart';
import '../models/roger_tag.dart';
import '../services/media_file_service.dart';
import '../services/backup_service.dart';
import '../widgets/floating_action_pill.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/animations.dart';
import '../core/app_settings.dart';

enum SearchMode { code, label }

class LookupScreen extends StatefulWidget {
  const LookupScreen({super.key});

  @override
  State<LookupScreen> createState() => _LookupScreenState();
}

class _LookupScreenState extends State<LookupScreen> {
  SearchMode _searchMode = SearchMode.code;
  double _switchTurns = 0;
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

  List<RogerTag> _results = [];
  String _statusMessage = 'Scan a code, type one, or pick a saved tag below';
  bool _favoritesOnly = false;
  final Set<String> _deletingCodes = {};
  final Map<String, GlobalKey> _itemKeys = {};
  final Map<String, double> _lastTopOffsets = {};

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
    final raw = input.trim();
    setState(() {
      if (raw.isEmpty) {
        _results = [];
        _statusMessage = 'Scan a code, type one, or pick a saved tag below';
        return;
      }

      if (_searchMode == SearchMode.code) {
        final cleaned = raw.toUpperCase().replaceFirst(RegExp(r'^#+'), '');
        if (cleaned.isEmpty) {
          _results = [];
          _statusMessage = 'Scan a code, type one, or pick a saved tag below';
          return;
        }
        final code = '#$cleaned';
        final matchedKey = _findBestTagMatch(code);
        if (matchedKey != null) {
          _results = [_tags[matchedKey]!];
          _statusMessage = matchedKey == code
              ? 'Tag Found!'
              : 'Auto-corrected "$code" -> $matchedKey';
        } else {
          _results = [];
          _statusMessage = 'No tag found for "$code"';
        }
      } else {
        final query = raw.toLowerCase();
        final matches = _tags.values
            .where((t) => t.title.toLowerCase().contains(query))
            .toList();
        _results = matches;
        if (matches.isEmpty) {
          _statusMessage = 'No tags found matching "$raw"';
        } else if (matches.length == 1) {
          _statusMessage = '1 tag found matching "$raw"';
        } else {
          _statusMessage = '${matches.length} tags found matching "$raw"';
        }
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

  void _toggleFavorite(String code) {
    final tag = _tags[code];
    if (tag == null) return;

    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      final prefix = _favoritesOnly ? 'fav_' : 'all_';
      _lastTopOffsets.clear();
      for (final entry in _itemKeys.entries) {
        if (!entry.key.startsWith(prefix)) continue;
        final ctx = entry.value.currentContext;
        if (ctx != null) {
          final box = ctx.findRenderObject() as RenderBox?;
          if (box != null && box.hasSize) {
            final tagCode = entry.key.substring(prefix.length);
            _lastTopOffsets[tagCode] = box.localToGlobal(Offset.zero).dy;
          }
        }
      }
    }

    setState(() {
      tag.isFavorite = !tag.isFavorite;
    });
    _saveTags();
  }

  Future<void> _openScanner() async {
    final scannedCode = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );

    if (scannedCode == null || scannedCode.isEmpty || !mounted) return;

    setState(() {
      _searchMode = SearchMode.code;
    });
    _controller.text = scannedCode.replaceFirst(RegExp(r'^#+'), '');
    _lookupCode(scannedCode);

    if (!AppSettings.openTagAutomatically.value) return;

    final cleaned = scannedCode.trim().toUpperCase().replaceFirst(
      RegExp(r'^#+'),
      '',
    );
    final matchedKey = _findBestTagMatch('#$cleaned');
    if (matchedKey == null) return;

    final tag = _tags[matchedKey]!;

    if (AppSettings.openSingleAttachment.value && tag.items.length == 1) {
      await _openTagDetail(tag, autoOpenSingleItem: true);
    } else {
      await _openTagDetail(tag);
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
    if (!confirmed || !mounted) return;

    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      setState(() => _deletingCodes.add(code));
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
    }

    setState(() {
      _deletingCodes.remove(code);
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
      if (_results.any((t) => t.code == code)) {
        _results.removeWhere((t) => t.code == code);
        _statusMessage = 'Moved $code to Bin';
      }
    });
    _saveTags();
    _saveBin();
  }

  Future<void> _openTagDetail(
    RogerTag tag, {
    bool autoOpenSingleItem = false,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TagDetailScreen(
          tag: tag,
          autoOpenSingleItem: autoOpenSingleItem,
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
          onToggleFavorite: () => _toggleFavorite(tag.code),
        ),
      ),
    );
    // Refresh item counts and search match when returning
    setState(() {
      _results.removeWhere((t) => !_tags.containsKey(t.code));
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

  Future<String?> _exportFullBackup() {
    return BackupService.exportFullBackup(
      tagsJson: _tags.values
          .map((tag) => {'code': tag.code, ...tag.toJson()})
          .toList(),
      binnedJson: _bin.map((entry) => entry.toJson()).toList(),
    );
  }

  Future<String?> _importFullBackup() async {
    final decoded = await BackupService.pickAndRestoreFullBackup();
    if (decoded == null) return null;

    int restoredTags = 0;
    int restoredBin = 0;

    setState(() {
      final tagsList = decoded['tags'];
      if (tagsList is List) {
        for (final raw in tagsList.whereType()) {
          final tagMap = Map<String, dynamic>.from(raw);
          final code = tagMap['code'] as String?;
          if (code == null || code.isEmpty) continue;
          _tags[code] = RogerTag.fromJson(code, tagMap);
          restoredTags++;
        }
      }

      final binList = decoded['bin'];
      if (binList is List) {
        final existingIds = _bin.map((e) => e.id).toSet();
        for (final raw in binList.whereType()) {
          final entry = BinnedEntry.fromJson(Map<String, dynamic>.from(raw));
          if (!existingIds.contains(entry.id)) {
            _bin.add(entry);
            existingIds.add(entry.id);
            restoredBin++;
          }
        }
      }

      _results = [];
    });

    await _saveTags();
    await _saveBin();

    final fileCount = decoded['fileCount'] as int? ?? 0;
    return 'Restored $restoredTags tag(s), $restoredBin bin item(s), and $fileCount file(s).';
  }

  void _showAddTagDialog() {
    final titleController = TextEditingController();
    final itemLabelController = TextEditingController();
    final itemValueController = TextEditingController();
    String selectedType = 'link';
    String? titleError;
    String? contentError;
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
                  onChanged: (_) {
                    if (titleError != null) {
                      setDialogState(() => titleError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Tag Title',
                    hintText: 'e.g. DSA Notes',
                    errorText: titleError,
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
                          child: Text(labelForItemType(type)),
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
                        contentError = null;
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
                              setDialogState(() {
                                pickedImagePaths.addAll(paths);
                                contentError = null;
                              });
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
                              setDialogState(() {
                                pickedImagePaths.addAll(paths);
                                contentError = null;
                              });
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
                              setDialogState(() {
                                pickedVideoPaths.addAll(paths);
                                contentError = null;
                              });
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
                              setDialogState(() {
                                pickedVideoPaths.addAll(paths);
                                contentError = null;
                              });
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
                          contentError = null;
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
                    onChanged: (_) {
                      if (contentError != null) {
                        setDialogState(() => contentError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: selectedType == 'note' ? 'Note Text' : 'URL',
                      hintText: selectedType == 'note'
                          ? 'Write a quick reminder...'
                          : 'https://...',
                      errorText: contentError,
                    ),
                  ),
                if (contentError != null &&
                    (selectedType == 'image' ||
                        selectedType == 'video' ||
                        selectedType == 'document')) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      contentError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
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

                String? missingContentMessage;
                if (selectedType == 'document' && pickedDocPaths.isEmpty) {
                  missingContentMessage = 'Please pick at least one document';
                } else if (selectedType == 'image' &&
                    pickedImagePaths.isEmpty) {
                  missingContentMessage = 'Please pick at least one image';
                } else if (selectedType == 'video' &&
                    pickedVideoPaths.isEmpty) {
                  missingContentMessage = 'Please pick a video';
                } else if ((selectedType == 'note' || selectedType == 'link') &&
                    itemValueController.text.trim().isEmpty) {
                  missingContentMessage = selectedType == 'note'
                      ? 'Note cannot be empty'
                      : 'Please enter a valid link';
                }

                // Check content first
                if (missingContentMessage != null) {
                  setDialogState(() {
                    contentError = missingContentMessage;
                    titleError = null;
                  });
                  return;
                }

                // Check Title if content is valid
                if (title.isEmpty) {
                  setDialogState(() {
                    titleError = 'Tag title is required';
                    contentError = null;
                  });
                  return;
                }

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
                            : labelForItemType(selectedType));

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
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final isDeleting = _deletingCodes.contains(tag.code);
    final animDuration = noAnim
        ? Duration.zero
        : const Duration(milliseconds: 400);

    final card = AnimatedOpacity(
      key: highlighted ? ValueKey('res_${tag.code}') : null,
      duration: animDuration,
      opacity: isDeleting ? 0.0 : 1.0,
      curve: Curves.easeOut,
      child: AnimatedAlign(
        duration: animDuration,
        curve: Curves.easeInOutCubic,
        alignment: Alignment.topCenter,
        heightFactor: isDeleting ? 0.0 : 1.0,
        child: ClipRect(
          child: Card(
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
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  JiggleStarButton(
                    isFavorite: tag.isFavorite,
                    color: colorScheme.primary,
                    tooltip: tag.isFavorite
                        ? 'Remove from Favorites'
                        : 'Add to Favorites',
                    noAnim: noAnim,
                    onPressed: () => _toggleFavorite(tag.code),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Move to Bin',
                    onPressed: () => _deleteTag(tag.code),
                  ),
                ],
              ),
              onTap: () => _openTagDetail(tag),
            ),
          ),
        ),
      ),
    );

    if (highlighted) {
      return card;
    }

    final keyId = '${_favoritesOnly ? 'fav' : 'all'}_${tag.code}';
    final itemKey = _itemKeys.putIfAbsent(keyId, () => GlobalKey());

    return ReorderSlideItem(
      key: ValueKey(keyId),
      measureKey: itemKey,
      code: tag.code,
      lastTopOffsets: _lastTopOffsets,
      noAnim: noAnim,
      child: KeyedSubtree(key: itemKey, child: card),
    );
  }

  @override
  Widget build(BuildContext context) {
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final isSearchingByName =
        _searchMode == SearchMode.label && _controller.text.trim().isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;
    final savedTagsList = _tags.values.toList().reversed.toList()
      ..sort((a, b) => (b.isFavorite ? 1 : 0) - (a.isFavorite ? 1 : 0));

    final displayedTags = _favoritesOnly
        ? savedTagsList.where((t) => t.isFavorite).toList()
        : savedTagsList;

    return Scaffold(
      appBar: AppBar(
        title: ListenableBuilder(
          listenable: Listenable.merge([
            AppSettings.fontFamily,
            AppSettings.fixAppTitleFont,
          ]),
          builder: (context, _) {
            final isFixed = AppSettings.fixAppTitleFont.value;
            final family = isFixed
                ? 'PlusJakartaSans'
                : (AppSettings.fontFamily.value ?? 'PlusJakartaSans');
            final titleStyle = TextStyle(
              fontFamily: family,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            );

            return HeaderTitleHost(
              text: 'RogerTag',
              style: titleStyle,
              child: Text('RogerTag', style: titleStyle),
            );
          },
        ),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _bin.isNotEmpty,
              label: Text('${_bin.length}'),
              child: Icon(
                Icons.auto_delete_outlined,
                color: colorScheme.onSurfaceVariant,
              ),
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
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _controller,
                  onChanged: _lookupCode,
                  maxLines: 1,
                  textAlignVertical: TextAlignVertical.center,
                  textCapitalization: _searchMode == SearchMode.code
                      ? TextCapitalization.characters
                      : TextCapitalization.words,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 18,
                    ),
                    labelText: _searchMode == SearchMode.code
                        ? 'Enter Tag Code'
                        : 'Search by Tag Title',
                    prefixIcon: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: noAnim
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutBack,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                            );
                          },
                          child: _searchMode == SearchMode.code
                              ? Icon(
                                  Icons.tag_rounded,
                                  key: const ValueKey('prefix_code'),
                                  size: 27,
                                  color: colorScheme.primary,
                                )
                              : Icon(
                                  Icons.search_rounded,
                                  key: const ValueKey('prefix_label'),
                                  size: 27,
                                  color: colorScheme.primary,
                                ),
                        ),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    suffixIconConstraints: const BoxConstraints.tightFor(
                      height: 48,
                    ),
                    hintText: _searchMode == SearchMode.code
                        ? 'A4K9'
                        : 'e.g. Backpropagation',
                    counterText: '',
                    border: const OutlineInputBorder(),
                    suffixIcon: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_controller.text.isNotEmpty)
                            IconButton(
                              key: const ValueKey('clear_btn'),
                              tooltip: 'Clear',
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () {
                                _controller.clear();
                                _lookupCode('');
                              },
                            ),
                          IconButton(
                            key: const ValueKey('switch_mode_btn'),
                            tooltip: _searchMode == SearchMode.code
                                ? 'Switch to Name search'
                                : 'Switch to Code search',
                            onPressed: () {
                              setState(() {
                                _switchTurns += 0.5;
                                _searchMode = _searchMode == SearchMode.code
                                    ? SearchMode.label
                                    : SearchMode.code;
                              });
                              if (_controller.text.trim().isNotEmpty) {
                                _lookupCode(_controller.text);
                              }
                            },
                            icon: AnimatedRotation(
                              turns: _switchTurns,
                              duration: noAnim
                                  ? Duration.zero
                                  : const Duration(milliseconds: 260),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                size: 30,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _statusMessage,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                if (isSearchingByName) ...[
                  if (_results.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 110),
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          return _buildTagCard(
                            _results[index],
                            highlighted: true,
                          );
                        },
                      ),
                    ),
                  ],
                ] else ...[
                  if (_results.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          return _buildTagCard(
                            _results[index],
                            highlighted: true,
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AnimatedSwitcher(
                        duration: noAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) {
                          return Stack(
                            alignment: Alignment.centerLeft,
                            children: <Widget>[
                              ...previousChildren,
                              ?currentChild,
                            ],
                          );
                        },
                        child: Text(
                          _favoritesOnly
                              ? 'Favorites (${displayedTags.length})'
                              : 'Saved Tags (${savedTagsList.length})',
                          key: ValueKey('header_$_favoritesOnly'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      AnimatedScale(
                        scale: _favoritesOnly ? 1.04 : 1.0,
                        duration: noAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: FilterChip(
                          label: Text(
                            'Favorites',
                            style: TextStyle(
                              fontFamily: AppSettings.fontFamily.value,
                            ),
                          ),
                          showCheckmark: false,
                          avatar: AnimatedRotation(
                            turns: _favoritesOnly ? 0.0 : -0.06,
                            duration: noAnim
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: AnimatedSwitcher(
                              duration: noAnim
                                  ? Duration.zero
                                  : const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOut,
                              switchOutCurve: Curves.easeOut,
                              child: Icon(
                                _favoritesOnly
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                key: ValueKey('filter_star_$_favoritesOnly'),
                                size: 17,
                                color: _favoritesOnly
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          selected: _favoritesOnly,
                          onSelected: (selected) {
                            setState(() => _favoritesOnly = selected);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: noAnim
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        if (noAnim) return child;
                        final slide = Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(position: slide, child: child),
                        );
                      },
                      child: displayedTags.isEmpty
                          ? Center(
                              key: ValueKey('empty_$_favoritesOnly'),
                              child: Text(
                                _favoritesOnly
                                    ? 'No favorite tags yet. Tap the star icon on a tag to pin it.'
                                    : 'No saved tags yet. Tap "New Tag" to create one.',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.builder(
                              key: ValueKey('list_$_favoritesOnly'),
                              padding: const EdgeInsets.only(bottom: 110),
                              itemCount: displayedTags.length,
                              itemBuilder: (context, index) {
                                return _buildTagCard(displayedTags[index]);
                              },
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingActionPill(
              onSettings: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    onExportBackup: _exportFullBackup,
                    onImportBackup: _importFullBackup,
                  ),
                ),
              ),
              onScan: _openScanner,
              onNewTag: _showAddTagDialog,
            ),
          ),
        ],
      ),
    );
  }
}
