import 'package:flutter/material.dart';
import '../core/app_settings.dart';
import '../widgets/confirm_delete_dialog.dart';

class FontSettingsScreen extends StatefulWidget {
  const FontSettingsScreen({super.key});

  @override
  State<FontSettingsScreen> createState() => _FontSettingsScreenState();
}

class _FontSettingsScreenState extends State<FontSettingsScreen> {
  final Set<String> _deletingFonts = {};
  bool _importing = false;

  Future<void> _handleImport() async {
    setState(() => _importing = true);
    final success = await AppSettings.importCustomFont();
    if (!mounted) return;
    setState(() => _importing = false);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No font imported (canceled or invalid file).'),
        ),
      );
    }
  }

  Future<void> _deleteCustomFont(dynamic entry) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Remove custom font?',
      message:
          'Delete "${entry.name}" from RogerTag? '
          'If it is currently active, the app will switch back to System Default.',
    );
    if (!confirmed || !mounted) return;

    final noAnim = MediaQuery.disableAnimationsOf(context);
    if (!noAnim) {
      setState(() => _deletingFonts.add(entry.id));
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
    }

    await AppSettings.removeCustomFont(entry.id);
    if (!mounted) return;
    setState(() => _deletingFonts.remove(entry.id));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final animDuration = noAnim
        ? Duration.zero
        : const Duration(milliseconds: 400);

    return Scaffold(
      appBar: AppBar(title: const Text('Font')),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AppSettings.fontService,
          AppSettings.fixAppTitleFont,
          AppSettings.extendedUiMode,
        ]),
        builder: (context, _) {
          final fontService = AppSettings.fontService;
          final selectedId = fontService.selectedId;
          final activeFamily = fontService.activeFontFamily;
          final isTitleFixed = AppSettings.fixAppTitleFont.value;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Live preview card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PREVIEW',
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.2,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'RogerTag',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFamily: isTitleFixed
                            ? 'PlusJakartaSans'
                            : (activeFamily ?? 'PlusJakartaSans'),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'The quick brown fox jumps over the lazy dog. 0123456789',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: activeFamily,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Fix app title toggle
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SwitchListTile(
                  title: const Text('Fix app title font'),
                  subtitle: Text(
                    isTitleFixed
                        ? 'Keeping "RogerTag" in default font'
                        : 'Following the selected app font',
                  ),
                  value: isTitleFixed,
                  onChanged: AppSettings.setFixAppTitleFont,
                ),
              ),

              // Built-in presets
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Built-in Fonts',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              ...FontService.availablePresets.map((option) {
                final isSelected = selectedId == option.id;
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: isSelected
                          ? colorScheme.primary
                          : Colors.transparent,
                    ),
                  ),
                  child: ListTile(
                    title: Text(
                      option.label,
                      style: TextStyle(fontFamily: option.family),
                    ),
                    subtitle: Text(
                      'Aa Bb Cc  •  123',
                      style: TextStyle(
                        fontFamily: option.family,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: colorScheme.primary,
                          )
                        : const Icon(Icons.circle_outlined),
                    onTap: () => AppSettings.setFont(option.id),
                  ),
                );
              }),

              const SizedBox(height: 20),

              // Custom imported fonts section
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Custom Fonts',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (fontService.customFonts.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 12),
                  child: Text(
                    'No custom fonts imported yet.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ...fontService.customFonts.map((entry) {
                final isSelected = selectedId == entry.id;
                final isDeleting = _deletingFonts.contains(entry.id);

                return AnimatedOpacity(
                  key: ValueKey(entry.id),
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
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isSelected
                                ? colorScheme.primary
                                : Colors.transparent,
                          ),
                        ),
                        child: ListTile(
                          title: Text(
                            entry.name,
                            style: TextStyle(fontFamily: entry.family),
                          ),
                          subtitle: Text(
                            'Aa Bb Cc  •  123',
                            style: TextStyle(
                              fontFamily: entry.family,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.delete_forever_rounded),
                                color: colorScheme.error,
                                tooltip: 'Remove font',
                                onPressed: isDeleting
                                    ? null
                                    : () => _deleteCustomFont(entry),
                              ),

                              isSelected
                                  ? Icon(
                                      Icons.check_circle_rounded,
                                      color: colorScheme.primary,
                                    )
                                  : const Icon(Icons.circle_outlined),
                            ],
                          ),
                          onTap: isDeleting
                              ? null
                              : () => AppSettings.setFont(entry.id),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _importing ? null : _handleImport,
                icon: _importing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_rounded),
                label: const Text('Import  .ttf / .otf  file'),
              ),
            ],
          );
        },
      ),
    );
  }
}
