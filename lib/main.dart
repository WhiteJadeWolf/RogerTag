import 'dart:math';
import 'package:flutter/material.dart';
import 'scanner_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const RogerTagApp());
}

class RogerTagApp extends StatelessWidget {
  const RogerTagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RogerTag',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const LookupScreen(),
    );
  }
}

class LookupScreen extends StatefulWidget {
  const LookupScreen({super.key});

  @override
  State<LookupScreen> createState() => _LookupScreenState();
}

class _LookupScreenState extends State<LookupScreen> {
  final TextEditingController _controller = TextEditingController();
  final Random _random = Random();

  // Your exact spec: 19 letters + 7 digits = 26 chars (26^4 = 456,976 combinations)
  static const String _safeChars = 'ABCDEFGHJKMNPQRTWXY2346789';

  // Temporary in-memory "database" updated to 4-char codes
  final Map<String, Map<String, String>> _tags = {
    '#A4K9': {
      'title': 'Lecture Video: Backpropagation',
      'url': 'https://www.youtube.com/watch?v=Ilg3gGewQ5U',
    },
    '#72PW': {
      'title': 'Markdown Cheat Sheet',
      'url': 'https://www.markdownguide.org/cheat-sheet/',
    },
  };

  Map<String, String>? _result;
  String _statusMessage = 'Scan a code or try typing #A4K9 or #72PW';

  static const String _storageKey = 'rogertag_saved_tags';

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  String _generateCode() {
    String code;
    do {
      final body = List.generate(
        4,
        (_) => _safeChars[_random.nextInt(_safeChars.length)],
      ).join();
      code = '#$body';
    } while (_tags.containsKey(code));
    return code;
  }

  /// finds an exact match, or a single-character-off match (distance == 1)
  String? _findBestTagMatch(String scanned) {
    final upper = scanned.trim().toUpperCase();
    if (_tags.containsKey(upper)) return upper;
    String? bestMatch;
    int matches = 0;
    for (final key in _tags.keys) {
      if (key.length != upper.length) continue;
      int diffs = 0;
      for (int i = 0; i < key.length; i++) {
        if (key[i] != upper[i]) diffs++;
        if (diffs > 1) break;
      }
      if (diffs == 1) {
        bestMatch = key;
        matches++;
      }
    }
    // Only auto-correct if there is ONE unambiguous close match
    return matches == 1 ? bestMatch : null;
  }

  void _lookupCode(String input) {
    final code = input.trim().toUpperCase();
    setState(() {
      if (code.isEmpty) {
        _result = null;
        _statusMessage = 'Scan a code or try typing #A4K9 or #72PW';
        return;
      }
      final matchedKey = _findBestTagMatch(code);
      if (matchedKey != null) {
        _result = _tags[matchedKey];
        _statusMessage = matchedKey == code
            ? 'Tag Found!'
            : 'Auto-corrected "$code" → $matchedKey';
      } else {
        _result = null;
        _statusMessage = 'No tag found for "$code"';
      }
    });
  }

  Future<void> _loadTags() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    setState(() {
      _tags.clear();
      decoded.forEach((key, value) {
        _tags[key] = Map<String, String>.from(value as Map);
      });
    });
  }

  Future<void> _saveTags() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_tags));
  }

  Future<void> _openUrl(String rawUrl) async {
    final formatted =
        rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl
        : 'https://$rawUrl';
    final uri = Uri.tryParse(formatted);
    if (uri == null) return;

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open $formatted')));
    }
  }

  Future<void> _openScanner() async {
    final scannedCode = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );

    if (scannedCode != null && scannedCode.isNotEmpty) {
      _controller.text = scannedCode;
      _lookupCode(scannedCode);
    }
  }

  void _showAddTagDialog() {
    final titleController = TextEditingController();
    final urlController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New RogerTag'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. DSA Notes Video',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: 'URL / Link',
                hintText: 'https://...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              final url = urlController.text.trim();
              if (title.isEmpty || url.isEmpty) return;

              final newCode = _generateCode();
              setState(() {
                _tags[newCode] = {'title': title, 'url': url};
                _controller.text = newCode;
                _lookupCode(newCode);
              });
              _saveTags();
              Navigator.pop(context);

              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text('Saved! Write $newCode on your paper.')),
              );
            },
            child: const Text('Generate Code'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RogerTag')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTagDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Tag'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onChanged: _lookupCode,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Enter Tag Code',
                      hintText: '#A4K9',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _openScanner,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Scan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              _statusMessage,
              style: TextStyle(color: Colors.grey[400], fontSize: 16),
            ),
            const SizedBox(height: 16),
            if (_result != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.link),
                  trailing: const Icon(Icons.open_in_new),
                  title: Text(_result!['title']!),
                  subtitle: Text(_result!['url']!),
                  onTap: () => _openUrl(_result!['url']!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
