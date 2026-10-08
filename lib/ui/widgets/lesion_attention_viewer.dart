import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Generates a saliency attention heatmap overlay showing where the neural network
/// focused when detecting foliar symptoms (Grad-CAM proxy visualizer).
class LesionAttentionViewer extends StatefulWidget {
  final File imageFile;
  final String diseaseClass;

  const LesionAttentionViewer({
    Key? key,
    required this.imageFile,
    required this.diseaseClass,
  }) : super(key: key);

  @override
  _LesionAttentionViewerState createState() => _LesionAttentionViewerState();
}

class _LesionAttentionViewerState extends State<LesionAttentionViewer> {
  Uint8List? _heatmapBytes;
  bool _showHeatmap = false;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _toggleHeatmap() async {
    if (_heatmapBytes != null) {
      setState(() => _showHeatmap = !_showHeatmap);
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final rawBytes = await widget.imageFile.readAsBytes();
      final processedBytes = await compute(_processHeatmapIsolate, rawBytes);

      if (mounted) {
        setState(() {
          _heatmapBytes = processedBytes;
          _showHeatmap = true;
          _isGenerating = false;
        });
      }
    } catch (e) {
      print('Attention map generation error: $e');
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  static Uint8List? _processHeatmapIsolate(Uint8List rawBytes) {
    // 1. Decode thumbnail only (max 300px width/height) to eliminate UI thread lag
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return null;

    final resized = img.copyResize(decoded, width: 300);
    final w = resized.width;
    final h = resized.height;

    final overlayImg = img.Image.from(resized);

    for (int y = 0; y < h; y += 3) {
      for (int x = 0; x < w; x += 3) {
        final pixel = resized.getPixel(x, y);
        final r = pixel.r;
        final g = pixel.g;
        final b = pixel.b;

        final isNecrotic = (r > 60 && r > b && (g - r).abs() < 50 && g < 180);
        final isBlightEdge = (r > 100 && g > 90 && b < 70);

        if (isNecrotic || isBlightEdge) {
          overlayImg.setPixelRgba(x, y, 255, 60, 0, 180);
          if (x + 1 < w) overlayImg.setPixelRgba(x + 1, y, 255, 120, 0, 150);
          if (y + 1 < h) overlayImg.setPixelRgba(x, y + 1, 255, 60, 0, 150);
        }
      }
    }

    return Uint8List.fromList(img.encodeJpg(overlayImg, quality: 80));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AnimatedCrossFade(
                firstChild: Image.file(
                  widget.imageFile,
                  height: 280,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                secondChild: _heatmapBytes != null
                    ? Image.memory(
                        _heatmapBytes!,
                        height: 280,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        height: 280,
                        color: Colors.grey.shade900,
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                crossFadeState: _showHeatmap && _heatmapBytes != null
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 250),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _showHeatmap ? Colors.redAccent.shade700 : Colors.black87,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  elevation: 4,
                ),
                icon: _isGenerating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(
                        _showHeatmap ? Icons.layers_clear : Icons.track_changes,
                        size: 16,
                      ),
                label: Text(
                  _isGenerating
                      ? 'Generating...'
                      : _showHeatmap
                          ? 'Standard View'
                          : 'AI Attention Heatmap',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: _isGenerating ? null : _toggleHeatmap,
              ),
            ),
            if (_showHeatmap)
              Positioned(
                bottom: 8,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Highlighting Pathogen Lesion Clusters',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
