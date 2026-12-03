import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

Future<Uint8List?> readMediaBytes(String imagePath, [Uint8List? imageBytes]) async {
  if (imageBytes != null && imageBytes.isNotEmpty) return imageBytes;
  if (imagePath.startsWith('asset:')) {
    final data = await rootBundle.load(imagePath.substring(6));
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
  if (imagePath.isEmpty) return null;
  final file = File(imagePath);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}

bool mediaExists(String imagePath, [Uint8List? imageBytes]) {
  if (imageBytes != null && imageBytes.isNotEmpty) return true;
  if (imagePath.startsWith('asset:')) return true;
  if (imagePath.isEmpty) return false;
  return File(imagePath).existsSync();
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
  if (imagePath.isNotEmpty && File(imagePath).existsSync()) {
    return Image.file(
      File(imagePath),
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
  final dir = await getApplicationDocumentsDirectory();
  final reportsDir = Directory('${dir.path}/CropSight_Reports');
  if (!reportsDir.existsSync()) {
    await reportsDir.create(recursive: true);
  }
  final file = File('${reportsDir.path}/$filename');
  await file.writeAsBytes(bytes, flush: true);
  return 'CropSight_Reports/$filename';
}
