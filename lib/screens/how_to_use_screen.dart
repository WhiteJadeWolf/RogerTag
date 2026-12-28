import 'package:flutter/material.dart';

class HowToUseScreen extends StatelessWidget {
  const HowToUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('How to use RogerTag')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SectionCard(
            colorScheme: colorScheme,
            children: const [
              _StepRow(number: '1', title: 'Create a Tag', body: ''),
              ScreenshotCard(
                assetPath: 'assets/guide/new_tag.jpeg',
                caption: 'Tap "[+] New Tag" on the bottom bar',
              ),
              SizedBox(height: 20),
              ScreenshotCard(
                assetPath: 'assets/guide/tag_creation.jpeg',
                caption:
                    'Enter a title of your choice, and add attachments (images / videos / documents / link / just a simple text note) and optionally a media label.\nThen click on "Generate Code"',
              ),
              SizedBox(height: 40),
              _StepRow(number: '2', title: 'Note the Code', body: ''),
              ScreenshotCard(
                assetPath: 'assets/guide/created_tag.jpeg',
                caption:
                    'RogerTag generates a unique 4-char code followed by #',
              ),
              SizedBox(height: 20),
              ScreenshotCard(
                assetPath: 'assets/guide/handwritten_code.jpeg',
                caption:
                    'Write it neatly on your notebook, folder, or physical item.',
              ),
              SizedBox(height: 40),
              _StepRow(number: '3', title: 'Scan or Search', body: ''),
              ScreenshotCard(
                assetPath: 'assets/guide/scan.jpeg',
                caption: 'Tap "Scan"',
              ),
              SizedBox(height: 20),
              ScreenshotCard(
                assetPath: 'assets/guide/scanner_screen.jpeg',
                caption: 'Center the code inside the box',
              ),
              SizedBox(height: 20),
              ScreenshotCard(
                assetPath: 'assets/guide/larry.jpeg',
                caption:
                    "Tag associated with the code opens\n('Open Tag Automatically' optioned switched on)",
              ),
              SizedBox(height: 20),
              ScreenshotCard(
                assetPath: 'assets/guide/type_code.jpeg',
                caption:
                    'You can always type the code manually if scanning does not work',
              ),
              SizedBox(height: 40),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.draw_rounded,
            title: 'How to Write a Tag Properly',
            colorScheme: colorScheme,
            children: [
              Text(
                'Follow these rules so the scanner picks up your code quickly and accurately',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              ScreenshotCard(
                assetPath: 'assets/guide/valid_tags.jpeg',
                caption: null,
              ),
              const SizedBox(height: 20),
              const _GuardrailRow(
                icon: Icons.tag_rounded,
                isGood: true,
                text:
                    'Always start with # (or @) followed by 4 characters, e.g. #JPTA',
              ),
              const SizedBox(height: 8),
              const _GuardrailRow(
                icon: Icons.format_size_rounded,
                isGood: true,
                text:
                    'Write in clear, spaced UPPERCASE block letters with a dark pen (preferably on plain paper)',
              ),
              const SizedBox(height: 8),
              const _GuardrailRow(
                icon: Icons.crop_free_rounded,
                isGood: true,
                text:
                    'Keep the code horizontal and centered inside the scanner reticle box',
              ),
              const SizedBox(height: 20),
              ScreenshotCard(
                assetPath: 'assets/guide/invalid_tags.jpeg',
                caption: null,
              ),
              const SizedBox(height: 20),
              const _GuardrailRow(
                icon: Icons.space_bar_rounded,
                isGood: false,
                text:
                    'Avoid cursive, overlapping letters, or underlining directly through the characters',
              ),
              const SizedBox(height: 8),
              const _GuardrailRow(
                icon: Icons.block_rounded,
                isGood: false,
                text:
                    'Generated codes skip ambiguous characters (I, L, O, S, U, V, Z, 0, 1, 5). Double-check your handwriting if scanning fails',
              ),
              const SizedBox(height: 12),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.tips_and_updates_rounded,
            title: 'Tips',
            colorScheme: colorScheme,
            children: const [
              SizedBox(height: 12),
              _BulletRow(
                text:
                    'If lighting is poor or handwriting is unreadable, tap "Type code" inside the scanner',
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    'Use the swap button in the search bar to search by tag title instead of code.',
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    'Turn on "Open Tag automatically" (and optionally "Open attachment") in Settings for one-step scanning',
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    "Press on the ⭐ icon to add tags to favorites. You can toggle the 'Favorites' filter on Saved Tags as well",
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    "Add extra attachments in a tag by tapping on\n'[+] Add Item' button inside a tag",
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    "Sort attachments in a tag by dragging and moving individual items",
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    "You can edit individual attachments as well as the tag title",
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    'Check out the Themes & Fonts. You can import custom fonts too!',
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    'Backup saves all tags with attached items (preserved media), binned items & custom fonts. So, you can easily migrate everything you had on this app, no headaches!',
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    'Deleted tags and attachments stay in the Bin for 30 days before permanent removal. You can restore tags / individual items from the bin within that period',
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    "Restoring a Binned Tag restores all items inside it as well. Restoring a binned attachment whose parent tag has been permanently deleted, restores the original tag with the restored attachment inside it.",
              ),
              SizedBox(height: 12),
              _BulletRow(
                text:
                    "Switch on 'Reduce Animations' if you have an older device",
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData? icon;
  final String? title;
  final ColorScheme colorScheme;
  final List<Widget> children;

  const _SectionCard({
    this.icon,
    this.title,
    required this.colorScheme,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: colorScheme.primary),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    title!,
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String number;
  final String title;
  final String body;

  const _StepRow({
    required this.number,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: colorScheme.primaryContainer,
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuardrailRow extends StatelessWidget {
  final IconData icon;
  final bool isGood;
  final String text;

  const _GuardrailRow({
    required this.icon,
    required this.isGood,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isGood ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
          size: 18,
          color: isGood ? Colors.green.shade400 : colorScheme.error,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _BulletRow extends StatelessWidget {
  final String text;

  const _BulletRow({required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: CircleAvatar(radius: 3, backgroundColor: colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Optional reusable widget for when you attach screenshots.
/// Just register the folder under `flutter: -> assets:` in pubspec.yaml.
class ScreenshotCard extends StatelessWidget {
  final String assetPath;
  final String? caption;

  const ScreenshotCard({super.key, required this.assetPath, this.caption});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(assetPath, fit: BoxFit.contain),
          ),
          if (caption != null) ...[
            const SizedBox(height: 6),
            Text(
              caption!,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
