import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import '../main.dart';
import '../models/crop_catalog.dart';
import '../ui/theme/cropsight_theme.dart';
import '../ui/tutorial_overlay.dart';
import '../ui/widgets/cs_components.dart';
import 'inference_service.dart';
import 'results_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _cameraUnavailable = false;
  bool _isBusy = false;
  late final AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (kIsWeb && cameras.isEmpty) {
      try {
        cameras = await availableCameras();
      } catch (e) {
        debugPrint('Web camera discovery notice: $e');
      }
    }

    if (cameras.isEmpty) {
      if (mounted) setState(() => _cameraUnavailable = true);
      return;
    }

    _controller = CameraController(
      cameras[0],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() => _isCameraInitialized = true);
      }
    } catch (e) {
      debugPrint('Camera error: $e');
      if (mounted) {
        setState(() => _cameraUnavailable = true);
      }
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_isBusy) return;
    if (_controller == null || !_controller!.value.isInitialized) {
      _openGallerySheet();
      return;
    }
    if (_controller!.value.isTakingPicture) return;

    setState(() => _isBusy = true);
    _scanController.repeat(reverse: true);
    try {
      final XFile file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      _navigateToResults(
        imagePath: kIsWeb ? '' : file.path,
        imageBytes: bytes,
        isCameraCapture: true,
      );
    } catch (e) {
      debugPrint('Capture error: $e');
      if (mounted) {
        showCsToast(context, 'Capture failed — try picking from gallery');
      }
    } finally {
      _scanController.stop();
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickFromDeviceGallery() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      final bytes = await pickedFile.readAsBytes();
      if (!mounted) return;
      _navigateToResults(
        imagePath: kIsWeb ? '' : pickedFile.path,
        imageBytes: bytes,
      );
    }
  }

  Future<void> _pickSampleAsset(SampleGalleryItem item) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    _scanController.repeat(reverse: true);
    try {
      final byteData = await rootBundle.load(item.assetPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      if (!mounted) return;
      _navigateToResults(
        imagePath: 'asset:${item.assetPath}',
        imageBytes: bytes,
      );
    } catch (e) {
      debugPrint('Sample load error: $e');
    } finally {
      _scanController.stop();
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _navigateToResults({
    String imagePath = '',
    Uint8List? imageBytes,
    bool isCameraCapture = false,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          imagePath: imagePath,
          imageBytes: imageBytes,
          isCameraCapture: isCameraCapture,
        ),
      ),
    );
  }

  void _openGallerySheet() {
    if (_isBusy) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _GalleryBottomSheet(
          onUploadDevice: () {
            Navigator.of(sheetCtx).pop();
            _pickFromDeviceGallery();
          },
          onPickSample: (item) {
            Navigator.of(sheetCtx).pop();
            _pickSampleAsset(item);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    if (_isCameraInitialized || _cameraUnavailable) {
      TutorialGuide.showOnce(context, 'camera', 2, 4);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: CsAppBar(title: lang.t('capture_image')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live camera feed or clean offline viewfinder fallback
          if (_isCameraInitialized && _controller != null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.previewSize?.height ?? 720,
                height: _controller!.value.previewSize?.width ?? 1280,
                child: CameraPreview(_controller!),
              ),
            )
          else if (_cameraUnavailable)
            Container(
              color: const Color(0xFF131D14),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.eco,
                        size: 54,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        lang.t('camera_unavailable'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),

          // Top & bottom subtle dark vignettes
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.48),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.50),
                  ],
                  stops: const [0.0, 0.28, 0.72, 1.0],
                ),
              ),
            ),
          ),

          // Top auto-detect indicator badge (replaces manual CropPicker)
          if (!_isBusy)
            Positioned(
              top: 14,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: Color(0xFF81C784),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        lang.t('camera_auto_pill'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Hint label
          Positioned(
            top: 56,
            left: 24,
            right: 24,
            child: Text(
              _isBusy
                  ? '${lang.t('analyzing_leaf')}…'
                  : lang.t('frame_hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                shadows: [
                  Shadow(color: Colors.black54, blurRadius: 6),
                ],
              ),
            ),
          ),

          // Center 240x280 rounded corner viewfinder brackets + animated scan line
          Center(
            child: Container(
              key: TutorialGuide.cameraPreviewKey,
              width: 240,
              height: 280,
              margin: const EdgeInsets.only(top: 18),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _ViewfinderBracketsPainter()),
                  ),
                  if (_isBusy)
                    AnimatedBuilder(
                      animation: _scanController,
                      builder: (context, _) {
                        return Positioned(
                          left: 8,
                          right: 8,
                          top: 8 + _scanController.value * 260,
                          child: Container(
                            height: 2.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF69F0AE),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFF69F0AE),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),

          // Model ready status pill at bottom of viewfinder
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: InferenceService.readyNotifier,
                builder: (context, _, __) {
                  final unifiedLoaded = InferenceService.hasUnifiedModel;
                  final anyLoaded = InferenceService.hasAnyTfliteModel;
                  final isLoading = InferenceService.isInitializing;
                  return Container(
                    constraints: const BoxConstraints(maxWidth: 340),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          unifiedLoaded || anyLoaded
                              ? Icons.memory
                              : isLoading
                                  ? Icons.hourglass_top
                                  : Icons.warning_amber_rounded,
                          size: 14,
                          color: unifiedLoaded || anyLoaded
                              ? Colors.white
                              : const Color(0xFFFFCA28),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            unifiedLoaded
                                ? lang.t('unified_model_ready')
                                : anyLoaded
                                    ? lang.t('auto_model_ready')
                                    : isLoading
                                        ? 'Loading Edge-AI model…'
                                        : (InferenceService.lastLoadError !=
                                                null
                                            ? 'AI offline: ${InferenceService.lastLoadError}'
                                            : 'AI model offline (check logs)'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 84,
        decoration: BoxDecoration(
          color: CropSightTheme.cameraFooter,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 4,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left: Gallery bottom sheet button
            Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                icon: const Icon(
                  Icons.photo_library,
                  color: Color(0xFF424242),
                  size: 26,
                ),
                tooltip: lang.t('choose_photo'),
                onPressed: _isBusy ? null : _openGallerySheet,
              ),
            ),

            // Center: Raised circular green shutter button with 4px white ring
            Transform.translate(
              offset: const Offset(0, -14),
              child: GestureDetector(
                key: TutorialGuide.cameraControlsKey,
                onTap: _takePicture,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: CropSightTheme.brand,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isBusy
                        ? const SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 32,
                          ),
                  ),
                ),
              ),
            ),

            // Right balancing spacer
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}

