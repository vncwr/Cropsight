import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:flutter/services.dart';

const String _liteRtModuleUrl =
    'https://cdn.jsdelivr.net/npm/@litertjs/core@2.6.0/+esm';
const String _liteRtWasmUrl =
    'https://cdn.jsdelivr.net/npm/@litertjs/core@2.6.0/wasm/';

Future<void>? _liteRtInitFuture;

Future<JSObject> _ensureLiteRtLoaded() async {
  final existing = globalContext['LiteRt'];
  if (existing != null && existing.isA<JSObject>()) {
    return existing as JSObject;
  }

  _liteRtInitFuture ??= _injectAndWaitForLiteRt();
  await _liteRtInitFuture;

  final loaded = globalContext['LiteRt'];
  if (loaded == null || !loaded.isA<JSObject>()) {
    throw StateError('LiteRT.js failed to attach to window.LiteRt');
  }
  return loaded as JSObject;
}

Future<void> _injectAndWaitForLiteRt() async {
  final readyAny = globalContext['LiteRtReady'];
  if (readyAny != null && readyAny.isA<JSBoolean>()) {
    if ((readyAny as JSBoolean).toDart) return;
    final err = globalContext['LiteRtLoadError']?.dartify();
    throw StateError('LiteRT.js failed to initialize: $err');
  }

  final doc = globalContext['document'] as JSObject;
  final head = doc.getProperty<JSObject?>('head'.toJS);
  if (head == null) {
    throw StateError('document.head unavailable for LiteRT.js loader');
  }

  final completer = Completer<void>();
  void onReady(JSAny _) {
    if (!completer.isCompleted) completer.complete();
  }

  globalContext.callMethod<JSAny?>(
    'addEventListener'.toJS,
    'litert-ready'.toJS,
    onReady.toJS,
  );

  final body = '''
try {
  for (let attempt = 1; ; attempt++) {
    try {
      const mod = await import("$_liteRtModuleUrl");
      await mod.loadLiteRt("$_liteRtWasmUrl");
      window.LiteRt = mod;
      window.LiteRtReady = true;
      break;
    } catch (e) {
      if (attempt < 3) {
        await new Promise((r) => setTimeout(r, 1000 * attempt));
        continue;
      }
      window.LiteRtReady = false;
      window.LiteRtLoadError = e && e.message ? e.message : String(e);
      break;
    }
  }
} finally {
  window.dispatchEvent(new Event('litert-ready'));
}
''';

  final script = doc.callMethod<JSObject>('createElement'.toJS, 'script'.toJS);
  script['type'] = 'module'.toJS;
  script['textContent'] = body.toJS;
  head.callMethod<JSAny?>('appendChild'.toJS, script);

  await completer.future.timeout(
    const Duration(seconds: 30),
    onTimeout: () => throw StateError(
      'LiteRT.js did not finish loading within 30s',
    ),
  );

  final ok = globalContext['LiteRtReady'];
  if (ok == null || !ok.isA<JSBoolean>() || !(ok as JSBoolean).toDart) {
    final err = globalContext['LiteRtLoadError']?.dartify() ?? 'unknown error';
    throw StateError('LiteRT.js failed to initialize: $err');
  }
}

List<int> _parseStaticShape(JSObject detail) {
  final shapeAny = detail.getProperty<JSAny?>('shape'.toJS);
  final List<int> raw;
  if (shapeAny != null && shapeAny.isA<JSInt32Array>()) {
    raw = (shapeAny as JSInt32Array).toDart.toList(growable: false);
  } else {
    final dyn = shapeAny?.dartify() as List?;
    raw = dyn == null
        ? const <int>[]
        : dyn.map((e) => (e as num).toInt()).toList(growable: false);
  }
  // Normalize dynamic batch dimension (-1) to batch size 1 for single-image inference.
  return raw.map((d) => d <= 0 ? 1 : d).toList(growable: false);
}

