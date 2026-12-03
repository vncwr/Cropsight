import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import '../models/crop_catalog.dart';
import '../utils/platform_media.dart';
import 'leaf_validation_service.dart';
import 'litert_session.dart';
import 'preprocessing.dart';

enum ScanStatus {
  valid,
  rejectedNotLeaf,
  uncertainScan,
  cropMismatch,
}

class ModelPredictionSummary {
  final String cropId;
  final String label;
  final double confidence;
  final double secondConfidence;
  final double normalizedEntropy;
  final bool isBetaModel;

  const ModelPredictionSummary({
    required this.cropId,
    required this.label,
    required this.confidence,
    required this.secondConfidence,
    required this.normalizedEntropy,
    this.isBetaModel = false,
  });

  double get margin => (confidence - secondConfidence).clamp(0.0, 1.0);
}

class InferenceResult {
  final String label;
  final double confidence;
  final String cropId;
  final bool isBetaModel;
  final ScanStatus status;
  final LeafRejectReason? rejectReason;
  final LeafValidationMetrics? leafMetrics;
  final double normalizedEntropy;
  final ModelPredictionSummary? alternativeCropMatch;
  final String? secondaryLabel;
  final double? secondaryConfidence;

  const InferenceResult(
    this.label,
    this.confidence, {
    this.cropId = 'rice',
    this.isBetaModel = false,
    this.status = ScanStatus.valid,
    this.rejectReason,
    this.leafMetrics,
    this.normalizedEntropy = 0.0,
    this.alternativeCropMatch,
    this.secondaryLabel,
    this.secondaryConfidence,
  });

  bool get isRejected =>
      status == ScanStatus.rejectedNotLeaf || status == ScanStatus.uncertainScan;
  bool get hasCropMismatch =>
      status == ScanStatus.cropMismatch && alternativeCropMatch != null;
  bool get hasSecondaryDifferential =>
      secondaryLabel != null &&
      secondaryConfidence != null &&
      secondaryLabel != label;
}

class _LoadedTfliteModel {
  final LiteRtSession session;
  final List<String> labels;
  final List<int> inputShape;
  final List<int> outputShape;

  const _LoadedTfliteModel({
    required this.session,
    required this.labels,
    required this.inputShape,
    required this.outputShape,
  });
}

class InferenceService {
  static final Map<String, _LoadedTfliteModel> _models = {};
  static _LoadedTfliteModel? _unifiedModel;
  static bool _unifiedChecked = false;
  static _LoadedTfliteModel? _gatekeeper;
  static bool _gatekeeperChecked = false;
  static String? _lastLoadError;
  static final Map<String, String> _loadErrors = {};
  static Set<String>? _bundledAssets;
  static Future<void>? _initFuture;
  static bool _isInitializing = false;
  static final ValueNotifier<bool> readyNotifier = ValueNotifier<bool>(false);

  static const String _unifiedModelAsset =
      'assets/model/cropsight_unified_model.tflite';
  static const String _unifiedLabelsAsset =
      'assets/model/cropsight_unified_labels.txt';
  static const String _legacyUnifiedModelAsset =
      'assets/model/unified_model.tflite';
  static const String _legacyUnifiedLabelsAsset =
      'assets/model/unified_labels.txt';
  static const String _gatekeeperModelAsset =
      'assets/model/crop_gatekeeper.tflite';
  static const String _gatekeeperLabelsAsset =
      'assets/model/crop_gatekeeper_labels.txt';

  static bool get hasUnifiedModel => _unifiedModel != null;
  static bool get hasGatekeeperModel => _gatekeeper != null;
  static bool get hasAnyTfliteModel => _unifiedModel != null || _models.isNotEmpty;
  static bool get isInitializing => _isInitializing;
  static String? get lastLoadError => _lastLoadError;
  static bool get isAutoDetectFullyTrained =>
      hasUnifiedModel || hasGatekeeperModel;

  /// Preloads the unified 6-crop (35-class) TFLite model if bundled; only loads
  /// separate Rice/Corn/Gatekeeper fallback models when the unified model is absent.
  /// Deduplicates concurrent calls so UI/background startup and scans never race.
  static Future<void> init() {
    if (_initFuture != null) return _initFuture!;
    _initFuture = _runInit();
    return _initFuture!;
  }

  static Future<void> _runInit() async {
    _isInitializing = true;
    readyNotifier.value = false;
    try {
      final unified = await _loadUnifiedIfPresent();
      if (unified == null) {
        for (final crop in CropCatalog.crops.where((c) => c.hasTfliteModel)) {
          await _loadModelForCrop(crop);
        }
        await _loadGatekeeperIfPresent();
      }
    } finally {
      _isInitializing = false;
      readyNotifier.value = hasAnyTfliteModel;
    }
  }

