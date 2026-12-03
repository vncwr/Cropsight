import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../utils/platform_media.dart';

enum LeafRejectReason {
  decodeFailed,
  tooDarkOrOverexposed,
  skinOrBodyPart,
  insufficientFoliage,
  lowDetailBlank,
}

class LeafValidationMetrics {
  final double centerGreenRatio;
  final double fullGreenRatio;
  final double centerFoliarRatio;
  final double fullFoliarRatio;
  final double centerSkinRatio;
  final double fullSkinRatio;
  final double edgeRatio;
  final double meanBrightness;

  const LeafValidationMetrics({
    required this.centerGreenRatio,
    required this.fullGreenRatio,
    required this.centerFoliarRatio,
    required this.fullFoliarRatio,
    required this.centerSkinRatio,
    required this.fullSkinRatio,
    required this.edgeRatio,
    required this.meanBrightness,
  });

  @override
  String toString() =>
      'cGreen=${centerGreenRatio.toStringAsFixed(3)} '
      'fGreen=${fullGreenRatio.toStringAsFixed(3)} '
      'cFol=${centerFoliarRatio.toStringAsFixed(3)} '
      'cSkin=${centerSkinRatio.toStringAsFixed(3)} '
      'fSkin=${fullSkinRatio.toStringAsFixed(3)} '
      'edge=${edgeRatio.toStringAsFixed(3)} '
      'luma=${meanBrightness.toStringAsFixed(1)}';
}

class LeafValidationResult {
  final bool isValidLeaf;
  final LeafRejectReason? rejectReason;
  final LeafValidationMetrics? metrics;

  const LeafValidationResult({
    required this.isValidLeaf,
    this.rejectReason,
    this.metrics,
  });
}

