import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

Future<Uint8List?> readMediaBytes(String imagePath, [Uint8List? imageBytes]) async {
  if (imageBytes != null && imageBytes.isNotEmpty) return imageBytes;
  if (imagePath.startsWith('asset:')) {
    final data = await rootBundle.load(imagePath.substring(6));
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
  return null;
}

bool mediaExists(String imagePath, [Uint8List? imageBytes]) {
  if (imageBytes != null && imageBytes.isNotEmpty) return true;
  if (imagePath.startsWith('asset:')) return true;
  return false;
}

Widget buildMediaImage({
  required String imagePath,
  Uint8List? imageBytes,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget? fallback,
}) {
  final empty = fallback ??
      Container(
        width: width,
        height: height,
        color: const Color(0xFF2B3A2C),
        child: const Center(
          child: Icon(Icons.image_not_supported, color: Colors.white54, size: 48),
        ),
      );

  if (imageBytes != null && imageBytes.isNotEmpty) {
    return Image.memory(
      imageBytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => empty,
    );
  }
  if (imagePath.startsWith('asset:')) {
    return Image.asset(
      imagePath.substring(6),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => empty,
    );
  }
  return empty;
}

Future<String> savePdfReport({
  required Uint8List bytes,
  required String filename,
}) async {
  await Printing.sharePdf(bytes: bytes, filename: filename);
  return 'Downloads/$filename';
}
