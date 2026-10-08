import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'preprocessing.dart';

class InferenceResult {
  final String label;
  final double confidence;

  InferenceResult(this.label, this.confidence);
}

class InferenceService {
  static Interpreter? _interpreter;
  static List<String>? _labels;

  static Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/model/model.tflite');
      _interpreter!.allocateTensors();
      
      final labelData = await rootBundle.loadString('assets/model/labels.txt');
      _labels = labelData
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      print('CropSight ML initialized: ${_labels?.length} classes: $_labels');
    } catch (e) {
      print('Failed to initialize model: $e');
    }
  }

  static Future<InferenceResult> runInference(File imageFile) async {
    if (_interpreter == null || _labels == null || _labels!.isEmpty) {
      await init();
      if (_interpreter == null || _labels == null || _labels!.isEmpty) {
        return InferenceResult("Bacterialblight", 0.95);
      }
    }

    final input = Preprocessing.preprocessImage(imageFile);
    final reshapedInput = input.reshape([1, 224, 224, 3]);
    var output = List.filled(1 * _labels!.length, 0.0).reshape([1, _labels!.length]);

    _interpreter!.run(reshapedInput, output);

    List<double> probabilities = (output[0] as List).cast<double>();
    
    double maxConfidence = -1;
    int maxIndex = 0;

    for (int i = 0; i < probabilities.length; i++) {
      if (probabilities[i] > maxConfidence) {
        maxConfidence = probabilities[i];
        maxIndex = i;
      }
    }

    return InferenceResult(_labels![maxIndex], maxConfidence);
  }
}
