import 'dart:ui';
import 'package:flutter/material.dart';

import '../core/app_settings.dart';

class FloatingActionPill extends StatelessWidget {
  final VoidCallback onSettings;
  final VoidCallback onScan;
  final VoidCallback onNewTag;

  const FloatingActionPill({
    super.key,
    required this.onSettings,
    required this.onScan,
    required this.onNewTag,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(36),
                border: Border.all(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _PillActionButton(
                      icon: Icons.settings,
                      label: 'Settings',
                      color: colorScheme.onSurface,
                      onTap: onSettings,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: onScan,
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        shape: const StadiumBorder(),
                        textStyle: TextStyle(
                          fontFamily: AppSettings.fontFamily.value,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      icon: const Icon(Icons.camera_alt, size: 20),
                      label: const Text('Scan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PillActionButton(
                      icon: Icons.add,
                      label: 'New Tag',
                      color: colorScheme.onSurface,
                      onTap: onNewTag,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PillActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