/// Pins dynamic `-1` batch dims in TFLite FlatBuffer `shape_signature` fields
/// to `1` in-memory for LiteRT.js WASM (`[1, H, W, 3]`), leaving the `.tflite`
/// asset file on disk untouched.
Uint8List _pinStaticBatchInFlatBuffer(Uint8List rawBytes) {
  if (rawBytes.lengthInBytes < 16) return rawBytes;
  final patched = Uint8List.fromList(rawBytes);
  final bd = ByteData.sublistView(patched);

  int u32(int o) => bd.getUint32(o, Endian.little);
  int i32(int o) => bd.getInt32(o, Endian.little);
  int u16(int o) => bd.getUint16(o, Endian.little);

  int fld(int tbl, int idx) {
    final vt = tbl - i32(tbl);
    final vlen = u16(vt);
    final off = 4 + 2 * idx;
    if (off >= vlen) return 0;
    final fo = u16(vt + off);
    return fo == 0 ? 0 : tbl + fo;
  }

  final root = u32(0);
  final sgsF = fld(root, 2); // Model.subgraphs
  if (sgsF == 0) return patched;
  final sgs = sgsF + u32(sgsF);
  final sgCount = u32(sgs);

  for (var sgIdx = 0; sgIdx < sgCount; sgIdx++) {
    final sgEl = sgs + 4 + 4 * sgIdx;
    final sg = sgEl + u32(sgEl);
    final tsF = fld(sg, 0); // SubGraph.tensors
    if (tsF == 0) continue;
    final ts = tsF + u32(tsF);
    final tCount = u32(ts);

    for (var ti = 0; ti < tCount; ti++) {
      final tEl = ts + 4 + 4 * ti;
      final t = tEl + u32(tEl);
      final ssf = fld(t, 7); // Tensor.shape_signature
      if (ssf == 0) continue;
      final ssv = ssf + u32(ssf);
      final len = u32(ssv);
      if (len > 0 && i32(ssv + 4) == -1) {
        bd.setInt32(ssv + 4, 1, Endian.little);
      }
    }
  }
  return patched;
}

/// Web LiteRT session backed directly by Google's `@litertjs/core` WASM runtime,
/// supporting models exported with dynamic batch dims (`[-1, H, W, 3]`).
class LiteRtSession {
  final JSObject _liteRtRoot;
  final JSObject _compiledModel;
  final List<int> inputShape;
  final List<int> outputShape;
  bool _closed = false;

  LiteRtSession._(
    this._liteRtRoot,
    this._compiledModel,
    this.inputShape,
    this.outputShape,
  );

  static Future<LiteRtSession> fromAsset(String assetPath) async {
    final liteRtRoot = await _ensureLiteRtLoaded();
    final raw = await rootBundle.load(assetPath);
    final bytes = _pinStaticBatchInFlatBuffer(
      raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
    );

    final options = JSObject();
    options['accelerator'] = 'wasm'.toJS;

    final compilePromise = liteRtRoot.callMethod<JSPromise<JSObject>>(
      'loadAndCompile'.toJS,
      bytes.toJS,
      options,
    );
    final compiled = await compilePromise.toDart;

    final inDetails =
        compiled.callMethod<JSArray<JSObject>>('getInputDetails'.toJS).toDart;
    final outDetails =
        compiled.callMethod<JSArray<JSObject>>('getOutputDetails'.toJS).toDart;
    if (inDetails.isEmpty || outDetails.isEmpty) {
      compiled.callMethod<JSAny?>('delete'.toJS);
      throw StateError('LiteRT web model returned empty tensor details.');
    }

    final inShape = _parseStaticShape(inDetails.first);
    final outShape = _parseStaticShape(outDetails.first);
    return LiteRtSession._(liteRtRoot, compiled, inShape, outShape);
  }

  Future<List<double>> run(
    Float32List flatInput,
    int height,
    int width,
    int classCount,
  ) async {
    if (_closed) {
      throw StateError('LiteRtSession has already been closed.');
    }

    final tensorCtor = _liteRtRoot['Tensor'] as JSFunction;
    final shapeJs = Int32List.fromList([1, height, width, 3]).toJS;
    final inputTensor =
        tensorCtor.callAsConstructor<JSObject>(flatInput.toJS, shapeJs);

    JSArray<JSObject> outputsJs;
    try {
      final runPromise = _compiledModel.callMethod<JSPromise<JSArray<JSObject>>>(
        'run'.toJS,
        inputTensor,
      );
      outputsJs = await runPromise.toDart;
    } finally {
      inputTensor.callMethod<JSAny?>('delete'.toJS);
    }

    final outputs = outputsJs.toDart;
    try {
      if (outputs.isEmpty) {
        throw StateError('LiteRT web inference returned no output tensors.');
      }
      final outTensor = outputs.first;
      Float32List? outFloats;
      try {
        final arr = outTensor.callMethod<JSAny>('toTypedArray'.toJS);
        if (arr.isA<JSFloat32Array>()) {
          outFloats = Float32List.fromList((arr as JSFloat32Array).toDart);
        }
      } catch (_) {}

      if (outFloats == null) {
        final dataPromise =
            outTensor.callMethod<JSPromise<JSAny>>('data'.toJS);
        final arr = await dataPromise.toDart;
        if (arr.isA<JSFloat32Array>()) {
          outFloats = (arr as JSFloat32Array).toDart;
        }
      }

      if (outFloats == null) {
        throw StateError('LiteRT web output tensor is not Float32.');
      }
      return outFloats.toList(growable: false);
    } finally {
      for (final t in outputs) {
        t.callMethod<JSAny?>('delete'.toJS);
      }
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _compiledModel.callMethod<JSAny?>('delete'.toJS);
  }
}
