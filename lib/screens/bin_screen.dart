import 'package:flutter/material.dart';

import '../models/binned_entry.dart';
import '../models/media_item.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/animations.dart';

class BinScreen extends StatefulWidget {
  final List<BinnedEntry> entries;
  final String Function(BinnedEntry entry) onRestore;
  final Future<void> Function(BinnedEntry entry) onDeleteForever;
  final Future<void> Function() onEmptyBin;

  const BinScreen({
    super.key,
    required this.entries,
    required this.onRestore,
    required this.onDeleteForever,
    required this.onEmptyBin,
  });

  @override
  State<BinScreen> createState() => _BinScreenState();
}

class _BinScreenState extends State<BinScreen> {
  final Set<BinnedEntry> _removingEntries = {};

  Future<void> _restoreEntry(BinnedEntry entry) async {
    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      setState(() => _removingEntries.add(entry));
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
    }

    final message = widget.onRestore(entry);
    setState(() {
      _removingEntries.remove(entry);
    });
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _deleteEntryForever(BinnedEntry entry, String title) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete forever?',
      message:
          'Permanently delete "$title" and any local files? This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      setState(() => _removingEntries.add(entry));
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
    }

    await widget.onDeleteForever(entry);
    if (!mounted) return;
    setState(() {
      _removingEntries.remove(entry);
    });
  }

  Future<void> _emptyBin() async {
    final entries = widget.entries;
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Empty Bin?',
      message:
          'Permanently delete all ${entries.length} item(s) and their local files? This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      setState(() => _removingEntries.addAll(entries));
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
    }

    await widget.onEmptyBin();
    if (!mounted) return;
    setState(() {
      _removingEntries.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final animDuration = noAnim
        ? Duration.zero
        : const Duration(milliseconds: 400);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bin'),
        actions: [
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _emptyBin,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.delete_sweep_rounded),
                label: const Text('Empty Bin'),
              ),
            ),
        ],
      ),
      body: entries.isEmpty
          ? const Center(
              child: Text(
                'Bin is empty.\nDeleted tags and attachments stay here for 30 days.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                final isTag = entry.kind == 'tag';
                final isRemoving = _removingEntries.contains(entry);
                final title = isTag
                    ? '${entry.tag?.title ?? 'Untitled'} (${entry.tag?.code ?? ''})'
                    : (entry.item?.label ?? 'Untitled attachment');
                final subtitle = isTag
                    ? 'Tag • ${entry.tag?.items.length ?? 0} attachment(s) • Deletes in ${entry.daysRemaining}d'
                    : 'Attachment from ${entry.parentTagTitle ?? entry.parentTagCode ?? 'tag'} • Deletes in ${entry.daysRemaining}d';

                return AnimatedOpacity(
                  key: ObjectKey(entry),
                  duration: animDuration,
                  opacity: isRemoving ? 0.0 : 1.0,
                  curve: Curves.easeOut,
                  child: AnimatedAlign(
                    duration: animDuration,
                    curve: Curves.easeInOutCubic,
                    alignment: Alignment.topCenter,
                    heightFactor: isRemoving ? 0.0 : 1.0,
                    child: ClipRect(
                      child: ListTile(
                        leading: Icon(
                          isTag
                              ? Icons.label_outline
                              : iconForItemType(entry.item?.type ?? 'link'),
                        ),
                        title: Text(title),
                        subtitle: Text(subtitle),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RestoreSpinButton(
                              tooltip: 'Restore',
                              noAnim: noAnim,
                              onPressed: () => _restoreEntry(entry),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_forever_rounded),
                              tooltip: 'Delete forever',
                              onPressed: () =>
                                  _deleteEntryForever(entry, title),
                            ),
                          ],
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
