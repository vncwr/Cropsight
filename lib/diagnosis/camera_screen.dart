import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../main.dart';
import 'results_screen.dart';
import '../ui/tutorial_overlay.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  bool _isCameraInitialized = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (cameras.isEmpty) return;
    
    _controller = CameraController(
      cameras[0],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      print('Camera error: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (!_controller!.value.isInitialized) return;
    if (_controller!.value.isTakingPicture) return;

    try {
      final XFile file = await _controller!.takePicture();
      _navigateToResults(File(file.path));
    } catch (e) {
      print('Capture error: $e');
    }
  }

  Future<void> _pickGallery() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      _navigateToResults(File(pickedFile.path));
    }
  }

  void _navigateToResults(File image) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResultsScreen(imageFile: image),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCameraInitialized) {
      TutorialGuide.showOnce(context, 'camera', 2, 4);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Capture Image')),
      body: _isCameraInitialized
          ? Container(
              key: TutorialGuide.cameraPreviewKey,
              child: CameraPreview(_controller!),
            )
          : const Center(child: CircularProgressIndicator()),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          key: TutorialGuide.cameraControlsKey,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(Icons.photo_library),
              onPressed: _pickGallery,
            ),
            FloatingActionButton(
              onPressed: _takePicture,
              child: const Icon(Icons.camera),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}
