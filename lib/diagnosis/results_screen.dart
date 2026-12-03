import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../localization/language_provider.dart';
import '../models/crop_catalog.dart';
import '../providers/crop_provider.dart';
import '../storage/diagnosis_record.dart';
import '../storage/local_storage_service.dart';
import '../sync/geospatial_service.dart';
import '../sync/llm_service.dart';
import '../sync/weather_service.dart';
import '../ui/pdf_preview_screen.dart';
import '../ui/theme/cropsight_theme.dart';
import '../ui/tutorial_overlay.dart';
import '../ui/widgets/agronomist_chat_sheet.dart';
import '../ui/widgets/cs_components.dart';
import '../ui/widgets/diagnosis_view.dart';
import '../utils/platform_media.dart';
import 'inference_service.dart';
import 'leaf_validation_service.dart';
import 'severity_service.dart';

class ResultsScreen extends StatefulWidget {
  final String imagePath;
  final Uint8List? imageBytes;
  final String? cropId;
  final bool isCameraCapture;

  const ResultsScreen({
    super.key,
    this.imagePath = '',
    this.imageBytes,
    this.cropId,
    this.isCameraCapture = false,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  InferenceResult? _result;
  String? _treatmentText;
  Map<String, dynamic>? _weatherData;
  SeverityResult? _severity;
  List<Map<String, dynamic>>? _nearbySources;
  String? _aiSummary;
  String? _forensicNarrative;
  Position? _position;

  bool _isAnalyzing = true;
  bool _isLoadingWeather = true;
  bool _isLoadingSeverity = true;
  bool _isLoadingSources = true;
  bool _isLoadingSummary = true;
  bool _isLoadingForensic = true;
  bool _isSaving = false;

  final String _draftId = const Uuid().v4();
  final DateTime _capturedAt = DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _analyzeImage(widget.cropId);
  }

  Future<void> _analyzeImage(
    String? targetCropId, {
    bool bypassCropMismatch = false,
  }) async {
    try {
      final result = targetCropId == null
          ? await InferenceService.runAutoInferenceSource(
              imagePath: widget.imagePath,
              imageBytes: widget.imageBytes,
              isCameraCapture: widget.isCameraCapture,
            )
          : await InferenceService.runInferenceForCropSource(
              imagePath: widget.imagePath,
              imageBytes: widget.imageBytes,
              cropId: targetCropId,
              bypassCropMismatch: bypassCropMismatch,
              isCameraCapture: widget.isCameraCapture,
            );

      // Stop before weather/Overpass/LLM if non-leaf, uncertain, or crop mismatch.
      if (result.isRejected || result.hasCropMismatch) {
        if (mounted) {
          setState(() {
            _result = result;
            _isAnalyzing = false;
            _isLoadingWeather = false;
            _isLoadingSeverity = false;
            _isLoadingSources = false;
            _isLoadingSummary = false;
            _isLoadingForensic = false;
          });
        }
        return;
      }

      await _acceptAndLoadDetails(result);
    } catch (e, st) {
      debugPrint('Analysis error: $e');
      if (kIsWeb) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: e,
            stack: st,
            library: 'CropSight ResultsScreen',
            context: ErrorDescription('running inference on web'),
          ),
        );
      }
      if (mounted) {
        setState(() {
          _result = InferenceResult(
            'NotALeaf',
            0.0,
            cropId: targetCropId ?? 'rice',
            status: ScanStatus.uncertainScan,
            rejectReason: LeafRejectReason.decodeFailed,
          );
          _isAnalyzing = false;
          _isLoadingWeather = false;
          _isLoadingSeverity = false;
          _isLoadingSources = false;
          _isLoadingSummary = false;
          _isLoadingForensic = false;
        });
      }
    }
  }

  Future<void> _acceptAndLoadDetails(InferenceResult accepted) async {
    if (mounted) {
      await Provider.of<CropProvider>(context, listen: false)
          .setCrop(accepted.cropId);
    }
    String? loadedTreatment;
    try {
      final jsonString = await rootBundle
          .loadString('assets/treatments/treatment_lookup.json');
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final entry = data[accepted.label] as Map<String, dynamic>?;
      loadedTreatment = entry?['treatment'] as String?;
    } catch (e) {
      debugPrint('Treatment load error: $e');
    }
    loadedTreatment ??= CropCatalog.diseaseById(accepted.label)?.defaultTreatment;

    if (mounted) {
      setState(() {
        _result = InferenceResult(
          accepted.label,
          accepted.confidence,
          cropId: accepted.cropId,
          isBetaModel: accepted.isBetaModel,
          status: ScanStatus.valid,
          leafMetrics: accepted.leafMetrics,
          normalizedEntropy: accepted.normalizedEntropy,
          secondaryLabel: accepted.secondaryLabel,
          secondaryConfidence: accepted.secondaryConfidence,
        );
        _treatmentText = loadedTreatment;
        _isAnalyzing = false;
        _isLoadingWeather = true;
        _isLoadingSeverity = true;
        _isLoadingSources = true;
        _isLoadingSummary = true;
        _isLoadingForensic = true;
      });
    }

    await _fetchEnvironmentalData(_result!);
  }

  Future<void> _switchToSuggestedCrop(ModelPredictionSummary alt) async {
    final cropProvider = Provider.of<CropProvider>(context, listen: false);
    await cropProvider.setCrop(alt.cropId);
    final accepted = InferenceResult(
      alt.label,
      alt.confidence,
      cropId: alt.cropId,
      isBetaModel: alt.isBetaModel,
      status: ScanStatus.valid,
      leafMetrics: _result?.leafMetrics,
      normalizedEntropy: alt.normalizedEntropy,
    );
    await _acceptAndLoadDetails(accepted);
  }

  Future<void> _continueWithSelectedCrop() async {
    final current = _result;
    if (current == null) return;
    final accepted = InferenceResult(
      current.label,
      current.confidence,
      cropId: current.cropId,
      isBetaModel: current.isBetaModel,
      status: ScanStatus.valid,
      leafMetrics: current.leafMetrics,
      normalizedEntropy: current.normalizedEntropy,
    );
    await _acceptAndLoadDetails(accepted);
  }

  Future<void> _fetchEnvironmentalData(InferenceResult result) async {
    _computeSeverity(result);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          _position = await Geolocator.getLastKnownPosition();
          _position ??= await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              timeLimit: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('GPS acquisition timeout/error: $e');
    }

    _position ??= Position(
      latitude: 15.6725,
      longitude: 120.8911,
      timestamp: DateTime.now(),
      accuracy: 100,
      altitude: 40,
      altitudeAccuracy: 10,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

    await Future.wait([
      _fetchWeather(),
      _fetchNearbySources(),
    ]);

    _computeSeverity(result);

    final lang = mounted
        ? Provider.of<LanguageProvider>(context, listen: false).language
        : 'en';

    await Future.wait([
      _fetchAISummary(result, language: lang),
      _fetchForensicNarrative(result, language: lang),
    ]);
  }

  Future<void> _fetchWeather() async {
    try {
      if (_position != null) {
        final data = await WeatherService()
            .fetchWeather(_position!.latitude, _position!.longitude);
        if (mounted) {
          setState(() {
            _weatherData = data;
            _isLoadingWeather = false;
          });
        }
      } else if (mounted) {
        setState(() => _isLoadingWeather = false);
      }
    } catch (e) {
      debugPrint('Weather error: $e');
      if (mounted) setState(() => _isLoadingWeather = false);
    }
  }

  Future<void> _fetchNearbySources() async {
    try {
      if (_position != null) {
        final sources = await GeospatialService()
            .fetchNearbySources(_position!.latitude, _position!.longitude);
        if (mounted) {
          setState(() {
            _nearbySources = sources;
            _isLoadingSources = false;
          });
        }
      } else if (mounted) {
        setState(() => _isLoadingSources = false);
      }
    } catch (e) {
      debugPrint('Geospatial error: $e');
      if (mounted) setState(() => _isLoadingSources = false);
    }
  }

  void _computeSeverity(InferenceResult result) {
    _severity = SeverityService.assess(
      diseaseClass: result.label,
      confidence: result.confidence,
      weatherData: _weatherData,
    );
    if (mounted) setState(() => _isLoadingSeverity = false);
  }

  Future<void> _fetchAISummary(
    InferenceResult result, {
    String language = 'en',
  }) async {
    try {
      final summary = await LLMService()
          .generateSummary(_buildCurrentRecord(), language: language);
      if (mounted) {
        setState(() {
          _aiSummary = summary;
          _isLoadingSummary = false;
        });
      }
    } catch (e) {
      debugPrint('AI summary error: $e');
      if (mounted) setState(() => _isLoadingSummary = false);
    }
  }

  Future<void> _fetchForensicNarrative(
    InferenceResult result, {
    String language = 'en',
  }) async {
    if (_severity == null) {
      if (mounted) setState(() => _isLoadingForensic = false);
      return;
    }
    try {
      final narrative = await LLMService().generateForensicNarrative(
        record: _buildCurrentRecord(),
        severity: _severity!,
        nearbySources: _nearbySources,
        language: language,
      );
      if (mounted) {
        setState(() {
          _forensicNarrative = narrative;
          _isLoadingForensic = false;
        });
      }
    } catch (e) {
      debugPrint('Forensic narrative error: $e');
      if (mounted) setState(() => _isLoadingForensic = false);
    }
  }

  DiagnosisRecord _buildCurrentRecord({Uint8List? persistedBytes}) {
    final res = _result!;
    return DiagnosisRecord(
      id: _draftId,
      timestamp: _capturedAt,
      imagePath: widget.imagePath,
      imageBytes: persistedBytes ?? widget.imageBytes,
      cropType: res.cropId,
      diseaseClass: res.label,
      confidence: res.confidence,
      latitude: _position?.latitude,
      longitude: _position?.longitude,
      weatherData: _weatherData,
      weatherStatus: _weatherData != null ? 'synced' : 'pending',
      summaryText: _aiSummary,
      summaryStatus: _aiSummary != null ? 'synced' : 'pending',
      severityData: _severity?.toMap(),
      nearbySources: _nearbySources,
      forensicNarrative: _forensicNarrative,
      treatmentText: _treatmentText,
      isBetaModel: res.isBetaModel,
    );
  }

  static Uint8List _compactForWebStorage(Uint8List rawBytes) {
    if (rawBytes.lengthInBytes <= 220 * 1024) return rawBytes;
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return rawBytes;
    final oriented = img.bakeOrientation(decoded);
    final longSide = math.max(oriented.width, oriented.height);
    final scaled = longSide > 720
        ? img.copyResize(
            oriented,
            width: oriented.width >= oriented.height ? 720 : null,
            height: oriented.height > oriented.width ? 720 : null,
            interpolation: img.Interpolation.average,
          )
        : oriented;
    return Uint8List.fromList(img.encodeJpg(scaled, quality: 82));
  }

  Future<void> _saveRecord() async {
    if (!mounted || _isSaving || _result == null) return;
    setState(() => _isSaving = true);

    Uint8List? bytesToStore;
    if (kIsWeb &&
        !widget.imagePath.startsWith('asset:') &&
        widget.imageBytes != null) {
      try {
        bytesToStore = await compute(_compactForWebStorage, widget.imageBytes!);
      } catch (_) {
        bytesToStore = widget.imageBytes;
      }
    }

    final record = _buildCurrentRecord(
      persistedBytes: bytesToStore,
    )..imageBytes = (!kIsWeb && widget.imagePath.isNotEmpty)
        ? null
        : (widget.imagePath.startsWith('asset:') ? null : bytesToStore);
    if (!mounted) return;
    final storage = Provider.of<LocalStorageService>(context, listen: false);
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    await storage.saveRecord(record);

    if (mounted) {
      final msg = lang.t('saved_toast');
      Navigator.popUntil(context, (route) => route.isFirst);
      showCsToast(context, msg);
    }
  }

  String _rejectionDescription(LanguageProvider lang, InferenceResult res) {
    if (res.status == ScanStatus.uncertainScan) {
      final crop = CropCatalog.cropById(res.cropId).label(lang.isTagalog);
      final pct = (res.confidence * 100).toStringAsFixed(0);
      return lang.isTagalog
          ? 'Hindi tiyak ang AI sa larawang ito para sa $crop ($pct% lang ang katiyakan). Siguraduhing malinaw at malapit ang dahon ng $crop.'
          : 'The AI model could not confidently identify a $crop leaf disease here ($pct% confidence). Frame a single $crop leaf closely in daylight.';
    }
    switch (res.rejectReason) {
      case LeafRejectReason.skinOrBodyPart:
        return lang.t('reject_skin');
      case LeafRejectReason.tooDarkOrOverexposed:
        return lang.t('reject_lighting');
      case LeafRejectReason.lowDetailBlank:
        return lang.t('reject_blurry');
      case LeafRejectReason.insufficientFoliage:
      case LeafRejectReason.decodeFailed:
      case null:
        return lang.t('reject_no_foliage');
    }
  }

  Widget _buildRejectedScaffold(LanguageProvider lang, InferenceResult res) {
    final isUncertain = res.status == ScanStatus.uncertainScan;
    final badgeText =
        isUncertain ? lang.t('uncertain_badge') : lang.t('not_leaf_badge');
    final heading =
        isUncertain ? lang.t('uncertain_title') : lang.t('not_leaf_title');

    return Scaffold(
      backgroundColor: CropSightTheme.background,
      appBar: CsAppBar(title: lang.t('scan_check_title')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 220,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (mediaExists(widget.imagePath, widget.imageBytes))
                      buildMediaImage(
                        imagePath: widget.imagePath,
                        imageBytes: widget.imageBytes,
                        fit: BoxFit.cover,
                      )
                    else
                      Container(color: const Color(0xFF2B3A2C)),
                    Container(color: Colors.black.withValues(alpha: 0.25)),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isUncertain
                              ? const Color(0xFFE65100)
                              : CropSightTheme.danger,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isUncertain
                                  ? Icons.help_outline
                                  : Icons.block_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              badgeText,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isUncertain
                      ? const Color(0xFFFFCC80)
                      : const Color(0xFFEF9A9A),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/tutorial/step_03.png',
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          heading,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _rejectionDescription(lang, res),
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: CropSightTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: CropSightTheme.brandSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CropSightTheme.brandBorderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.t('scan_tips_title'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: CropSightTheme.brandDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lang.t('scan_tips_body'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: CropSightTheme.textBody,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: CropSightTheme.brand,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.camera_alt, size: 20),
                label: Text(
                  lang.t('retake_photo'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCropMismatchScaffold(
    LanguageProvider lang,
    InferenceResult res,
  ) {
    final isAutoMode = widget.cropId == null;
    final selectedCrop = CropCatalog.cropById(res.cropId);
    final alt = res.alternativeCropMatch!;
    final altCrop = CropCatalog.cropById(alt.cropId);
    final altName = altCrop.label(lang.isTagalog);
    final selName = selectedCrop.label(lang.isTagalog);
    final altDisease = lang.diseaseName(alt.label);
    final selDisease = lang.diseaseName(res.label);

    return Scaffold(
      backgroundColor: CropSightTheme.background,
      appBar: CsAppBar(
        title: isAutoMode
            ? lang.t('confirm_crop_title')
            : lang.t('crop_mismatch_title'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 210,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (mediaExists(widget.imagePath, widget.imageBytes))
                      buildMediaImage(
                        imagePath: widget.imagePath,
                        imageBytes: widget.imageBytes,
                        fit: BoxFit.cover,
                      )
                    else
                      Container(color: const Color(0xFF2B3A2C)),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE65100),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.swap_horiz_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isAutoMode
                                  ? lang.t('confirm_crop_badge')
                                  : lang.t('crop_mismatch_badge'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFCC80)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/tutorial/step_01.png',
                        width: 60,
                        height: 60,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isAutoMode
                              ? (lang.isTagalog
                                  ? 'Kumpirmahin kung $selName o $altName ito'
                                  : 'Confirm if this is $selName or $altName')
                              : (lang.isTagalog
                                  ? 'Mukhang dahon ng $altName ito, hindi $selName'
                                  : 'This looks like a $altName leaf, not $selName'),
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAutoMode
                        ? (lang.isTagalog
                            ? 'Magkalapit ang score ng $selName at $altName model para sa dahong ito. Piliin ang tamang pananim sa ibaba:'
                            : 'Both the $selName and $altName models scored closely on this leaf. Tap the actual crop below to view its diagnosis:')
                        : (lang.isTagalog
                            ? 'Mas malinaw na tumugma ang larawan sa $altName model kaysa sa napiling $selName model. Piliin sa ibaba kung paano magpapatuloy:'
                            : 'This specimen matched the $altName neural model much more strongly than the selected $selName module. Choose how to proceed:'),
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: CropSightTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Top candidate box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CropSightTheme.brandSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: CropSightTheme.brandBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isAutoMode ? selectedCrop.icon : altCrop.icon,
                          color: CropSightTheme.brand,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAutoMode
                                    ? '${selName.toUpperCase()} (${lang.t('stronger_match')})'
                                    : '${altName.toUpperCase()} (${lang.t('stronger_match')})',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                  color: CropSightTheme.brand,
                                ),
                              ),
                              Text(
                                isAutoMode
                                    ? '$selDisease • ${(res.confidence * 100).toStringAsFixed(1)}%'
                                    : '$altDisease • ${(alt.confidence * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: CropSightTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Secondary candidate box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CropSightTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: CropSightTheme.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isAutoMode ? altCrop.icon : selectedCrop.icon,
                          color: CropSightTheme.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAutoMode
                                    ? altName.toUpperCase()
                                    : '${selName.toUpperCase()} (${lang.t('selected_module')})',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                  color: CropSightTheme.textMuted,
                                ),
                              ),
                              Text(
                                isAutoMode
                                    ? '$altDisease • ${(alt.confidence * 100).toStringAsFixed(1)}%'
                                    : '$selDisease • ${(res.confidence * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: CropSightTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: isAutoMode
                    ? _continueWithSelectedCrop
                    : () => _switchToSuggestedCrop(alt),
                style: ElevatedButton.styleFrom(
                  backgroundColor: CropSightTheme.brand,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                icon: Icon(
                  isAutoMode ? Icons.check_circle_outline : Icons.swap_horiz_rounded,
                  size: 22,
                ),
                label: Text(
                  isAutoMode
                      ? (lang.isTagalog
                          ? 'Suriin bilang $selName'
                          : 'Analyze as $selName')
                      : (lang.isTagalog
                          ? 'Lumipat sa $altName at Suriin'
                          : 'Switch to $altName & Analyze'),
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: isAutoMode
                    ? () => _switchToSuggestedCrop(alt)
                    : _continueWithSelectedCrop,
                style: OutlinedButton.styleFrom(
                  foregroundColor: CropSightTheme.textBody,
                  side: const BorderSide(color: CropSightTheme.border),
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  isAutoMode
                      ? (lang.isTagalog
                          ? 'Suriin bilang $altName'
                          : 'Analyze as $altName')
                      : (lang.isTagalog
                          ? 'Ipagpatuloy bilang $selName pa rin'
                          : 'Keep $selName Result Anyway'),
                  style: const TextStyle(fontSize: 14.5),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                lang.t('retake_photo'),
                style: const TextStyle(color: CropSightTheme.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    if (_isAnalyzing || _result == null) {
      final scopeLabel = widget.cropId == null
          ? 'Auto-Detect'
          : CropCatalog.cropById(widget.cropId).label(lang.isTagalog);
      return Scaffold(
        backgroundColor: CropSightTheme.background,
        appBar: CsAppBar(title: lang.t('analyzing')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: CropSightTheme.brand),
              const SizedBox(height: 16),
              Text(
                '${lang.t('analyzing_leaf')} ($scopeLabel)…',
                style: const TextStyle(
                  fontSize: 14,
                  color: CropSightTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final res = _result!;
    if (res.isRejected) {
      return _buildRejectedScaffold(lang, res);
    }
    if (res.hasCropMismatch) {
      return _buildCropMismatchScaffold(lang, res);
    }

    TutorialGuide.showOnce(context, 'results', 5, 12);
    final record = _buildCurrentRecord();

    return Scaffold(
      backgroundColor: CropSightTheme.background,
      appBar: CsAppBar(
        title: lang.t('diagnosis_results'),
        trailing: CsIconButton(
          icon: Icons.picture_as_pdf,
          tooltip: lang.t('export_pdf'),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PdfPreviewScreen(record: record),
              ),
            );
          },
        ),
      ),
      body: DiagnosisView(
        record: record,
        mode: DiagnosisViewMode.result,
        treatmentText: _treatmentText,
        secondaryDiseaseClass: res.secondaryLabel,
        secondaryConfidence: res.secondaryConfidence,
        isLoadingWeather: _isLoadingWeather,
        isLoadingSeverity: _isLoadingSeverity,
        isLoadingSources: _isLoadingSources,
        isLoadingSummary: _isLoadingSummary,
        isLoadingForensic: _isLoadingForensic,
        isSaving: _isSaving,
        onSave: _saveRecord,
      ),
      floatingActionButton: AskAgronomistFab(
        fabKey: TutorialGuide.resultsAskFabKey,
        onPressed: () => AgronomistChatSheet.show(context, record),
      ),
    );
  }
}
