import 'package:flutter/material.dart';

import '../models/binned_entry.dart';
import '../models/media_item.dart';
import '../widgets/confirm_delete_dialog.dart';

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
  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bin'),
        actions: [
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: () async {
                  final confirmed = await confirmDeleteDialog(
                    context,
                    title: 'Empty Bin?',
                    message:
                        'Permanently delete all ${entries.length} item(s) and their local files? This cannot be undone.',
                  );
                  if (confirmed) {
                    await widget.onEmptyBin();
                    if (mounted) setState(() {});
                  }
                },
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
                final title = isTag
                    ? '${entry.tag?.title ?? 'Untitled'} (${entry.tag?.code ?? ''})'
                    : (entry.item?.label ?? 'Untitled attachment');
                final subtitle = isTag
                    ? 'Tag • ${entry.tag?.items.length ?? 0} attachment(s) • Deletes in ${entry.daysRemaining}d'
                    : 'Attachment from ${entry.parentTagTitle ?? entry.parentTagCode ?? 'tag'} • Deletes in ${entry.daysRemaining}d';

                return ListTile(
                  leading: Icon(
                    isTag
                        ? Icons.label_outline
                        : iconForMediaType(entry.item?.type ?? 'link'),
                  ),
                  title: Text(title),
                  subtitle: Text(subtitle),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.restore_rounded),
                        tooltip: 'Restore',
                        onPressed: () {
                          final message = widget.onRestore(entry);
                          setState(() {});
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(message)));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_forever_rounded),
                        tooltip: 'Delete forever',
                        onPressed: () async {
                          final confirmed = await confirmDeleteDialog(
                            context,
                            title: 'Delete forever?',
                            message:
                                'Permanently delete "$title" and any local files? This cannot be undone.',
                          );
                          if (confirmed) {
                            await widget.onDeleteForever(entry);
                            if (mounted) setState(() {});
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
