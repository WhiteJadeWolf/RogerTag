import 'package:flutter/material.dart';
import '../services/theme_controller.dart';
import 'appearance_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  final ThemeController themeController;
  final Future<String?> Function()? onExportBackup;
  final Future<String?> Function()? onImportBackup;

  const SettingsScreen({
    super.key,
    required this.themeController,
    this.onExportBackup,
    this.onImportBackup,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: themeController,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.palette_outlined,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    'Appearance',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    themeController.current.name,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AppearanceSettingsScreen(
                        themeController: themeController,
                      ),
                    ),
                  ),
                ),
              ),
              if (onExportBackup != null || onImportBackup != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      if (onExportBackup != null)
                        ListTile(
                          leading: Icon(
                            Icons.file_upload_rounded,
                            color: colorScheme.primary,
                          ),
                          title: Text(
                            'Export / Backup Tags',
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Save all tags, bin, and media as a .zip file',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: () async {
                            try {
                              final path = await onExportBackup!();
                              if (!context.mounted) return;
                              if (path != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Backup saved: $path'),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Export failed: $e')),
                              );
                            }
                          },
                        ),
                      if (onExportBackup != null && onImportBackup != null)
                        Divider(
                          height: 15,
                          indent: 16,
                          endIndent: 16,
                          color: colorScheme.outlineVariant,
                        ),
                      if (onImportBackup != null)
                        ListTile(
                          leading: Icon(
                            Icons.file_download_rounded,
                            color: colorScheme.primary,
                          ),
                          title: Text(
                            'Import / Restore Backup',
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Restore tags and media from a .zip file',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: () async {
                            try {
                              final message = await onImportBackup!();
                              if (!context.mounted) return;
                              if (message != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(message)),
                                );
                              }
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Restore failed: $e')),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
