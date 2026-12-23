import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'dart:async';
import 'dart:io';

import '../services/ocr_preprocessor.dart';
import '../services/char_classifier.dart';

enum OcrEngine { mlKit, liteRt }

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
  OcrEngine _engine = OcrEngine.mlKit;
  final CharClassifier _charClassifier = CharClassifier();

  Uint8List? _debugCropBytes;

  // Your exact spec: # or @ followed by 4 unambiguous chars
  static final RegExp _tagRegex = RegExp(r'[#@+*§][A-Z0-9]{4}');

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
    String? rawPhotoPath;
    String? processedPath;

    try {
      final photo = await _controller!.takePicture();
      rawPhotoPath = photo.path;

      // Crop to the reticle + grayscale + contrast boost
      processedPath = await preprocessForOcr(
        rawPhotoPath,
        cropWidthRatio: 0.75,
        cropHeightRatio: 0.25,
      );

      if (processedPath != null) {
        final cropBytes = await File(processedPath).readAsBytes();
        if (mounted) {
          setState(() => _debugCropBytes = cropBytes);
        }
      }

      String? detectedCode;
      String rawPreview = '';

      if (_engine == OcrEngine.mlKit) {
        final inputImage = InputImage.fromFilePath(
          processedPath ?? rawPhotoPath,
        );
        final recognized = await _textRecognizer.processImage(inputImage);

        rawPreview = recognized.text;
        final cleaned = rawPreview
            .toUpperCase()
            .replaceAll(RegExp(r'\s+'), '')
            .replaceAll('§', '#')
            .replaceAll('@', '#')
            .replaceAll('+', '#')
            .replaceAll('*', '#');
        detectedCode = _tagRegex.firstMatch(cleaned)?.group(0);
      } else {
        if (!_charClassifier.isReady) {
          await _charClassifier.load();
        }
        final targetPath = processedPath ?? rawPhotoPath;
        final bytes = await File(targetPath).readAsBytes();
        final decoded = img.decodeImage(bytes);
        if (decoded != null) {
          final boxes = segmentCharacters(decoded, expectedMax: 5);
          // If 5 boxes are found, assume the first is '#' and classify the last 4
          final charBoxes = boxes.length >= 5 ? boxes.sublist(1, 5) : boxes;
          if (charBoxes.length == 4) {
            final chars = charBoxes
                .map((b) => _charClassifier.predict(b).char)
                .join();
            detectedCode = '#$chars';
          } else {
            rawPreview = 'Found ${boxes.length} boxes (need 4 or 5)';
          }
        }
      }

      if (!mounted || _hasMatched) return;

      if (detectedCode != null) {
        _hasMatched = true;
        _autoScanTimer?.cancel();
        await HapticFeedback.mediumImpact();
        if (!mounted) return;
        Navigator.pop(context, detectedCode);
      } else {
        final preview = rawPreview.trim().isEmpty
            ? '(no text detected)'
            : rawPreview.trim().replaceAll('\n', ' ');
        setState(() {
          _status =
              'Saw Invalid Code : "$preview" — try again or tap "Type code"';
        });
      }
    } catch (_) {
      // silently skip transient frame errors while auto-scanning
    } finally {
      if (processedPath != null) {
        try {
          await File(processedPath).delete();
        } catch (_) {}
      }
      if (rawPhotoPath != null) {
        try {
          await File(rawPhotoPath).delete();
        } catch (_) {}
      }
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
    _charClassifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Tag'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<OcrEngine>(
              segments: const [
                ButtonSegment(value: OcrEngine.mlKit, label: Text('ML Kit')),
                ButtonSegment(value: OcrEngine.liteRt, label: Text('LiteRT')),
              ],
              selected: {_engine},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                setState(() {
                  _engine = s.first;
                  _status =
                      'Engine: ${_engine == OcrEngine.mlKit ? "ML Kit" : "LiteRT"}';
                });
              },
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
            ),
          ),
        ],
      ),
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
                  color: _hasMatched ? Colors.greenAccent : Colors.amberAccent,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          if (_debugCropBytes != null)
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.redAccent, width: 2),
                ),
                child: Image.memory(_debugCropBytes!, fit: BoxFit.contain),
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
