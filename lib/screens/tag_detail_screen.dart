import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';

import '../widgets/local_video_player_dialog.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/animations.dart';
import '../models/media_item.dart';
import '../models/roger_tag.dart';
import '../services/media_file_service.dart';

import 'image_viewer_screen.dart';

class TagDetailScreen extends StatefulWidget {
  final RogerTag tag;
  final Future<void> Function() onSave;
  final VoidCallback onDeleteTag;
  final void Function(MediaItem item) onMoveItemToBin;
  final void Function(String newTitle) onRenameTag;
  final VoidCallback onToggleFavorite;
  final bool autoOpenSingleItem;

  const TagDetailScreen({
    super.key,
    required this.tag,
    required this.onSave,
    required this.onDeleteTag,
    required this.onMoveItemToBin,
    required this.onRenameTag,
    required this.onToggleFavorite,
    this.autoOpenSingleItem = false,
  });

  @override
  State<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends State<TagDetailScreen> {
  final Set<MediaItem> _deletingItems = {};
  final _addIconKey = GlobalKey<NudgeIconState>();

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenSingleItem && widget.tag.items.length == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openItem(widget.tag.items.first);
      });
    }
  }

  void _openItem(MediaItem item) {
    final isNote = item.type == 'note';
    if (isNote) return;

    final isImage = item.type == 'image';
    final isVideo =
        item.type == 'video' &&
        !item.value.startsWith('http://') &&
        !item.value.startsWith('https://');
    final isLocalDoc =
        item.type == 'document' &&
        !item.value.startsWith('http://') &&
        !item.value.startsWith('https://');

    if (isImage) {
      _showImagePreview(item.label, item.value);
    } else if (isVideo) {
      showDialog(
        context: context,
        useSafeArea: false,
        builder: (_) =>
            LocalVideoPlayerDialog(label: item.label, videoPath: item.value),
      );
    } else if (isLocalDoc) {
      OpenFilex.open(item.value);
    } else {
      openExternalUrl(context, item.value);
    }
  }

  void _showImagePreview(String label, String imagePath) {
    final file = File(imagePath);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image file not found on device.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ImageViewerScreen(imagePath: imagePath, title: label),
      ),
    );
  }

  void _showAddItemDialog() {
    final labelController = TextEditingController();
    final valueController = TextEditingController();
    String selectedType = 'link';
    String? contentError;
    List<String> pickedImagePaths = [];
    List<String> pickedVideoPaths = [];
    List<String> pickedDocPaths = [];
    List<String> pickedDocNames = [];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Item'),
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
                                      Icons.close_rounded,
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
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              videoPath.split(Platform.pathSeparator).last,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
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
                            icon: const Icon(Icons.close_rounded, size: 18),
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
                    onChanged: (_) {
                      if (contentError != null) {
                        setDialogState(() => contentError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: selectedType == 'note' ? 'Note Text' : 'URL',
                      hintText: selectedType == 'note'
                          ? 'Write a quick note...'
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
                final label = labelController.text.trim();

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
                    valueController.text.trim().isEmpty) {
                  missingContentMessage = selectedType == 'note'
                      ? 'Note cannot be empty'
                      : 'Please enter a valid link';
                }

                if (missingContentMessage != null) {
                  setDialogState(() {
                    contentError = missingContentMessage;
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
                              : labelForItemType(selectedType));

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

  void _showEditItemDialog(int index) {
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
          title: Text('Edit ${labelForItemType(item.type)}'),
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
                        ? labelForItemType(item.type)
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

  Future<void> _deleteItem(int index) async {
    final item = widget.tag.items[index];
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Move attachment to Bin?',
      message:
          'Move "${item.label}" (${labelForItemType(item.type)}) to the Bin? You can restore it within 30 days.',
    );
    if (!confirmed || !mounted) return;

    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      setState(() => _deletingItems.add(item));
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
    }

    setState(() {
      _deletingItems.remove(item);
      widget.tag.items.removeAt(index);
    });
    widget.onMoveItemToBin(item);
    widget.onSave();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final noAnim = MediaQuery.disableAnimationsOf(context);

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
          JiggleStarButton(
            isFavorite: widget.tag.isFavorite,
            color: colorScheme.primary,
            tooltip: widget.tag.isFavorite
                ? 'Remove from Favorites'
                : 'Add to Favorites',
            noAnim: noAnim,
            onPressed: () {
              widget.onToggleFavorite();
              setState(() {});
            },
          ),
          PulseEditButton(
            tooltip: 'Rename Tag',
            noAnim: noAnim,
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
        onPressed: () async {
          await _addIconKey.currentState?.play();
          if (mounted) _showAddItemDialog();
        },
        icon: NudgeIcon(
          key: _addIconKey,
          icon: Icons.add_rounded,
          size: 27,
          noAnim: noAnim,
        ),
        label: const Text('Add Item'),
      ),
      body: widget.tag.items.isEmpty
          ? Center(
              child: Text(
                "No media items yet. Tap  'Add Item'  to attach one.",
                style: TextStyle(color: Colors.grey[500]),
              ),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              buildDefaultDragHandles: false,
              itemCount: widget.tag.items.length,
              proxyDecorator: (child, index, animation) {
                return AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(animation.value);
                    final scale = lerpDouble(1.0, 1.02, t)!;
                    final borderColor = Color.lerp(
                      Colors.transparent,
                      colorScheme.primary,
                      t,
                    )!;
                    final glowColor = colorScheme.primary.withValues(
                      alpha: 0.22 * t,
                    );

                    return Transform.scale(
                      scale: scale,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            bottom: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: borderColor,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 0.45 * t,
                                    ),
                                    blurRadius: 16 * t,
                                    offset: Offset(0, 6 * t),
                                  ),
                                  BoxShadow(
                                    color: glowColor,
                                    blurRadius: 12 * t,
                                    spreadRadius: 1 * t,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Material(
                            color: Colors.transparent,
                            elevation: 0,
                            child: child,
                          ),
                          Positioned.fill(
                            bottom: 10,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: borderColor,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  child: child,
                );
              },
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final item = widget.tag.items.removeAt(oldIndex);
                  widget.tag.items.insert(newIndex, item);
                });
                widget.onSave();
              },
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

                final isDeleting = _deletingItems.contains(item);
                final animDuration = noAnim
                    ? Duration.zero
                    : const Duration(milliseconds: 400);

                return ReorderableDelayedDragStartListener(
                  key: ObjectKey(item),
                  index: index,
                  child: AnimatedOpacity(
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
                          margin: const EdgeInsets.only(bottom: 10),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            splashColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            contentPadding: const EdgeInsets.only(
                              left: 14,
                              right: 12,
                              top: 4,
                              bottom: 4,
                            ),
                            leading: isImage && File(item.value).existsSync()
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.file(
                                      File(item.value),
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : isVideo
                                ? _VideoThumbnail(videoPath: item.value)
                                : Icon(iconForItemType(item.type)),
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
                                PulseEditButton(
                                  tooltip: 'Edit item',
                                  iconSize: 20,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(),
                                  noAnim: noAnim,
                                  onPressed: () => _showEditItemDialog(index),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                  ),
                                  tooltip: 'Remove item',
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _deleteItem(index),
                                ),
                              ],
                            ),
                            onTap: isNote ? null : () => _openItem(item),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _VideoThumbnail extends StatefulWidget {
  final String videoPath;
  const _VideoThumbnail({required this.videoPath});

  @override
  State<_VideoThumbnail> createState() => _VideoThumbnailState();
}

class _VideoThumbnailState extends State<_VideoThumbnail> {
  late final Future<String?> _thumbFuture = getVideoThumbnailPath(
    widget.videoPath,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _thumbFuture,
      builder: (context, snapshot) {
        final path = snapshot.data;
        if (path == null || !File(path).existsSync()) {
          return const SizedBox(
            width: 50,
            height: 50,
            child: Icon(Icons.videocam_rounded),
          );
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(File(path), fit: BoxFit.cover),
                Container(
                  color: Colors.black26,
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
