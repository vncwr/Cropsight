import 'dart:typed_data';
import 'package:flutter_litert/flutter_litert.dart';

class LiteRtSession {
  final Interpreter _interpreter;
  final List<int> inputShape;
  final List<int> outputShape;

  LiteRtSession._(this._interpreter, this.inputShape, this.outputShape);

  static Future<LiteRtSession> fromAsset(String assetPath) async {
    final interpreter = await Interpreter.fromAsset(assetPath);
    interpreter.allocateTensors();
    final inShape = List<int>.from(interpreter.getInputTensor(0).shape);
    final outShape = List<int>.from(interpreter.getOutputTensor(0).shape);
    return LiteRtSession._(interpreter, inShape, outShape);
  }

  Future<List<double>> run(
    Float32List flatInput,
    int height,
    int width,
    int classCount,
  ) async {
    final reshapedInput = flatInput.reshape([1, height, width, 3]);
    final output = List.filled(classCount, 0.0).reshape([1, classCount]);
    _interpreter.run(reshapedInput, output);
    return (output[0] as List).cast<double>();
  }

  void close() {
    _interpreter.close();
  }
}
