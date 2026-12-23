import 'package:flutter_litert/flutter_litert.dart';
import 'package:image/image.dart' as img;

class CharClassifier {
  static const String alphabet = 'ABCDEFGHJKMNPQRTWXY2346789';
  static const int inputSize = 28;

  Interpreter? _interpreter;

  bool get isReady => _interpreter != null;

  Future<void> load({
    String assetPath = 'assets/models/rogertag_cnn.tflite',
  }) async {
    _interpreter ??= await Interpreter.fromAsset(assetPath);
  }

  /// Expects a cropped single-character image (dark ink on light paper).
  ({String char, double confidence}) predict(img.Image charCrop) {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('CharClassifier.load() must be called first.');
    }

    final resized = _prepareForEmnist(charCrop);

    // Input shape: [1, 28, 28, 1] (white ink = 1.0, black bg = 0.0)
    final input = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final lum = resized.getPixel(x, y).r / 255.0;
          return [1.0 - lum];
        }),
      ),
    );

    // Output shape: [1, 26]
    final output = List.generate(
      1,
      (_) => List<double>.filled(alphabet.length, 0.0),
    );

    interpreter.run(input, output);

    final probs = output[0];
    int bestIdx = 0;
    double bestProb = probs[0];
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > bestProb) {
        bestProb = probs[i];
        bestIdx = i;
      }
    }

    return (char: alphabet[bestIdx], confidence: bestProb);
  }

  img.Image _prepareForEmnist(img.Image src) {
    final gray = img.grayscale(src);
    final side = (gray.width > gray.height ? gray.width : gray.height) + 8;
    final canvas = img.Image(width: side, height: side);
    img.fill(canvas, color: img.ColorRgb8(255, 255, 255));

    final offsetX = ((side - gray.width) / 2).round();
    final offsetY = ((side - gray.height) / 2).round();
    img.compositeImage(canvas, gray, dstX: offsetX, dstY: offsetY);

    return img.copyResize(canvas, width: inputSize, height: inputSize);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