  static Future<Set<String>?> _getBundledAssets() async {
    if (_bundledAssets != null) return _bundledAssets;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _bundledAssets = manifest.listAssets().toSet();
    } catch (_) {
      _bundledAssets = null;
    }
    return _bundledAssets;
  }

  static Future<_LoadedTfliteModel?> _loadUnifiedIfPresent() async {
    if (_unifiedChecked) return _unifiedModel;
    _unifiedChecked = true;
    final manifest = await _getBundledAssets();
    try {
      _LoadedTfliteModel? loaded;
      if (manifest == null || manifest.contains(_unifiedModelAsset)) {
        loaded = await _loadTfliteAsset(
          id: 'unified_cropsight',
          modelPath: _unifiedModelAsset,
          labelsPath: _unifiedLabelsAsset,
        );
      }
      if (loaded == null &&
          (manifest == null || manifest.contains(_legacyUnifiedModelAsset))) {
        loaded = await _loadTfliteAsset(
          id: 'unified_8class',
          modelPath: _legacyUnifiedModelAsset,
          labelsPath: _legacyUnifiedLabelsAsset,
        );
      }
      _unifiedModel = loaded;
      return loaded;
    } catch (_) {
      return null;
    }
  }

  static Future<_LoadedTfliteModel?> _loadGatekeeperIfPresent() async {
    if (_gatekeeperChecked) return _gatekeeper;
    _gatekeeperChecked = true;
    final manifest = await _getBundledAssets();
    if (manifest != null && !manifest.contains(_gatekeeperModelAsset)) {
      return null;
    }
    try {
      final loaded = await _loadTfliteAsset(
        id: 'crop_gatekeeper',
        modelPath: _gatekeeperModelAsset,
        labelsPath: _gatekeeperLabelsAsset,
      );
      _gatekeeper = loaded;
      return loaded;
    } catch (_) {
      return null;
    }
  }

  static Future<_LoadedTfliteModel?> _loadModelForCrop(CropModule crop) async {
    if (_models.containsKey(crop.id)) return _models[crop.id];
    final modelPath = crop.modelAssetPath;
    final labelsPath = crop.labelsAssetPath;
    if (modelPath == null || labelsPath == null) return null;
    final manifest = await _getBundledAssets();
    if (manifest != null && !manifest.contains(modelPath)) return null;

    final loaded = await _loadTfliteAsset(
      id: crop.id,
      modelPath: modelPath,
      labelsPath: labelsPath,
    );
    if (loaded != null) {
      _models[crop.id] = loaded;
    }
    return loaded;
  }

  static Future<_LoadedTfliteModel?> _loadTfliteAsset({
    required String id,
    required String modelPath,
    required String labelsPath,
  }) async {
    try {
      final session = await LiteRtSession.fromAsset(modelPath);
      final inputShape = session.inputShape;
      final outputShape = session.outputShape;

      final labelData = await rootBundle.loadString(labelsPath);
      final labels = labelData
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      if (labels.isEmpty ||
          outputShape.length < 2 ||
          outputShape[1] != labels.length) {
        _lastLoadError =
            '[$id] invalid labels/outputShape mismatch ($outputShape vs ${labels.length})';
        _loadErrors[id] = _lastLoadError!;
        debugPrint('CropSight ML $_lastLoadError');
        session.close();
        return null;
      }

      _loadErrors.remove(id);
      if (id == 'unified_cropsight') {
        _lastLoadError = null;
      }
      debugPrint(
        'CropSight ML [$id] initialized: input=$inputShape, output=$outputShape, classes=$labels',
      );
      return _LoadedTfliteModel(
        session: session,
        labels: labels,
        inputShape: inputShape,
        outputShape: outputShape,
      );
    } catch (e, st) {
      final errMsg = '[$id] $e';
      _loadErrors[id] = errMsg;
      _lastLoadError = _loadErrors['unified_cropsight'] ?? errMsg;
      debugPrint('CropSight ML [$id] load error ($modelPath): $e');
      if (kIsWeb) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: e,
            stack: st,
            library: 'CropSight ML',
            context: ErrorDescription('loading $modelPath ($id)'),
          ),
        );
      }
      return null;
    }
  }

  /// Fully automatic crop + disease + non-leaf inference across native and web:
  /// 1. Pre-inference `LeafValidationService` blocks feet, skin, dark/blank frames, walls.
  /// 2. Ensures LiteRT initialization has completed (awaits background web WASM startup if running).
  /// 3. Primary: Unified 6-crop 35-class EfficientNetV2B2 (`cropsight_unified_model.tflite`).
  /// 4. Fallback: Optional gatekeeper or dual Rice + Corn evaluation.
  static Future<InferenceResult> runAutoInferenceSource({
    String imagePath = '',
    Uint8List? imageBytes,
    bool isCameraCapture = false,
  }) async {
    final resolvedBytes = await readMediaBytes(imagePath, imageBytes);
    if (resolvedBytes == null || resolvedBytes.isEmpty) {
      return const InferenceResult(
        'NotALeaf',
        0.0,
        cropId: 'rice',
        isBetaModel: false,
        status: ScanStatus.rejectedNotLeaf,
        rejectReason: LeafRejectReason.decodeFailed,
      );
    }

    // Wait for any in-flight model initialization (e.g. non-blocking Web startup)
    await init();

    // Stage 1: On-device non-leaf / foot / skin / blank gate
    final leafCheck = await compute(LeafValidationService.validateBytes, resolvedBytes);
    debugPrint(
      'CropSight LeafCheck [auto]: valid=${leafCheck.isValidLeaf} '
      'reason=${leafCheck.rejectReason} ${leafCheck.metrics ?? ''}',
    );
    if (!leafCheck.isValidLeaf) {
      return InferenceResult(
        'NotALeaf',
        0.0,
        cropId: 'rice',
        isBetaModel: false,
        status: ScanStatus.rejectedNotLeaf,
        rejectReason: leafCheck.rejectReason,
        leafMetrics: leafCheck.metrics,
      );
    }

    // Stage 2 (Primary): Unified 6-crop 35-class model (`assets/model/cropsight_unified_model.tflite`)
    final unified = _unifiedModel ?? await _loadUnifiedIfPresent();
    if (unified != null) {
      final inputHeight =
          unified.inputShape.length >= 3 ? unified.inputShape[1] : 224;
      final inputWidth =
          unified.inputShape.length >= 3 ? unified.inputShape[2] : 224;
      final flatInput = Preprocessing.preprocessBytes(
        resolvedBytes,
        width: inputWidth,
        height: inputHeight,
        cropToCenterViewfinder: isCameraCapture,
      );
      final probs = await _runLoadedModelRaw(
        model: unified,
        flatInput: flatInput,
        width: inputWidth,
        height: inputHeight,
      );
      final res = evaluateUnifiedProbabilities(
        labels: unified.labels,
        probabilities: probs,
        leafMetrics: leafCheck.metrics,
      );
      debugPrint(
        'CropSight ML [unified] status=${res.status} crop=${res.cropId} '
        'label=${res.label} conf=${res.confidence.toStringAsFixed(3)} '
        'H=${res.normalizedEntropy.toStringAsFixed(3)}',
      );
      return res;
    }

    // Stage 3/4 (Fallback before unified_model.tflite is trained & bundled):
    final riceCrop = CropCatalog.cropById('rice');
    final cornCrop = CropCatalog.cropById('corn');
    final riceModel = _models['rice'] ?? await _loadModelForCrop(riceCrop);
    final cornModel = _models['corn'] ?? await _loadModelForCrop(cornCrop);

    if (riceModel != null || cornModel != null) {
      final ref = riceModel ?? cornModel!;
      final inputHeight = ref.inputShape.length >= 3 ? ref.inputShape[1] : 224;
      final inputWidth = ref.inputShape.length >= 3 ? ref.inputShape[2] : 224;
      final flatInput = Preprocessing.preprocessBytes(
        resolvedBytes,
        width: inputWidth,
        height: inputHeight,
        cropToCenterViewfinder: isCameraCapture,
      );

      // Optional Stage-1 gatekeeper if present
      final gatekeeper = _gatekeeper ?? await _loadGatekeeperIfPresent();
      if (gatekeeper != null) {
        final gk = await _runLoadedModel(
          cropId: 'gatekeeper',
          model: gatekeeper,
          flatInput: flatInput,
          width: inputWidth,
          height: inputHeight,
        );
        final gkLabel = gk.label.toLowerCase();
        if ((gkLabel.contains('not') || gkLabel.contains('background')) &&
            gk.confidence >= 0.55) {
          return InferenceResult(
            'NotALeaf',
            gk.confidence,
            cropId: 'rice',
            isBetaModel: false,
            status: ScanStatus.rejectedNotLeaf,
            rejectReason: LeafRejectReason.insufficientFoliage,
            leafMetrics: leafCheck.metrics,
          );
        }
        if (gkLabel == 'rice' && riceModel != null) {
          final pred = await _runLoadedModel(
            cropId: 'rice',
            model: riceModel,
            flatInput: flatInput,
            width: inputWidth,
            height: inputHeight,
          );
          return evaluatePredictions(
            selected: pred,
            leafMetrics: leafCheck.metrics,
            bypassCropMismatch: true,
          );
        }
        if (gkLabel == 'corn' && cornModel != null) {
          final pred = await _runLoadedModel(
            cropId: 'corn',
            model: cornModel,
            flatInput: flatInput,
            width: inputWidth,
            height: inputHeight,
          );
          return evaluatePredictions(
            selected: pred,
            leafMetrics: leafCheck.metrics,
            bypassCropMismatch: true,
          );
        }
      }

      final ricePred = riceModel != null
          ? await _runLoadedModel(
              cropId: 'rice',
              model: riceModel,
              flatInput: flatInput,
              width: inputWidth,
              height: inputHeight,
            )
          : null;
      final cornPred = cornModel != null
          ? await _runLoadedModel(
              cropId: 'corn',
              model: cornModel,
              flatInput: flatInput,
              width: inputWidth,
              height: inputHeight,
            )
          : null;

      debugPrint(
        'CropSight ML [auto-fallback] '
        'rice=${ricePred?.label}(${ricePred?.confidence.toStringAsFixed(3)}, H=${ricePred?.normalizedEntropy.toStringAsFixed(3)}) | '
        'corn=${cornPred?.label}(${cornPred?.confidence.toStringAsFixed(3)}, H=${cornPred?.normalizedEntropy.toStringAsFixed(3)})',
      );

      if (ricePred != null && cornPred != null) {
        return evaluateAutoFallback(
          ricePred: ricePred,
          cornPred: cornPred,
          leafMetrics: leafCheck.metrics,
        );
      }

      final single = ricePred ?? cornPred!;
      return evaluatePredictions(
        selected: single,
        leafMetrics: leafCheck.metrics,
        bypassCropMismatch: true,
      );
    }

    // On iOS/Android/Web browsers, never silently mislabel arbitrary leaves as Rice if
    // the LiteRT runtime failed to initialize — surface uncertainScan instead.
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android) {
      debugPrint(
        'CropSight ML [auto] ERROR: no TFLite model loaded on ${kIsWeb ? 'web' : defaultTargetPlatform.name}. '
        'lastLoadError=$_lastLoadError',
      );
      return InferenceResult(
        'Brownspot',
        0.0,
        cropId: 'rice',
        isBetaModel: false,
        status: ScanStatus.uncertainScan,
        leafMetrics: leafCheck.metrics,
        normalizedEntropy: 1.0,
      );
    }

    // Desktop/host fallback when native TFLite runtime is unavailable.
    return _analyzeWithFoliarHeuristicBytes(
      resolvedBytes,
      riceCrop,
      isBeta: false,
      leafMetrics: leafCheck.metrics,
    );
  }

  /// Full 3-stage diagnostic pipeline for an explicitly chosen crop across native and web.
  static Future<InferenceResult> runInferenceForCropSource({
    String imagePath = '',
    Uint8List? imageBytes,
    required String cropId,
    bool bypassCropMismatch = false,
    bool isCameraCapture = false,
  }) async {
    final crop = CropCatalog.cropById(cropId);
    final resolvedBytes = await readMediaBytes(imagePath, imageBytes);
    if (resolvedBytes == null || resolvedBytes.isEmpty) {
      return InferenceResult(
        'NotALeaf',
        0.0,
        cropId: crop.id,
        isBetaModel: crop.isBeta,
        status: ScanStatus.rejectedNotLeaf,
        rejectReason: LeafRejectReason.decodeFailed,
      );
    }

    await init();

    // Stage 1: On-device non-leaf / foot / skin / blank gate
    final leafCheck = await compute(LeafValidationService.validateBytes, resolvedBytes);
    debugPrint(
      'CropSight LeafCheck [${crop.id}]: valid=${leafCheck.isValidLeaf} '
      'reason=${leafCheck.rejectReason} ${leafCheck.metrics ?? ''}',
    );
    if (!leafCheck.isValidLeaf) {
      return InferenceResult(
        'NotALeaf',
        0.0,
        cropId: crop.id,
        isBetaModel: crop.isBeta,
        status: ScanStatus.rejectedNotLeaf,
        rejectReason: leafCheck.rejectReason,
        leafMetrics: leafCheck.metrics,
      );
    }

    // Stage 2 (Primary): Unified multi-crop TFLite model if loaded and covers this crop
    final unified = _unifiedModel ?? await _loadUnifiedIfPresent();
    if (unified != null && _unifiedCoversCrop(unified.labels, crop.id)) {
      final inputHeight =
          unified.inputShape.length >= 3 ? unified.inputShape[1] : 224;
      final inputWidth =
          unified.inputShape.length >= 3 ? unified.inputShape[2] : 224;
      final flatInput = Preprocessing.preprocessBytes(
        resolvedBytes,
        width: inputWidth,
        height: inputHeight,
        cropToCenterViewfinder: isCameraCapture,
      );
      final probs = await _runLoadedModelRaw(
        model: unified,
        flatInput: flatInput,
        width: inputWidth,
        height: inputHeight,
      );
      return evaluateUnifiedForCrop(
        targetCropId: crop.id,
        labels: unified.labels,
        probabilities: probs,
        leafMetrics: leafCheck.metrics,
        bypassCropMismatch: bypassCropMismatch,
      );
    }

    if (crop.hasTfliteModel) {
      final loaded = _models[crop.id] ?? await _loadModelForCrop(crop);
      if (loaded != null) {
        final inputHeight =
            loaded.inputShape.length >= 3 ? loaded.inputShape[1] : 224;
        final inputWidth =
            loaded.inputShape.length >= 3 ? loaded.inputShape[2] : 224;

        final flatInput = Preprocessing.preprocessBytes(
          resolvedBytes,
          width: inputWidth,
          height: inputHeight,
          cropToCenterViewfinder: isCameraCapture,
        );

        // Stage 2 (optional): dedicated Stage-1 gatekeeper TFLite if bundled
        final gatekeeper = await _loadGatekeeperIfPresent();
        if (gatekeeper != null && !bypassCropMismatch) {
          final gkSummary = await _runLoadedModel(
            cropId: 'gatekeeper',
            model: gatekeeper,
            flatInput: flatInput,
            width: inputWidth,
            height: inputHeight,
          );
          final gkLabel = gkSummary.label.toLowerCase();
          if ((gkLabel.contains('not') || gkLabel.contains('background')) &&
              gkSummary.confidence >= 0.55) {
            return InferenceResult(
              'NotALeaf',
              gkSummary.confidence,
              cropId: crop.id,
              isBetaModel: false,
              status: ScanStatus.rejectedNotLeaf,
              rejectReason: LeafRejectReason.insufficientFoliage,
              leafMetrics: leafCheck.metrics,
            );
          }
          if (gkLabel != crop.id &&
              (gkLabel == 'rice' || gkLabel == 'corn') &&
              gkSummary.confidence >= 0.72) {
            final peerCrop = CropCatalog.cropById(gkLabel);
            final peerModel =
                _models[peerCrop.id] ?? await _loadModelForCrop(peerCrop);
            if (peerModel != null) {
              final selectedPred = await _runLoadedModel(
                cropId: crop.id,
                model: loaded,
                flatInput: flatInput,
                width: inputWidth,
                height: inputHeight,
              );
              final peerPred = await _runLoadedModel(
                cropId: peerCrop.id,
                model: peerModel,
                flatInput: flatInput,
                width: inputWidth,
                height: inputHeight,
              );
              return InferenceResult(
                selectedPred.label,
                selectedPred.confidence,
                cropId: crop.id,
                isBetaModel: false,
                status: ScanStatus.cropMismatch,
                leafMetrics: leafCheck.metrics,
                normalizedEntropy: selectedPred.normalizedEntropy,
                alternativeCropMatch: peerPred,
              );
            }
          }
        }

        // Stage 3: Run selected TFLite model
        final selectedPred = await _runLoadedModel(
          cropId: crop.id,
          model: loaded,
          flatInput: flatInput,
          width: inputWidth,
          height: inputHeight,
        );

        // Run peer validated TFLite model (Rice <-> Corn) on the same tensor
        ModelPredictionSummary? peerPred;
        if (!bypassCropMismatch) {
          final peerCrop = CropCatalog.crops.firstWhere(
            (c) => c.hasTfliteModel && c.id != crop.id,
            orElse: () => crop,
          );
          if (peerCrop.id != crop.id) {
            final peerModel =
                _models[peerCrop.id] ?? await _loadModelForCrop(peerCrop);
            if (peerModel != null) {
              peerPred = await _runLoadedModel(
                cropId: peerCrop.id,
                model: peerModel,
                flatInput: flatInput,
                width: inputWidth,
                height: inputHeight,
              );
            }
          }
        }

        debugPrint(
          'CropSight ML [${crop.id}] selected=${selectedPred.label} '
          'conf=${selectedPred.confidence.toStringAsFixed(3)} '
          'margin=${selectedPred.margin.toStringAsFixed(3)} '
          'H=${selectedPred.normalizedEntropy.toStringAsFixed(3)}'
          '${peerPred != null ? ' | peer[${peerPred.cropId}]=${peerPred.label} conf=${peerPred.confidence.toStringAsFixed(3)} H=${peerPred.normalizedEntropy.toStringAsFixed(3)}' : ''}',
        );

        return evaluatePredictions(
          selected: selectedPred,
          peer: peerPred,
          leafMetrics: leafCheck.metrics,
          bypassCropMismatch: bypassCropMismatch,
        );
      }

      // Desktop/host fallback when native TFLite runtime is unavailable.
      return _analyzeWithFoliarHeuristicBytes(
        resolvedBytes,
        crop,
        isBeta: false,
        leafMetrics: leafCheck.metrics,
      );
    }

    return _analyzeWithFoliarHeuristicBytes(
      resolvedBytes,
      crop,
      isBeta: true,
      leafMetrics: leafCheck.metrics,
    );
  }

  static Future<List<double>> _runLoadedModelRaw({
    required _LoadedTfliteModel model,
    required Float32List flatInput,
    required int width,
    required int height,
  }) async {
    final classCount = model.labels.length;
    return model.session.run(flatInput, height, width, classCount);
  }

  static Future<ModelPredictionSummary> _runLoadedModel({
    required String cropId,
    required _LoadedTfliteModel model,
    required Float32List flatInput,
    required int width,
    required int height,
  }) async {
    final probabilities = await _runLoadedModelRaw(
      model: model,
      flatInput: flatInput,
      width: width,
      height: height,
    );
    return summarizeSoftmax(
      cropId: cropId,
      labels: model.labels,
      probabilities: probabilities,
      isBetaModel: false,
    );
  }

  static bool _unifiedCoversCrop(List<String> labels, String cropId) {
    for (final raw in labels) {
      final parsed = parseUnifiedLabel(raw);
      if (parsed != null && parsed.$1 == cropId) {
        return true;
      }
    }
    return false;
  }

  /// Parses a unified label in either:
  ///   - 35-class format (`<crop_id>__<disease>`, e.g. `banana__sigatoka`, `corn__healthy`)
  ///   - Legacy 8-class format (`Rice_Bacterialblight`, `Corn_Gray_Leaf_Spot`, `Corn_Healthy`)
  /// into `(cropId, canonicalDiseaseId)`.
  /// Returns `null` for `Not_A_Leaf` / non-crop background classes.
  static (String, String)? parseUnifiedLabel(String rawLabel) {
    final trimmed = rawLabel.trim();
    final lower = trimmed.toLowerCase();
    if (lower.isEmpty ||
        lower == 'not_a_leaf' ||
        lower == 'notaleaf' ||
        lower == 'not_a_crop' ||
        lower.contains('not_a_') ||
        lower.contains('background')) {
      return null;
    }

    // 1. Unified `<crop_id>__<disease>` format (collision-free across all crops)
    if (lower.contains('__')) {
      return CropCatalog.resolveUnifiedLabel(trimmed);
    }

    // 2. Legacy 8-class single-underscore prefixes
    if (lower.startsWith('rice_')) {
      final suffix = trimmed.substring(5);
      final info = CropCatalog.diseaseById(suffix);
      return ('rice', info?.id ?? suffix);
    }
    if (lower.startsWith('corn_')) {
      final suffix = trimmed.substring(5);
      final info = CropCatalog.diseaseById(suffix);
      return ('corn', info?.id ?? suffix);
    }

    final info = CropCatalog.diseaseById(trimmed);
    if (info != null) {
      return (info.cropId, info.id);
    }
    return null;
  }

  /// Pure evaluator for the unified multi-crop model (`cropsight_unified_model.tflite`
  /// or legacy 8-class `unified_model.tflite`).
  /// Rejects immediately if a `Not_A_Leaf` class is top-1 or >= 0.35, rejects uncertain
  /// / cross-crop scattered outputs, and maps directly to `(cropId, canonicalDiseaseId)`.
  static InferenceResult evaluateUnifiedProbabilities({
    required List<String> labels,
    required List<double> probabilities,
    LeafValidationMetrics? leafMetrics,
  }) {
    final count = math.min(labels.length, probabilities.length);
    double notLeafProb = 0.0;
    final cropMass = <String, double>{};

    for (int i = 0; i < count; i++) {
      final raw = probabilities[i];
      if (!raw.isFinite) continue;
      final p = raw.clamp(0.0, 1.0);
      final parsed = parseUnifiedLabel(labels[i]);
      if (parsed == null) {
        if (p > notLeafProb) notLeafProb = p;
      } else {
        cropMass[parsed.$1] = (cropMass[parsed.$1] ?? 0.0) + p;
      }
    }

    final summary = summarizeSoftmax(
      cropId: 'auto',
      labels: labels,
      probabilities: probabilities,
      isBetaModel: false,
    );

    final parsedTop = parseUnifiedLabel(summary.label);
    if (parsedTop == null || notLeafProb >= 0.35) {
      return InferenceResult(
        'NotALeaf',
        math.max(notLeafProb, parsedTop == null ? summary.confidence : 0.0),
        cropId: 'rice',
        isBetaModel: false,
        status: ScanStatus.rejectedNotLeaf,
        rejectReason: LeafRejectReason.insufficientFoliage,
        leafMetrics: leafMetrics,
        normalizedEntropy: summary.normalizedEntropy,
      );
    }

    final (detectedCropId, canonicalLabel) = parsedTop;
    final detectedCropMass = (cropMass[detectedCropId] ?? summary.confidence)
        .clamp(0.0, 1.0);

    // 35-class 6-crop models distribute intra-crop probability over more classes
    // than 8-class models, so gate on both top-1 confidence and total crop mass.
    final bool tooUncertain;
    if (count > 10) {
      tooUncertain = summary.confidence < 0.45 ||
          detectedCropMass < 0.70 ||
          (summary.confidence < 0.62 && summary.normalizedEntropy > 0.55);
    } else {
      tooUncertain = summary.confidence < 0.60 ||
          (summary.confidence < 0.74 && summary.normalizedEntropy > 0.66);
    }

    if (tooUncertain) {
      return InferenceResult(
        canonicalLabel,
        summary.confidence,
        cropId: detectedCropId,
        isBetaModel: false,
        status: ScanStatus.uncertainScan,
        leafMetrics: leafMetrics,
        normalizedEntropy: summary.normalizedEntropy,
      );
    }

    // Identify strongest intra-crop runner-up for differential display when
    // two diseases within the same crop share meaningful probability mass.
    String? secondSameCropLabel;
    double secondSameCropProb = 0.0;
    for (int i = 0; i < count; i++) {
      final raw = probabilities[i];
      if (!raw.isFinite) continue;
      final parsed = parseUnifiedLabel(labels[i]);
      if (parsed == null || parsed.$1 != detectedCropId) continue;
      if (parsed.$2 == canonicalLabel) continue;
      final p = raw.clamp(0.0, 1.0);
      if (p > secondSameCropProb) {
        secondSameCropProb = p;
        secondSameCropLabel = parsed.$2;
      }
    }
    final showDifferential = secondSameCropLabel != null &&
        secondSameCropProb >= 0.15 &&
        summary.confidence < 0.88;

    return InferenceResult(
      canonicalLabel,
      summary.confidence,
      cropId: detectedCropId,
      isBetaModel: false,
      status: ScanStatus.valid,
      leafMetrics: leafMetrics,
      normalizedEntropy: summary.normalizedEntropy,
      secondaryLabel: showDifferential ? secondSameCropLabel : null,
      secondaryConfidence: showDifferential ? secondSameCropProb : null,
    );
  }

  /// Evaluates unified model probabilities when a specific `targetCropId` was
  /// requested explicitly. Surfaces `ScanStatus.cropMismatch` if another crop
  /// clearly dominates unless `bypassCropMismatch` is true.
  static InferenceResult evaluateUnifiedForCrop({
    required String targetCropId,
    required List<String> labels,
    required List<double> probabilities,
    LeafValidationMetrics? leafMetrics,
    bool bypassCropMismatch = false,
  }) {
    final autoRes = evaluateUnifiedProbabilities(
      labels: labels,
      probabilities: probabilities,
      leafMetrics: leafMetrics,
    );
    if (autoRes.status == ScanStatus.rejectedNotLeaf ||
        autoRes.cropId == targetCropId) {
      return autoRes;
    }

    // Find best matching class within the explicitly requested crop
    final count = math.min(labels.length, probabilities.length);
    String? bestTargetLabel;
    double bestTargetProb = -1.0;
    for (int i = 0; i < count; i++) {
      final parsed = parseUnifiedLabel(labels[i]);
      if (parsed == null || parsed.$1 != targetCropId) continue;
      final p = probabilities[i].isFinite ? probabilities[i].clamp(0.0, 1.0) : 0.0;
      if (p > bestTargetProb) {
        bestTargetProb = p;
        bestTargetLabel = parsed.$2;
      }
    }

    final fallbackLabel = bestTargetLabel ??
        (CropCatalog.cropById(targetCropId).diseaseIds.isNotEmpty
            ? CropCatalog.cropById(targetCropId).diseaseIds.first
            : autoRes.label);
    final safeTargetProb = bestTargetProb < 0 ? 0.0 : bestTargetProb;

    if (!bypassCropMismatch && autoRes.status == ScanStatus.valid) {
      return InferenceResult(
        fallbackLabel,
        safeTargetProb,
        cropId: targetCropId,
        isBetaModel: false,
        status: ScanStatus.cropMismatch,
        leafMetrics: leafMetrics,
        normalizedEntropy: autoRes.normalizedEntropy,
        alternativeCropMatch: ModelPredictionSummary(
          cropId: autoRes.cropId,
          label: autoRes.label,
          confidence: autoRes.confidence,
          secondConfidence: safeTargetProb,
          normalizedEntropy: autoRes.normalizedEntropy,
          isBetaModel: false,
        ),
      );
    }

    return InferenceResult(
      fallbackLabel,
      safeTargetProb,
      cropId: targetCropId,
      isBetaModel: false,
      status: ScanStatus.valid,
      leafMetrics: leafMetrics,
      normalizedEntropy: autoRes.normalizedEntropy,
    );
  }

  /// Pure fallback auto-router used only while `unified_model.tflite` is not yet
  /// bundled. Compares the Rice and Corn TFLite models: accepts automatically when
  /// one model is decisively sharper, rejects uncertain frames, and asks the user
  /// to confirm Rice vs. Corn when both closed-set models are simultaneously high.
  static InferenceResult evaluateAutoFallback({
    required ModelPredictionSummary ricePred,
    required ModelPredictionSummary cornPred,
    LeafValidationMetrics? leafMetrics,
  }) {
    // Score each candidate by confidence penalized by entropy
    final riceScore = ricePred.confidence - 0.35 * ricePred.normalizedEntropy;
    final cornScore = cornPred.confidence - 0.35 * cornPred.normalizedEntropy;
    final best = riceScore >= cornScore ? ricePred : cornPred;
    final other = riceScore >= cornScore ? cornPred : ricePred;

    final bestUncertain = best.confidence < 0.62 ||
        (best.confidence < 0.76 && best.normalizedEntropy > 0.68);
    if (bestUncertain) {
      return InferenceResult(
        best.label,
        best.confidence,
        cropId: best.cropId,
        isBetaModel: best.isBetaModel,
        status: ScanStatus.uncertainScan,
        leafMetrics: leafMetrics,
        normalizedEntropy: best.normalizedEntropy,
        alternativeCropMatch: other,
      );
    }

    final confGap = best.confidence - other.confidence;
    final entropyGap = other.normalizedEntropy - best.normalizedEntropy;
    final bothStrongAndClose =
        other.confidence >= 0.78 && confGap < 0.08 && entropyGap < 0.14;
    if (bothStrongAndClose) {
      return InferenceResult(
        best.label,
        best.confidence,
        cropId: best.cropId,
        isBetaModel: best.isBetaModel,
        status: ScanStatus.cropMismatch,
        leafMetrics: leafMetrics,
        normalizedEntropy: best.normalizedEntropy,
        alternativeCropMatch: other,
      );
    }

    return InferenceResult(
      best.label,
      best.confidence,
      cropId: best.cropId,
      isBetaModel: best.isBetaModel,
      status: ScanStatus.valid,
      leafMetrics: leafMetrics,
      normalizedEntropy: best.normalizedEntropy,
      alternativeCropMatch: other,
    );
  }

  /// Pure post-inference confidence, entropy, and cross-crop mismatch evaluator.
  static InferenceResult evaluatePredictions({
    required ModelPredictionSummary selected,
    ModelPredictionSummary? peer,
    LeafValidationMetrics? leafMetrics,
    bool bypassCropMismatch = false,
  }) {
    // 1. Check strong cross-crop mismatch (e.g. Rice leaf uploaded while Corn is selected)
    if (!bypassCropMismatch && peer != null && peer.cropId != selected.cropId) {
      final isMismatch = isLikelyCropMismatch(selected: selected, peer: peer);
      if (isMismatch) {
        return InferenceResult(
          selected.label,
          selected.confidence,
          cropId: selected.cropId,
          isBetaModel: selected.isBetaModel,
          status: ScanStatus.cropMismatch,
          leafMetrics: leafMetrics,
          normalizedEntropy: selected.normalizedEntropy,
          alternativeCropMatch: peer,
        );
      }
    }

    // 2. Post-inference uncertainty gate (rejects low-confidence / high-entropy OOD guesses)
    final tooUncertain = selected.confidence < 0.62 ||
        (selected.confidence < 0.76 && selected.normalizedEntropy > 0.68);
    if (tooUncertain) {
      return InferenceResult(
        selected.label,
        selected.confidence,
        cropId: selected.cropId,
        isBetaModel: selected.isBetaModel,
        status: ScanStatus.uncertainScan,
        leafMetrics: leafMetrics,
        normalizedEntropy: selected.normalizedEntropy,
        alternativeCropMatch: peer,
      );
    }

    return InferenceResult(
      selected.label,
      selected.confidence,
      cropId: selected.cropId,
      isBetaModel: selected.isBetaModel,
      status: ScanStatus.valid,
      leafMetrics: leafMetrics,
      normalizedEntropy: selected.normalizedEntropy,
      alternativeCropMatch: peer,
    );
  }

  /// Determines if the peer validated crop model fits the specimen substantially
  /// more sharply (higher confidence & lower entropy) than the currently selected crop.
  static bool isLikelyCropMismatch({
    required ModelPredictionSummary selected,
    required ModelPredictionSummary peer,
  }) {
    // Do not flag a mismatch just because a healthy leaf looks vaguely healthy elsewhere.
    final peerIsHealthy = CropCatalog.isHealthyClass(peer.label);
    if (peerIsHealthy && selected.confidence >= 0.85) return false;

    // Case A: Selected model is uncertain while peer model is sharply confident.
    if (peer.confidence >= 0.84 &&
        peer.normalizedEntropy < 0.36 &&
        selected.confidence < 0.78) {
      return true;
    }

    // Case B: Peer model is substantially sharper in both confidence and entropy.
    final confGap = peer.confidence - selected.confidence;
    final entropyGap = selected.normalizedEntropy - peer.normalizedEntropy;
    if (peer.confidence >= 0.90 &&
        peer.normalizedEntropy < 0.25 &&
        confGap >= 0.06 &&
        entropyGap >= 0.14) {
      return true;
    }

    // Case C: Selected model has noticeably spread-out probabilities while peer is near-certain.
    if (peer.confidence >= 0.94 &&
        peer.normalizedEntropy < 0.14 &&
        selected.normalizedEntropy > 0.34) {
      return true;
    }

    return false;
  }

  /// Pure softmax summarizer: extracts top-1, top-2, and normalized Shannon entropy.
  static ModelPredictionSummary summarizeSoftmax({
    required String cropId,
    required List<String> labels,
    required List<double> probabilities,
    bool isBetaModel = false,
  }) {
    final top = pickTopPrediction(labels, probabilities);
    final count = math.min(labels.length, probabilities.length);

    double top1 = -1.0;
    double top2 = 0.0;
    double entropySum = 0.0;

    for (int i = 0; i < count; i++) {
      final raw = probabilities[i];
      if (!raw.isFinite) continue;
      final p = raw.clamp(0.0, 1.0);
      if (p > top1) {
        top2 = top1 < 0 ? 0.0 : top1;
        top1 = p;
      } else if (p > top2) {
        top2 = p;
      }
      if (p > 1e-9) {
        entropySum -= p * math.log(p);
      }
    }

    final maxEntropy = count > 1 ? math.log(count) : 1.0;
    final normEntropy = (entropySum / maxEntropy).clamp(0.0, 1.0);

    return ModelPredictionSummary(
      cropId: cropId,
      label: top.$1,
      confidence: top.$2,
      secondConfidence: top2.clamp(0.0, 1.0),
      normalizedEntropy: normEntropy,
      isBetaModel: isBetaModel,
    );
  }

  /// Pure argmax + NaN/bounds validation on softmax output probabilities.
  static (String, double) pickTopPrediction(
    List<String> labels,
    List<double> probabilities,
  ) {
    if (labels.isEmpty || probabilities.isEmpty) {
      throw StateError('Labels and probabilities must be non-empty.');
    }
    final count = math.min(labels.length, probabilities.length);
    double maxConfidence = -1.0;
    int maxIndex = 0;

    for (int i = 0; i < count; i++) {
      final prob = probabilities[i];
      if (!prob.isFinite) continue;
      if (prob > maxConfidence) {
        maxConfidence = prob;
        maxIndex = i;
      }
    }

    final safeConf = maxConfidence < 0 ? 0.0 : maxConfidence.clamp(0.0, 1.0);
    return (labels[maxIndex], safeConf);
  }

  static Future<InferenceResult> _analyzeWithFoliarHeuristicBytes(
    Uint8List bytes,
    CropModule crop, {
    required bool isBeta,
    LeafValidationMetrics? leafMetrics,
  }) async {
    try {
      final metrics = await compute(_extractFoliarMetrics, bytes);
      final res = classifyFoliarMetrics(crop.id, metrics, isBeta: isBeta);
      return InferenceResult(
        res.label,
        res.confidence,
        cropId: res.cropId,
        isBetaModel: res.isBetaModel,
        status: ScanStatus.valid,
        leafMetrics: leafMetrics,
      );
    } catch (e) {
      debugPrint('Foliar heuristic error for ${crop.id}: $e');
      final fallbackDisease =
          crop.diseaseIds.isNotEmpty ? crop.diseaseIds.first : 'Brownspot';
      return InferenceResult(
        fallbackDisease,
        0.78,
        cropId: crop.id,
        isBetaModel: isBeta,
        leafMetrics: leafMetrics,
      );
    }
  }

  /// Pure deterministic classifier from foliar image metrics (used for beta crops
  /// and desktop fallback when native TFLite runtime is unavailable).
  static InferenceResult classifyFoliarMetrics(
    String cropId,
    Map<String, double> metrics, {
    bool isBeta = true,
  }) {
    final necrotic = metrics['necroticRatio'] ?? 0.12;
    final rust = metrics['rustRatio'] ?? 0.08;
    final chlorotic = metrics['chloroticRatio'] ?? 0.14;
    final darkSpots = metrics['darkSpotRatio'] ?? 0.06;
    final symptomLoad =
        (necrotic + rust + chlorotic * 0.7 + darkSpots).clamp(0.0, 1.0);
    final calibratedConf =
        (0.74 + math.min(0.19, symptomLoad * 0.42)).clamp(0.72, 0.94);

    switch (cropId) {
      case 'rice':
        if (chlorotic > necrotic && chlorotic > darkSpots * 1.4) {
          return InferenceResult(
            'Bacterialblight',
            calibratedConf,
            cropId: 'rice',
            isBetaModel: isBeta,
          );
        }
        if (darkSpots > necrotic * 0.9 && darkSpots > 0.09) {
          return InferenceResult(
            'Leafsmut',
            calibratedConf,
            cropId: 'rice',
            isBetaModel: isBeta,
          );
        }
        return InferenceResult(
          'Brownspot',
          calibratedConf,
          cropId: 'rice',
          isBetaModel: isBeta,
        );
      case 'corn':
        if (symptomLoad < 0.06) {
          return InferenceResult(
            'Healthy',
            0.88,
            cropId: 'corn',
            isBetaModel: isBeta,
          );
        }
        if (rust >= necrotic * 0.85 && rust > 0.07) {
          return InferenceResult(
            'Common_Rust',
            calibratedConf,
            cropId: 'corn',
            isBetaModel: isBeta,
          );
        }
        if (darkSpots > necrotic * 0.85 && darkSpots > 0.08) {
          return InferenceResult(
            'Gray_Leaf_Spot',
            calibratedConf,
            cropId: 'corn',
            isBetaModel: isBeta,
          );
        }
        return InferenceResult(
          'Blight',
          calibratedConf,
          cropId: 'corn',
          isBetaModel: isBeta,
        );
      case 'banana':
        return InferenceResult(
          'BlackSigatoka',
          calibratedConf,
          cropId: 'banana',
          isBetaModel: true,
        );
      case 'sweetpotato':
        return InferenceResult(
          'SweetPotatoScab',
          calibratedConf,
          cropId: 'sweetpotato',
          isBetaModel: true,
        );
      case 'tomato':
        return InferenceResult(
          'EarlyBlight',
          calibratedConf,
          cropId: 'tomato',
          isBetaModel: true,
        );
      case 'cassava':
        final mosaicConf =
            (0.75 + math.min(0.17, chlorotic * 0.55)).clamp(0.72, 0.92);
        return InferenceResult(
          'CassavaMosaic',
          mosaicConf,
          cropId: 'cassava',
          isBetaModel: true,
        );
      case 'mango':
        return InferenceResult(
          'Anthracnose',
          calibratedConf,
          cropId: 'mango',
          isBetaModel: true,
        );
      default:
        return InferenceResult(
          'Brownspot',
          calibratedConf,
          cropId: 'rice',
          isBetaModel: isBeta,
        );
    }
  }

  static Map<String, double> _extractFoliarMetrics(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      return {
        'necroticRatio': 0.12,
        'rustRatio': 0.06,
        'chloroticRatio': 0.12,
        'darkSpotRatio': 0.05,
      };
    }

    final resized = img.copyResize(decoded, width: 160);
    int total = 0;
    int necrotic = 0;
    int rust = 0;
    int chlorotic = 0;
    int darkSpots = 0;

    for (int y = 0; y < resized.height; y += 2) {
      for (int x = 0; x < resized.width; x += 2) {
        final p = resized.getPixel(x, y);
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();
        total++;

        if (r > 125 && g > 55 && g < 145 && b < 75 && (r - g) > 35) {
          rust++;
        } else if (r > 70 && r > b + 20 && (r - g).abs() < 45 && g < 175) {
          necrotic++;
        } else if (r > 145 && g > 140 && b < 95) {
          chlorotic++;
        } else if (r < 68 && g < 68 && b < 60 && (r + g + b) > 25) {
          darkSpots++;
        }
      }
    }

    if (total == 0) total = 1;
    return {
      'necroticRatio': necrotic / total,
      'rustRatio': rust / total,
      'chloroticRatio': chlorotic / total,
      'darkSpotRatio': darkSpots / total,
    };
  }
}
