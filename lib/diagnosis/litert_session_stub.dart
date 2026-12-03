import 'dart:typed_data';

class LiteRtSession {
  List<int> get inputShape => const [];
  List<int> get outputShape => const [];

  static Future<LiteRtSession> fromAsset(String assetPath) {
    throw UnsupportedError('LiteRT is unavailable on this platform.');
  }

  Future<List<double>> run(
    Float32List flatInput,
    int height,
    int width,
    int classCount,
  ) {
    throw UnsupportedError('LiteRT is unavailable on this platform.');
  }

  void close() {}
}