/// Fast on-device pre-inference validator that blocks obvious non-leaf photos
/// (feet, hands/skin without foliage, walls, floors, shoes, dark or blank images)
/// before running disease classification or weather/LLM calls.
///
/// Thresholds are calibrated against real Rice (UCI Rice Leaf Diseases) and Corn
/// leaf field photos, including leaves held in a farmer's hand.
class LeafValidationService {
  static Future<LeafValidationResult> validateSource(
    String imagePath, [
    Uint8List? imageBytes,
  ]) async {
    try {
      final bytes = await readMediaBytes(imagePath, imageBytes);
      if (bytes == null || bytes.isEmpty) {
        return const LeafValidationResult(
          isValidLeaf: false,
          rejectReason: LeafRejectReason.decodeFailed,
        );
      }
      return await compute(validateBytes, bytes);
    } catch (_) {
      return const LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.decodeFailed,
      );
    }
  }

  /// Pure synchronous pixel validator (runs in isolate via `compute` or unit tests).
  static LeafValidationResult validateBytes(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      return const LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.decodeFailed,
      );
    }

    const size = 160;
    final resized = img.copyResize(decoded, width: size, height: size);

    int fullCount = 0;
    int centerCount = 0;
    int fullGreen = 0;
    int centerGreen = 0;
    int fullFoliar = 0;
    int centerFoliar = 0;
    int fullSkin = 0;
    int centerSkin = 0;
    int edgeCount = 0;
    double lumaSum = 0.0;

    // Center 65% x 65% ROI matches the camera viewfinder framing brackets.
    const cMin = 28;
    const cMax = 132;

    final lumaGrid = List<double>.filled(size * size, 0.0);

    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final p = resized.getPixel(x, y);
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();

        final luma = 0.299 * r + 0.587 * g + 0.114 * b;
        lumaGrid[y * size + x] = luma;
        lumaSum += luma;

        final mx = math.max(r, math.max(g, b));
        final mn = math.min(r, math.min(g, b));
        final chroma = mx - mn;

        // YCbCr + RGB human skin segmentation (blocks bare feet, hands, arms, faces)
        final cb = 128.0 - 0.168736 * r - 0.331264 * g + 0.5 * b;
        final cr = 128.0 + 0.5 * r - 0.418688 * g - 0.081312 * b;
        final isSkin = r > 95 &&
            g > 40 &&
            b > 20 &&
            chroma > 15 &&
            (r - g).abs() > 15 &&
            r > g &&
            r > b &&
            cr >= 133.0 &&
            cr <= 173.0 &&
            cb >= 77.0 &&
            cb <= 127.0;

        // Excess Green vegetation index + chlorophyll hue window
        final exg = (2 * g - r - b) / 255.0;
        final isGreen = (g > r && g > b && exg > 0.04 && chroma > 18) ||
            (g > b + 20 && exg > 0.06 && r < g + 22);

        // Chlorotic yellowing or necrotic brown lesions on leaf tissue
        final isYellow =
            !isGreen && (r > 120 && g > 105 && b < 95 && g > b + 20);
        final isBrown = !isGreen &&
            !isYellow &&
            (r > 65 && r > b + 15 && (r - g).abs() < 48 && g < 180);
        final isFoliar = isGreen || isYellow || isBrown;

        final inCenter = x >= cMin && x < cMax && y >= cMin && y < cMax;

        fullCount++;
        if (isGreen) fullGreen++;
        if (isFoliar) fullFoliar++;
        if (isSkin) fullSkin++;

        if (inCenter) {
          centerCount++;
          if (isGreen) centerGreen++;
          if (isFoliar) centerFoliar++;
          if (isSkin) centerSkin++;
        }

        if (x > 0 && y > 0) {
          final leftLuma = lumaGrid[y * size + (x - 1)];
          final upLuma = lumaGrid[(y - 1) * size + x];
          if ((luma - leftLuma).abs() + (luma - upLuma).abs() > 22.0) {
            edgeCount++;
          }
        }
      }
    }

    final metrics = LeafValidationMetrics(
      centerGreenRatio: centerGreen / math.max(1, centerCount),
      fullGreenRatio: fullGreen / math.max(1, fullCount),
      centerFoliarRatio: centerFoliar / math.max(1, centerCount),
      fullFoliarRatio: fullFoliar / math.max(1, fullCount),
      centerSkinRatio: centerSkin / math.max(1, centerCount),
      fullSkinRatio: fullSkin / math.max(1, fullCount),
      edgeRatio: edgeCount / math.max(1, fullCount),
      meanBrightness: lumaSum / math.max(1, fullCount),
    );

    return evaluateMetrics(metrics);
  }

  /// Pure threshold decision function (directly unit-testable).
  static LeafValidationResult evaluateMetrics(LeafValidationMetrics m) {
    // 1. Pitch dark (covered lens) or blown-out white screen
    if (m.meanBrightness < 20.0 || m.meanBrightness > 246.0) {
      return LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.tooDarkOrOverexposed,
        metrics: m,
      );
    }

    // 2. Flat, solid-color surface (wall, screen, solid shirt) or severe blur
    if (m.edgeRatio < 0.018) {
      return LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.lowDetailBlank,
        metrics: m,
      );
    }

    // 3. Human skin dominance (foot, hand, face, arm) without substantial green foliage.
    // Note: farmers holding a leaf in hand have cGreen >= 0.35, so they pass cleanly.
    final skinDominant = (m.centerSkinRatio > 0.20 || m.fullSkinRatio > 0.24) &&
        m.centerGreenRatio < 0.16 &&
        m.centerSkinRatio > m.centerGreenRatio * 1.2;
    if (skinDominant) {
      return LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.skinOrBodyPart,
        metrics: m,
      );
    }

    // 4. Require genuine plant chlorophyll presence (blocks non-plant objects, shoes, floors, tables)
    if (m.centerGreenRatio < 0.09 && m.fullGreenRatio < 0.09) {
      return LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.insufficientFoliage,
        metrics: m,
      );
    }

    // 5. Require sufficient overall foliar area (green + chlorotic + necrotic tissue)
    if (m.centerFoliarRatio < 0.16 && m.fullFoliarRatio < 0.16) {
      return LeafValidationResult(
        isValidLeaf: false,
        rejectReason: LeafRejectReason.insufficientFoliage,
        metrics: m,
      );
    }

    return LeafValidationResult(isValidLeaf: true, metrics: m);
  }
}
