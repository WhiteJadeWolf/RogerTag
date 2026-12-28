import 'dart:ui';
import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../widgets/animations.dart';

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
    final noAnim = MediaQuery.disableAnimationsOf(context);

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
                    child: PillActionButton(
                      icon: Icons.settings,
                      label: 'Settings',
                      color: colorScheme.onSurface,
                      animType: PillIconAnim.spin,
                      noAnim: noAnim,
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
                    child: PillActionButton(
                      icon: Icons.add,
                      label: 'New Tag',
                      color: colorScheme.onSurface,
                      animType: PillIconAnim.nudge,
                      noAnim: noAnim,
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