class _ViewfinderBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 36.0;
    const r = 16.0;

    // Top-left
    final tl = Path()
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(len, 0);
    canvas.drawPath(tl, paint);

    // Top-right
    final tr = Path()
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, len);
    canvas.drawPath(tr, paint);

    // Bottom-left
    final bl = Path()
      ..moveTo(0, size.height - len)
      ..lineTo(0, size.height - r)
      ..quadraticBezierTo(0, size.height, r, size.height)
      ..lineTo(len, size.height);
    canvas.drawPath(bl, paint);

    // Bottom-right
    final br = Path()
      ..moveTo(size.width - len, size.height)
      ..lineTo(size.width - r, size.height)
      ..quadraticBezierTo(
          size.width, size.height, size.width, size.height - r)
      ..lineTo(size.width, size.height - len);
    canvas.drawPath(br, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GalleryBottomSheet extends StatelessWidget {
  final VoidCallback onUploadDevice;
  final ValueChanged<SampleGalleryItem> onPickSample;

  const _GalleryBottomSheet({
    required this.onUploadDevice,
    required this.onPickSample,
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFBDBDBD),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    lang.t('choose_photo'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: CropSightTheme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF616161)),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Text(
              lang.t('choose_photo_sub'),
              style: const TextStyle(
                fontSize: 12.5,
                color: CropSightTheme.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.56,
              ),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                children: [
                // Tile 0: Upload from device
                InkWell(
                  onTap: onUploadDevice,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F8F1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: CropSightTheme.brandBorder,
                        width: 1.8,
                      ),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 28,
                          color: CropSightTheme.brand,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          lang.t('upload_from_device'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: CropSightTheme.brand,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bundled real field sample photos
                ...CropCatalog.offlineSamples.map((sample) {
                  return InkWell(
                    onTap: () => onPickSample(sample),
                    borderRadius: BorderRadius.circular(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            sample.assetPath,
                            fit: BoxFit.cover,
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(6, 16, 6, 5),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.72),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: Text(
                                lang.isTagalog
                                    ? sample.labelTl
                                    : sample.labelEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
