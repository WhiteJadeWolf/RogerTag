import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

Future<String?> preprocessForOcr(
  String sourcePath, {
  double cropWidthRatio = 0.75,
  double cropHeightRatio = 0.25,
}) async {
  final bytes = await File(sourcePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  final oriented = img.bakeOrientation(decoded);

  final cropW = (oriented.width * cropWidthRatio).round();
  final cropH = (oriented.height * cropHeightRatio).round();
  final cropX = ((oriented.width - cropW) / 2).round();
  final cropY = ((oriented.height - cropH) / 2).round();

  var processed = img.copyCrop(
    oriented,
    x: cropX,
    y: cropY,
    width: cropW,
    height: cropH,
  );

  processed = img.grayscale(processed);

  // 1. Find the actual min and max brightness in this crop
  num minLum = 255;
  num maxLum = 0;
  for (final pixel in processed) {
    final lum = pixel.r; // already grayscale, so r == g == b
    if (lum < minLum) minLum = lum;
    if (lum > maxLum) maxLum = lum;
  }

  // 2. Stretch [minLum, maxLum] -> [0, 255] for crisp ink vs. paper separation
  final range = maxLum - minLum;
  if (range > 10) {
    for (final pixel in processed) {
      final stretched = (((pixel.r - minLum) / range) * 255)
          .clamp(0, 255)
          .round();
      pixel.setRgb(stretched, stretched, stretched);
    }
  }

  final tempDir = await getTemporaryDirectory();
  final outPath =
      '${tempDir.path}${Platform.pathSeparator}ocr_pre_${DateTime.now().microsecondsSinceEpoch}.png';
  await File(outPath).writeAsBytes(img.encodePng(processed));
  return outPath;
}

/// Segments a preprocessed grayscale crop into individual character crops
/// (left-to-right) after suppressing horizontal ruled lines.
List<img.Image> segmentCharacters(img.Image grayCrop, {int expectedMax = 5}) {
  final w = grayCrop.width;
  final h = grayCrop.height;

  // Compute average luminance for simple adaptive threshold
  int sum = 0;
  for (final p in grayCrop) {
    sum += p.r.round();
  }
  final mean = sum / (w * h);
  final threshold = (mean * 0.72).clamp(40, 200);

  // Build binary mask: true = ink
  final ink = List.generate(
    h,
    (y) => List<bool>.generate(w, (x) => grayCrop.getPixel(x, y).r < threshold),
  );

  // Suppress horizontal ruled lines (rows with >55% ink pixels)
  for (int y = 0; y < h; y++) {
    int rowInk = 0;
    for (int x = 0; x < w; x++) {
      if (ink[y][x]) rowInk++;
    }
    if (rowInk > w * 0.55) {
      for (int x = 0; x < w; x++) {
        ink[y][x] = false;
      }
    }
  }

  // Vertical projection to find character columns
  final colCounts = List<int>.filled(w, 0);
  for (int x = 0; x < w; x++) {
    for (int y = 0; y < h; y++) {
      if (ink[y][x]) colCounts[x]++;
    }
  }

  final spans = <(int, int)>[];
  int? start;
  for (int x = 0; x < w; x++) {
    final hasInk = colCounts[x] > 2;
    if (hasInk && start == null) {
      start = x;
    } else if (!hasInk && start != null) {
      if (x - start > 6) {
        spans.add((start, x));
      }
      start = null;
    }
  }
  if (start != null && w - start > 6) {
    spans.add((start, w));
  }

  // Crop each span tightly vertically
  final crops = <img.Image>[];
  for (final (sx, ex) in spans.take(expectedMax)) {
    int minY = h;
    int maxY = 0;
    for (int y = 0; y < h; y++) {
      for (int x = sx; x < ex; x++) {
        if (ink[y][x]) {
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxY > minY + 6) {
      crops.add(
        img.copyCrop(
          grayCrop,
          x: sx,
          y: minY,
          width: ex - sx,
          height: maxY - minY,
        ),
      );
    }
  }

  return crops;
}
