import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_settings.dart';
import '../services/media_file_service.dart';

import 'theme_settings_screen.dart';
import 'font_settings_screen.dart';
import 'how_to_use_screen.dart';

class SettingsScreen extends StatelessWidget {
  final Future<String?> Function()? onExportBackup;
  final Future<String?> Function()? onImportBackup;

  const SettingsScreen({super.key, this.onExportBackup, this.onImportBackup});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ValueListenableBuilder(
              valueListenable: AppSettings.theme,
              builder: (context, palette, _) {
                return ListTile(
                  leading: Icon(
                    Icons.palette_outlined,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    'Themes',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    palette.name,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ThemeSettingsScreen(),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ValueListenableBuilder<String?>(
              valueListenable: AppSettings.fontFamily,
              builder: (context, _, _) {
                return ListTile(
                  leading: Icon(
                    Icons.text_fields_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    'Fonts',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    AppSettings.fontService.activeFontLabel,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FontSettingsScreen(),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ValueListenableBuilder<bool>(
              valueListenable: AppSettings.reduceAnimations,
              builder: (context, value, _) {
                return SwitchListTile(
                  secondary: Icon(
                    Icons.speed_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    'Reduce animations',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Disable transitions for smoother performance on low-end devices',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  value: value,
                  onChanged: AppSettings.setReduceAnimations,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                AppSettings.openTagAutomatically,
                AppSettings.openSingleAttachment,
              ]),
              builder: (context, _) {
                final autoOpen = AppSettings.openTagAutomatically.value;
                final openAttachment = AppSettings.openSingleAttachment.value;

                return Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        Icons.open_in_new_rounded,
                        color: colorScheme.primary,
                      ),
                      title: Text(
                        'Open Tag automatically',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Open a scanned tag right away',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      value: autoOpen,
                      onChanged: AppSettings.setOpenTagAutomatically,
                    ),
                    Divider(
                      height: 15,
                      indent: 16,
                      endIndent: 16,
                      color: colorScheme.outlineVariant,
                    ),
                    SwitchListTile(
                      secondary: Icon(
                        Icons.attach_file_rounded,
                        color: autoOpen
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        'Open attachment',
                        style: TextStyle(
                          color: autoOpen
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'If tag contains a single attachment',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      value: openAttachment,
                      onChanged: autoOpen
                          ? AppSettings.setOpenSingleAttachment
                          : null,
                    ),
                  ],
                );
              },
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
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      onTap: () async {
                        try {
                          final path = await onExportBackup!();
                          if (!context.mounted) return;
                          if (path != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Backup saved: $path')),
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
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      onTap: () async {
                        try {
                          final message = await onImportBackup!();
                          if (!context.mounted) return;
                          if (message != null) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(message)));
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
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.help_outline_rounded,
                  color: colorScheme.primary,
                ),
                title: Text(
                  'How to use',
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Quick guide and tips for writing scannable tags',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HowToUseScreen()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.code_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'Contribute',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'View source on GitHub',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    trailing: Icon(
                      Icons.open_in_new_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onTap: () => openExternalUrl(
                      context,
                      'https://github.com/WhiteJadeWolf/RogerTag',
                    ),
                  ),
                  Divider(
                    height: 15,
                    indent: 16,
                    endIndent: 16,
                    color: colorScheme.outlineVariant,
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.forum_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'Contact me',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'rogertag.dev@gmail.com',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    trailing: Icon(
                      Icons.open_in_new_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onTap: () async {
                      final uri = Uri(
                        scheme: 'mailto',
                        path: 'rogertag.dev@gmail.com',
                        query:
                            'subject=${Uri.encodeComponent('RogerTag Feedback')}',
                      );
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                  ),
                  Divider(
                    height: 15,
                    indent: 16,
                    endIndent: 16,
                    color: colorScheme.outlineVariant,
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.coffee_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'Support me',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Buy me a coffee',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    trailing: Icon(
                      Icons.open_in_new_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onTap: () => openExternalUrl(
                      context,
                      'https://ko-fi.com/whitejadewolf',
                    ),
                  ),
                  Divider(
                    height: 15,
                    indent: 16,
                    endIndent: 16,
                    color: colorScheme.outlineVariant,
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.info_outline_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'App Version',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      AppSettings.appVersion,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
