import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class Preprocessing {
  static Float32List preprocessImage(
    File imageFile, {
    int width = 224,
    int height = 224,
  }) {
    final imageBytes = imageFile.readAsBytesSync();
    final img.Image? originalImage = img.decodeImage(imageBytes);

    if (originalImage == null) {
      throw Exception('Failed to decode image');
    }

    final img.Image resizedImage = img.copyResize(
      originalImage,
      width: width,
      height: height,
    );

    final input = Float32List(1 * height * width * 3);
    final buffer = Float32List.view(input.buffer);
    int pixelIndex = 0;

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = resizedImage.getPixel(x, y);
        buffer[pixelIndex++] = (pixel.r / 127.5) - 1.0;
        buffer[pixelIndex++] = (pixel.g / 127.5) - 1.0;
        buffer[pixelIndex++] = (pixel.b / 127.5) - 1.0;
      }
    }

    return input;
  }
}
