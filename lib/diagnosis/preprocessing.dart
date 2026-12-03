import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../utils/platform_media.dart';

class Preprocessing {
  static Future<Float32List> preprocessSource(
    String imagePath, {
    Uint8List? imageBytes,
    int width = 224,
    int height = 224,
    bool cropToCenterViewfinder = false,
  }) async {
    final resolved = await readMediaBytes(imagePath, imageBytes);
    if (resolved == null || resolved.isEmpty) {
      throw Exception('Failed to read image source');
    }
    return preprocessBytes(
      resolved,
      width: width,
      height: height,
      cropToCenterViewfinder: cropToCenterViewfinder,
    );
  }

  /// Decodes raw image bytes, applies EXIF orientation, optionally crops to the
  /// central leaf viewfinder region (for live phone camera captures), resizes
  /// with anti-aliased area averaging when downscaling (matching TensorFlow's
  /// training pipeline rather than nearest-neighbor), and scales RGB to [-1, 1].
  static Float32List preprocessBytes(
    Uint8List imageBytes, {
    int width = 224,
    int height = 224,
    bool cropToCenterViewfinder = false,
  }) {
    final img.Image? decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw Exception('Failed to decode image');
    }

    img.Image working = img.bakeOrientation(decoded);

    if (cropToCenterViewfinder) {
      // Live phone photos are 4:3 or 16:9 with background outside the center
      // viewfinder brackets; crop the central 72% square leaf ROI first.
      final shortSide = math.min(working.width, working.height);
      final cropSide = math.max(16, (shortSide * 0.72).round());
      final x0 = (working.width - cropSide) ~/ 2;
      final y0 = (working.height - cropSide) ~/ 2;
      working = img.copyCrop(
        working,
        x: x0,
        y: y0,
        width: cropSide,
        height: cropSide,
      );
    }

    final interpolation = (working.width > width || working.height > height)
        ? img.Interpolation.average
        : img.Interpolation.linear;

    final img.Image resizedImage = img.copyResize(
      working,
      width: width,
      height: height,
      interpolation: interpolation,
    );

    final input = Float32List(1 * height * width * 3);
    int pixelIndex = 0;

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = resizedImage.getPixel(x, y);
        input[pixelIndex++] = (pixel.rNormalized * 2.0) - 1.0;
        input[pixelIndex++] = (pixel.gNormalized * 2.0) - 1.0;
        input[pixelIndex++] = (pixel.bNormalized * 2.0) - 1.0;
      }
    }

    return input;
  }
}
