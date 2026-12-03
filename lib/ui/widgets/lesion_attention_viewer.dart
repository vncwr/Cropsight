import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import '../../localization/language_provider.dart';
import '../../utils/platform_media.dart';

/// Generates an on-device saliency attention heatmap overlay showing where foliar
/// pathogen lesions are clustered (Grad-CAM proxy visualizer).
class LesionAttentionViewer extends StatefulWidget {
  final String imagePath;
  final Uint8List? imageBytes;
  final String diseaseClass;
  final Key? toggleButtonKey;

  const LesionAttentionViewer({
    super.key,
    required this.imagePath,
    this.imageBytes,
    required this.diseaseClass,
    this.toggleButtonKey,
  });

  @override
  State<LesionAttentionViewer> createState() => _LesionAttentionViewerState();
}

class _LesionAttentionViewerState extends State<LesionAttentionViewer> {
  Uint8List? _heatmapBytes;
  bool _showHeatmap = false;
  bool _isGenerating = false;

  Future<void> _toggleHeatmap() async {
    if (_heatmapBytes != null) {
      setState(() => _showHeatmap = !_showHeatmap);
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final rawBytes =
          await readMediaBytes(widget.imagePath, widget.imageBytes);
      if (rawBytes == null || rawBytes.isEmpty) {
        if (mounted) setState(() => _isGenerating = false);
        return;
      }
      final processedBytes = await compute(_processHeatmapIsolate, rawBytes);

      if (mounted) {
        setState(() {
          _heatmapBytes = processedBytes;
          _showHeatmap = processedBytes != null;
          _isGenerating = false;
        });
      }
    } catch (e) {
      debugPrint('Attention map generation error: $e');
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  static Uint8List? _processHeatmapIsolate(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return null;

    final resized = img.copyResize(decoded, width: 320);
    final w = resized.width;
    final h = resized.height;

    final overlayImg = img.Image.from(resized);

    // Subtle cool desaturation on non-lesion background so hot lesion clusters pop cleanly
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = resized.getPixel(x, y);
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();
        final luma = (0.299 * r + 0.587 * g + 0.114 * b).round();
        final dr = ((r * 0.45 + luma * 0.55) * 0.78).round().clamp(0, 255);
        final dg = ((g * 0.45 + luma * 0.55) * 0.80).round().clamp(0, 255);
        final db = ((b * 0.45 + luma * 0.55) * 0.92).round().clamp(0, 255);
        overlayImg.setPixelRgba(x, y, dr, dg, db, 255);
      }
    }

    // Highlight necrotic, rust, and chlorotic blight edge clusters
    for (int y = 0; y < h; y += 3) {
      for (int x = 0; x < w; x += 3) {
        final pixel = resized.getPixel(x, y);
        final r = pixel.r;
        final g = pixel.g;
        final b = pixel.b;

        final isNecrotic = (r > 60 && r > b && (g - r).abs() < 50 && g < 180);
        final isBlightEdge = (r > 100 && g > 90 && b < 70);
        final isRust = (r > 125 && g > 55 && g < 145 && b < 75 && (r - g) > 30);

        if (isNecrotic || isBlightEdge || isRust) {
          overlayImg.setPixelRgba(x, y, 255, 210, 40, 215);
          if (x + 1 < w) overlayImg.setPixelRgba(x + 1, y, 255, 95, 25, 195);
          if (y + 1 < h) overlayImg.setPixelRgba(x, y + 1, 255, 70, 20, 195);
          if (x + 2 < w && y + 1 < h) {
            overlayImg.setPixelRgba(x + 2, y + 1, 229, 57, 53, 145);
          }
        }
      }
    }

    return Uint8List.fromList(img.encodeJpg(overlayImg, quality: 82));
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final fileExists = mediaExists(widget.imagePath, widget.imageBytes);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 280,
        width: double.infinity,
        color: const Color(0xFF2B3A2C),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!fileExists)
              const Center(
                child: Icon(Icons.image_not_supported,
                    color: Colors.white54, size: 48),
              )
            else
              AnimatedCrossFade(
                firstChild: buildMediaImage(
                  imagePath: widget.imagePath,
                  imageBytes: widget.imageBytes,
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
                    : const SizedBox(
                        height: 280,
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                crossFadeState: _showHeatmap && _heatmapBytes != null
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 260),
              ),

            // Top-right rounded pill toggle matching Figma v2
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                key: widget.toggleButtonKey,
                color: _showHeatmap
                    ? const Color(0xFFD32F2F)
                    : const Color(0xFF212121).withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(999),
                elevation: 4,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: (!fileExists || _isGenerating) ? null : _toggleHeatmap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isGenerating)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        else
                          Icon(
                            _showHeatmap
                                ? Icons.layers_clear
                                : Icons.track_changes,
                            size: 16,
                            color: Colors.white,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          _isGenerating
                              ? 'Generating...'
                              : _showHeatmap
                                  ? lang.t('standard_view')
                                  : lang.t('heatmap'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom-left active heatmap badge
            if (_showHeatmap)
              Positioned(
                bottom: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF5722),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Highlighting Pathogen Lesion Clusters',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
