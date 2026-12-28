import 'package:flutter/material.dart';
import '../core/app_settings.dart';

class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Themes')),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AppSettings.theme,
          AppSettings.extendedUiMode,
        ]),
        builder: (context, _) {
          final currentPalette = AppSettings.theme.value;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ...AppThemes.available.map((palette) {
                final isSelected = currentPalette.id == palette.id;
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outline,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    onTap: () => AppSettings.setTheme(palette),
                    title: Text(
                      palette.name,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          _SwatchDot(color: palette.background),
                          _SwatchDot(color: palette.surface),
                          _SwatchDot(color: palette.secondary),
                          _SwatchDot(color: palette.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              palette.subtitle,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  final Color color;
  const _SwatchDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 1),
      ),
    );
  }
}
