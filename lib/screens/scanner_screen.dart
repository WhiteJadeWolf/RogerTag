import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'dart:async';
import 'package:flutter/services.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  CameraController? _controller;
  Timer? _autoScanTimer;
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  // Your exact spec: # or @ followed by 4 unambiguous chars
  static final RegExp _tagRegex = RegExp(r'[#@][A-HJ-NP-RT-WXY2-46-9]{4}');

  bool _isInitializing = true;
  bool _isScanning = false;
  bool _hasMatched = false;
  String _status = 'Hold steady over your code...';

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _isInitializing = false;
          _status = 'No camera found on this device.';
        });
        return;
      }

      final controller = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });

      _startAutoScan();
    } catch (e) {
      setState(() {
        _isInitializing = false;
        _status = 'Camera error: $e';
      });
    }
  }

  void _startAutoScan() {
    _autoScanTimer?.cancel();
    _autoScanTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _scanFrame(),
    );
  }

  Future<void> _scanFrame() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isScanning ||
        _hasMatched) {
      return;
    }

    _isScanning = true;

    try {
      final photo = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(photo.path);
      final recognized = await _textRecognizer.processImage(inputImage);

      // Decode photo dimensions so we know where the center of the image is
      final bytes = await photo.readAsBytes();
      final decoded = await decodeImageFromList(bytes);
      final imgW = decoded.width.toDouble();
      final imgH = decoded.height.toDouble();

      // Define a centered crop zone matching the reticle area
      // (adjust width/height ratios if needed)
      final scanZone = Rect.fromCenter(
        center: Offset(imgW / 2, imgH / 2),
        width: imgW * 0.65,
        height: imgH * 0.22,
      );

      // Keep only text lines whose center falls inside scanZone
      final insideText = StringBuffer();
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          if (scanZone.contains(line.boundingBox.center)) {
            insideText.writeln(line.text);
          }
        }
      }

      final rawText = insideText.toString();

      // Strip whitespace/newlines so "# A4 K9" still becomes "#A4K9"
      final cleaned = rawText
          .toUpperCase()
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll('§', '#');
      final match = _tagRegex.firstMatch(cleaned);

      if (!mounted || _hasMatched) return;

      if (match != null) {
        _hasMatched = true;
        _autoScanTimer?.cancel();
        await HapticFeedback.mediumImpact();
        if (!mounted) return;
        Navigator.pop(context, match.group(0));
      } else {
        final preview = rawText.trim().isEmpty
            ? '(no text detected)'
            : rawText.trim().replaceAll('\n', ' ');
        setState(() {
          _status =
              'Saw Invalid Code : "$preview" — try again or tap "Type code"';
        });
      }
    } catch (_) {
      // silently skip transient frame errors while auto-scanning
    } finally {
      if (mounted) {
        _isScanning = false;
      }
    }
  }

  void _openManualFallback() {
    _autoScanTimer?.cancel();
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Type RogerTag Code'),
        content: TextField(
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          maxLength: 4,
          decoration: const InputDecoration(
            prefixText: '# ',
            prefixStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            hintText: 'A4K9',
            counterText: '',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final raw = textController.text
                  .toUpperCase()
                  .replaceAll(RegExp(r'\s+'), '')
                  .replaceFirst(RegExp(r'^#+'), '');
              Navigator.pop(ctx);
              if (raw.isNotEmpty) {
                _hasMatched = true;
                Navigator.pop(context, '#$raw');
              }
            },
            child: const Text('Use Code'),
          ),
        ],
      ),
    ).then((_) {
      // Resume auto-scan if user cancelled the dialog
      if (mounted && !_hasMatched) {
        _startAutoScan();
      }
    });
  }

  @override
  void dispose() {
    _autoScanTimer?.cancel();
    _controller?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Scan Tag')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isInitializing)
            const Center(child: CircularProgressIndicator())
          else if (_controller != null && _controller!.value.isInitialized)
            CameraPreview(_controller!)
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_status, textAlign: TextAlign.center),
              ),
            ),

          // Target Box (Reticle)
          Center(
            child: Container(
              width: 240,
              height: 90,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _hasMatched ? Colors.greenAccent : colorScheme.primary,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          // Bottom Controls: Status + Scan + Manual Fallback
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _status,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _openManualFallback,
                    icon: const Icon(Icons.keyboard),
                    label: const Text('Type code'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
