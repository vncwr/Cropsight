import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:cropsight/app.dart';
import 'package:cropsight/diagnosis/inference_service.dart';
import 'package:cropsight/diagnosis/leaf_validation_service.dart';
import 'package:cropsight/diagnosis/preprocessing.dart';
import 'package:cropsight/diagnosis/severity_service.dart';
import 'package:cropsight/localization/language_provider.dart';
import 'package:cropsight/models/crop_catalog.dart';
import 'package:cropsight/providers/crop_provider.dart';
import 'package:cropsight/storage/diagnosis_record.dart';
import 'package:cropsight/storage/local_storage_service.dart';
import 'package:cropsight/sync/llm_service.dart';
import 'package:cropsight/ui/dashboard_screen.dart';
import 'package:cropsight/ui/history_screen.dart';
import 'package:cropsight/ui/pdf_preview_screen.dart';
import 'package:cropsight/ui/settings_screen.dart';
import 'package:cropsight/ui/theme/cropsight_theme.dart';
import 'package:cropsight/ui/tutorial_overlay.dart';
import 'package:cropsight/ui/widgets/diagnosis_view.dart';

void main() {
  group('CropSight v2 catalog & Unified 6-Crop TFLite model logic', () {
    test('all 7 crops and 37 catalog classes (covering all 35 unified labels) map cleanly', () {
      expect(CropCatalog.crops.length, 7);
      expect(CropCatalog.diseases.length, 37);

      for (final validatedId in ['rice', 'corn', 'banana', 'tomato', 'cassava', 'mango']) {
        expect(CropCatalog.cropById(validatedId).isValidated, isTrue,
            reason: '$validatedId should be validated via unified TFLite');
      }
      expect(CropCatalog.cropById('sweetpotato').isBeta, isTrue);

      final rice = CropCatalog.cropById('rice');
      expect(rice.hasTfliteModel, isTrue);
      expect(rice.modelAssetPath, 'assets/model/model.tflite');
      expect(rice.labelsAssetPath, 'assets/model/labels.txt');

      final corn = CropCatalog.cropById('corn');
      expect(corn.hasTfliteModel, isTrue);
      expect(corn.modelAssetPath, 'assets/model/corn_model.tflite');
      expect(corn.labelsAssetPath, 'assets/model/corn_labels.txt');
      expect(corn.diseaseIds, ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy']);
      expect(corn.pathologyCount, 3);

      // Legacy alias resolution stays intact
      expect(CropCatalog.diseaseById('NorthernCornLeafBlight')?.id, 'Blight');
      expect(CropCatalog.diseaseById('CommonRust')?.id, 'Common_Rust');
      expect(CropCatalog.isHealthyClass('Healthy'), isTrue);
      expect(CropCatalog.isHealthyClass('BananaHealthy'), isTrue);
      expect(CropCatalog.isHealthyClass('CassavaHealthy'), isTrue);
      expect(CropCatalog.isHealthyClass('MangoHealthy'), isTrue);
      expect(CropCatalog.isHealthyClass('TomatoHealthy'), isTrue);

      for (final crop in CropCatalog.crops) {
        expect(crop.diseaseIds, isNotEmpty);
        for (final diseaseId in crop.diseaseIds) {
          final info = CropCatalog.diseaseById(diseaseId);
          expect(info, isNotNull);
          expect(info!.cropId, crop.id);
          expect(info.defaultTreatment, isNotEmpty);
        }
      }
    });

    test('bundled 35-class unified TFLite asset, labels, treatments, and severity are 100% consistent', () {
      final modelFile = File('assets/model/cropsight_unified_model.tflite');
      final labelsFile = File('assets/model/cropsight_unified_labels.txt');
      final treatmentsFile = File('assets/treatments/treatment_lookup.json');

      expect(modelFile.existsSync(), isTrue);
      expect(labelsFile.existsSync(), isTrue);
      expect(treatmentsFile.existsSync(), isTrue);

      // Verify valid TFLite FlatBuffer magic ("TFL3" at offset 4)
      final headerBytes = modelFile.readAsBytesSync().sublist(0, 8);
      expect(String.fromCharCodes(headerBytes.sublist(4, 8)), 'TFL3');

      final labels = labelsFile
          .readAsLinesSync()
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      expect(labels.length, 35);

      final treatments =
          jsonDecode(treatmentsFile.readAsStringSync()) as Map<String, dynamic>;
      final weather = {'temp': 29, 'humidity': 84, 'wind_speed': 4.2};

      for (final rawLabel in labels) {
        final parsed = InferenceService.parseUnifiedLabel(rawLabel);
        expect(parsed, isNotNull, reason: 'Failed to parse $rawLabel');
        final (cropId, canonicalId) = parsed!;
        final info = CropCatalog.diseaseById(canonicalId);
        expect(info, isNotNull, reason: 'Missing DiseaseInfo for $canonicalId ($rawLabel)');
        expect(info!.cropId, cropId, reason: 'Crop mismatch for $rawLabel -> $canonicalId');
        expect(treatments.containsKey(canonicalId), isTrue,
            reason: 'Missing treatment_lookup.json entry for $canonicalId');

        final sev = SeverityService.assess(
          diseaseClass: canonicalId,
          confidence: 0.90,
          weatherData: weather,
        );
        if (info.isHealthy) {
          expect(sev.level, 'Healthy');
          expect(sev.riskScore, 0);
        } else {
          expect(sev.riskScore, inInclusiveRange(1, 100));
        }
      }

      // Cross-crop healthy & bacterial blight labels must NEVER collide
      expect(InferenceService.parseUnifiedLabel('banana__healthy'), ('banana', 'BananaHealthy'));
      expect(InferenceService.parseUnifiedLabel('corn__healthy'), ('corn', 'Healthy'));
      expect(InferenceService.parseUnifiedLabel('tomato__healthy'), ('tomato', 'TomatoHealthy'));
      expect(InferenceService.parseUnifiedLabel('cassava__healthy'), ('cassava', 'CassavaHealthy'));
      expect(InferenceService.parseUnifiedLabel('mango__healthy'), ('mango', 'MangoHealthy'));
      expect(InferenceService.parseUnifiedLabel('rice__bacterialblight'), ('rice', 'Bacterialblight'));
      expect(InferenceService.parseUnifiedLabel('cassava__bacterial_blight'), ('cassava', 'CassavaBacterialBlight'));

      // 35-class evaluator: sharp Banana Sigatoka -> valid banana/BlackSigatoka
      final sigatokaIdx = labels.indexOf('banana__sigatoka');
      final bananaProbs = List<double>.filled(35, 0.001);
      bananaProbs[sigatokaIdx] = 0.966;
      final bananaRes = InferenceService.evaluateUnifiedProbabilities(
        labels: labels,
        probabilities: bananaProbs,
      );
      expect(bananaRes.status, ScanStatus.valid);
      expect(bananaRes.cropId, 'banana');
      expect(bananaRes.label, 'BlackSigatoka');
      expect(bananaRes.secondaryLabel, isNull);

      // 35-class evaluator: Cassava intra-crop split (high Cassava crop mass 95%, top-1 58%) -> valid + differential
      final cassavaProbs = List<double>.filled(35, 0.001);
      cassavaProbs[labels.indexOf('cassava__mosaic_disease')] = 0.58;
      cassavaProbs[labels.indexOf('cassava__brown_streak_disease')] = 0.25;
      cassavaProbs[labels.indexOf('cassava__green_mottle')] = 0.12;
      final cassavaRes = InferenceService.evaluateUnifiedProbabilities(
        labels: labels,
        probabilities: cassavaProbs,
      );
      expect(cassavaRes.status, ScanStatus.valid);
      expect(cassavaRes.cropId, 'cassava');
      expect(cassavaRes.label, 'CassavaMosaic');
      expect(cassavaRes.secondaryLabel, 'CassavaBrownStreak');
      expect(cassavaRes.secondaryConfidence, closeTo(0.25, 1e-6));

      // 35-class evaluator: OOD flat spread across crops -> uncertainScan
      final flatProbs = List<double>.filled(35, 1.0 / 35.0);
      final oodRes = InferenceService.evaluateUnifiedProbabilities(
        labels: labels,
        probabilities: flatProbs,
      );
      expect(oodRes.status, ScanStatus.uncertainScan);
      expect(oodRes.isRejected, isTrue);

      // Explicit crop mismatch via evaluateUnifiedForCrop (Banana leaf under Rice)
      final mismatch = InferenceService.evaluateUnifiedForCrop(
        targetCropId: 'rice',
        labels: labels,
        probabilities: bananaProbs,
      );
      expect(mismatch.status, ScanStatus.cropMismatch);
      expect(mismatch.alternativeCropMatch?.cropId, 'banana');
      expect(mismatch.alternativeCropMatch?.label, 'BlackSigatoka');
    });

    test('pickTopPrediction selects highest valid softmax class across 4 Corn classes', () {
      const cornLabels = ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'];

      final grayLeaf = InferenceService.pickTopPrediction(
        cornLabels,
        [0.05, 0.08, 0.84, 0.03],
      );
      expect(grayLeaf.$1, 'Gray_Leaf_Spot');
      expect(grayLeaf.$2, closeTo(0.84, 1e-6));

      final healthy = InferenceService.pickTopPrediction(
        cornLabels,
        [double.nan, 0.02, 0.04, 0.94],
      );
      expect(healthy.$1, 'Healthy');
      expect(healthy.$2, closeTo(0.94, 1e-6));
    });

    test('foliar heuristic classifies Corn fallback & all beta crops accurately', () {
      final rustRes = InferenceService.classifyFoliarMetrics(
        'corn',
        {
          'necroticRatio': 0.04,
          'rustRatio': 0.16,
          'chloroticRatio': 0.05,
          'darkSpotRatio': 0.02,
        },
        isBeta: false,
      );
      expect(rustRes.label, 'Common_Rust');
      expect(rustRes.cropId, 'corn');
      expect(rustRes.isBetaModel, isFalse);

      final healthyRes = InferenceService.classifyFoliarMetrics(
        'corn',
        {
          'necroticRatio': 0.01,
          'rustRatio': 0.0,
          'chloroticRatio': 0.02,
          'darkSpotRatio': 0.01,
        },
        isBeta: false,
      );
      expect(healthyRes.label, 'Healthy');

      for (final cropId in ['banana', 'sweetpotato', 'tomato', 'cassava', 'mango']) {
        final res = InferenceService.classifyFoliarMetrics(cropId, {
          'necroticRatio': 0.14,
          'rustRatio': 0.05,
          'chloroticRatio': 0.18,
          'darkSpotRatio': 0.07,
        });
        expect(res.cropId, cropId);
        expect(res.isBetaModel, isTrue);
        expect(CropCatalog.diseaseById(res.label), isNotNull);
      }
    });

    test('severity service scores Healthy as 0 risk and all diseases within 0-100', () {
      final weather = {'temp': 29, 'humidity': 84, 'wind_speed': 4.2};

      final healthySev = SeverityService.assess(
        diseaseClass: 'Healthy',
        confidence: 0.96,
        weatherData: weather,
      );
      expect(healthySev.level, 'Healthy');
      expect(healthySev.riskScore, 0);
      expect(healthySev.vectors, isEmpty);

      for (final entry in CropCatalog.diseases.entries) {
        if (entry.value.isHealthy) continue;
        final sev = SeverityService.assess(
          diseaseClass: entry.key,
          confidence: 0.88,
          weatherData: weather,
        );
        expect(sev.riskScore, inInclusiveRange(1, 100));
        expect(['Critical', 'Severe', 'Moderate', 'Mild'], contains(sev.level));
        expect(sev.spreadRisk, isNotEmpty);
      }
    });

    test('offline agronomist replies adapt to Gray_Leaf_Spot, Healthy, and language', () {
      final llm = LLMService();

      final glsRecord = DiagnosisRecord(
        id: 'corn-gls-1',
        timestamp: DateTime.utc(2026, 11, 28),
        imagePath: '',
        cropType: 'corn',
        diseaseClass: 'Gray_Leaf_Spot',
        confidence: 0.91,
        weatherData: {
          'temp': 27,
          'humidity': 85,
          'wind_speed': 3.4,
          'wind_deg': 45,
          'condition': 'Broken Clouds',
        },
        severityData: {
          'level': 'Severe',
          'riskScore': 76,
          'spreadRisk': 'Elevated spread risk during warm humidity.',
        },
      );
      final enReply = llm.buildOfflineAgronomistReply(
        record: glsRecord,
        userQuestion: 'What is the best treatment?',
        language: 'en',
      );
      expect(enReply, contains('Gray Leaf Spot'));
      expect(enReply, contains('Corn'));

      final healthyRecord = DiagnosisRecord(
        id: 'corn-healthy-1',
        timestamp: DateTime.utc(2026, 11, 28),
        imagePath: '',
        cropType: 'corn',
        diseaseClass: 'Healthy',
        confidence: 0.95,
      );
      final tlHealthy = llm.buildOfflineAgronomistReply(
        record: healthyRecord,
        userQuestion: 'Ano ang mabisang gamot dito?',
        language: 'tl',
      );
      expect(tlHealthy, contains('Malusog'));
      expect(tlHealthy, contains('Mais'));
    });

    test('DiagnosisRecord round-trips v2 fields and stays v1 backward compatible', () {
      final legacyMap = {
        'id': 'legacy-1',
        'timestamp': '2025-05-10T08:00:00.000Z',
        'imagePath': '/tmp/leaf.jpg',
        'cropType': 'rice',
        'diseaseClass': 'Brownspot',
        'confidence': 0.884,
      };
      final parsedLegacy = DiagnosisRecord.fromMap(legacyMap);
      expect(parsedLegacy.isBetaModel, isFalse);
      expect(parsedLegacy.treatmentText, isNull);

      final v2 = DiagnosisRecord(
        id: 'v2-corn-1',
        timestamp: DateTime.utc(2026, 11, 28),
        imagePath: '/tmp/corn.jpg',
        cropType: 'corn',
        diseaseClass: 'Gray_Leaf_Spot',
        confidence: 0.912,
        treatmentText: 'Apply azoxystrobin or propiconazole at VT-R1.',
        isBetaModel: false,
      );
      final parsedV2 = DiagnosisRecord.fromMap(v2.toMap());
      expect(parsedV2.cropType, 'corn');
      expect(parsedV2.diseaseClass, 'Gray_Leaf_Spot');
      expect(parsedV2.isBetaModel, isFalse);
    });

    test('LeafValidationService rejects skin/foot, dark, flat wall, and grey objects while accepting real Rice & Corn leaves', () {
      Uint8List makePatternImage(
        int r1,
        int g1,
        int b1,
        int r2,
        int g2,
        int b2,
      ) {
        final canvas = img.Image(width: 120, height: 120);
        for (int y = 0; y < 120; y++) {
          for (int x = 0; x < 120; x++) {
            final alt = ((x ~/ 4) + (y ~/ 4)) % 2 == 0;
            canvas.setPixelRgb(
              x,
              y,
              alt ? r1 : r2,
              alt ? g1 : g2,
              alt ? b1 : b2,
            );
          }
        }
        return Uint8List.fromList(img.encodeJpg(canvas));
      }

      // 1. Bare skin / foot texture -> rejected as skinOrBodyPart
      final footBytes = makePatternImage(210, 152, 120, 175, 118, 88);
      final footRes = LeafValidationService.validateBytes(footBytes);
      expect(footRes.isValidLeaf, isFalse);
      expect(footRes.rejectReason, LeafRejectReason.skinOrBodyPart);

      // 2. Pitch-dark image -> rejected as tooDarkOrOverexposed
      final darkBytes = makePatternImage(5, 5, 5, 8, 8, 8);
      final darkRes = LeafValidationService.validateBytes(darkBytes);
      expect(darkRes.isValidLeaf, isFalse);
      expect(darkRes.rejectReason, LeafRejectReason.tooDarkOrOverexposed);

      // 3. Flat solid-green wall -> rejected as lowDetailBlank
      final flatGreenBytes = makePatternImage(40, 150, 45, 40, 150, 45);
      final flatRes = LeafValidationService.validateBytes(flatGreenBytes);
      expect(flatRes.isValidLeaf, isFalse);
      expect(flatRes.rejectReason, LeafRejectReason.lowDetailBlank);

      // 4. Grey floor / concrete / shoe -> rejected as insufficientFoliage
      final greyBytes = makePatternImage(140, 138, 136, 90, 88, 86);
      final greyRes = LeafValidationService.validateBytes(greyBytes);
      expect(greyRes.isValidLeaf, isFalse);
      expect(greyRes.rejectReason, LeafRejectReason.insufficientFoliage);

      // 5. All 6 real bundled Rice & Corn sample images MUST pass!
      for (final sample in CropCatalog.offlineSamples) {
        final file = File(sample.assetPath);
        expect(file.existsSync(), isTrue, reason: 'Missing ${sample.assetPath}');
        final res = LeafValidationService.validateBytes(file.readAsBytesSync());
        expect(
          res.isValidLeaf,
          isTrue,
          reason: '${sample.assetPath} should pass leaf validation (${res.rejectReason}, ${res.metrics})',
        );
      }
    });

    test('InferenceService catches Rice-under-Corn mismatch and high-entropy uncertain scans', () {
      // Case 1: User selected Corn, uploaded a Rice leaf -> Rice is sharp (97%), Corn is weaker (72%)
      final cornSelected = InferenceService.summarizeSoftmax(
        cropId: 'corn',
        labels: const ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'],
        probabilities: const [0.72, 0.14, 0.10, 0.04],
      );
      final ricePeer = InferenceService.summarizeSoftmax(
        cropId: 'rice',
        labels: const ['Bacterialblight', 'Brownspot', 'Leafsmut'],
        probabilities: const [0.97, 0.02, 0.01],
      );
      final mismatch = InferenceService.evaluatePredictions(
        selected: cornSelected,
        peer: ricePeer,
      );
      expect(mismatch.status, ScanStatus.cropMismatch);
      expect(mismatch.alternativeCropMatch?.cropId, 'rice');
      expect(mismatch.alternativeCropMatch?.label, 'Bacterialblight');

      // Case 2: Low confidence / flat distribution -> uncertainScan
      final flatCorn = InferenceService.summarizeSoftmax(
        cropId: 'corn',
        labels: const ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'],
        probabilities: const [0.35, 0.25, 0.22, 0.18],
      );
      final uncertain = InferenceService.evaluatePredictions(
        selected: flatCorn,
        peer: null,
      );
      expect(uncertain.status, ScanStatus.uncertainScan);
      expect(uncertain.isRejected, isTrue);

      // Case 3: Genuine sharp Corn prediction stays valid
      final sharpCorn = InferenceService.summarizeSoftmax(
        cropId: 'corn',
        labels: const ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'],
        probabilities: const [0.02, 0.01, 0.96, 0.01],
      );
      final weakRice = InferenceService.summarizeSoftmax(
        cropId: 'rice',
        labels: const ['Bacterialblight', 'Brownspot', 'Leafsmut'],
        probabilities: const [0.55, 0.30, 0.15],
      );
      final valid = InferenceService.evaluatePredictions(
        selected: sharpCorn,
        peer: weakRice,
      );
      expect(valid.status, ScanStatus.valid);
      expect(valid.label, 'Gray_Leaf_Spot');
    });

    test('InferenceService 8-class unified parser, evaluator, and auto-fallback work accurately', () {
      const unifiedLabels = [
        'Corn_Blight',
        'Corn_Common_Rust',
        'Corn_Gray_Leaf_Spot',
        'Corn_Healthy',
        'Not_A_Leaf',
        'Rice_Bacterialblight',
        'Rice_Brownspot',
        'Rice_Leafsmut',
      ];

      // 1. Canonical 8-class label parsing
      expect(InferenceService.parseUnifiedLabel('Corn_Blight'), ('corn', 'Blight'));
      expect(InferenceService.parseUnifiedLabel('Corn_Common_Rust'), ('corn', 'Common_Rust'));
      expect(InferenceService.parseUnifiedLabel('Corn_Gray_Leaf_Spot'), ('corn', 'Gray_Leaf_Spot'));
      expect(InferenceService.parseUnifiedLabel('Corn_Healthy'), ('corn', 'Healthy'));
      expect(InferenceService.parseUnifiedLabel('Not_A_Leaf'), isNull);
      expect(InferenceService.parseUnifiedLabel('Rice_Bacterialblight'), ('rice', 'Bacterialblight'));
      expect(InferenceService.parseUnifiedLabel('Rice_Brownspot'), ('rice', 'Brownspot'));
      expect(InferenceService.parseUnifiedLabel('Rice_Leafsmut'), ('rice', 'Leafsmut'));

      // 2. Unified evaluator rejects Not_A_Leaf as top-1 AND borderline >= 0.35
      final footPred = InferenceService.evaluateUnifiedProbabilities(
        labels: unifiedLabels,
        probabilities: const [0.02, 0.01, 0.01, 0.01, 0.91, 0.02, 0.01, 0.01],
      );
      expect(footPred.status, ScanStatus.rejectedNotLeaf);
      expect(footPred.isRejected, isTrue);

      final borderlineNonLeaf = InferenceService.evaluateUnifiedProbabilities(
        labels: unifiedLabels,
        probabilities: const [0.48, 0.02, 0.02, 0.02, 0.38, 0.03, 0.03, 0.02],
      );
      expect(borderlineNonLeaf.status, ScanStatus.rejectedNotLeaf);

      // 3. Unified evaluator auto-detects Corn Gray Leaf Spot and Rice Brownspot
      final cornGls = InferenceService.evaluateUnifiedProbabilities(
        labels: unifiedLabels,
        probabilities: const [0.02, 0.02, 0.91, 0.01, 0.01, 0.01, 0.01, 0.01],
      );
      expect(cornGls.status, ScanStatus.valid);
      expect(cornGls.cropId, 'corn');
      expect(cornGls.label, 'Gray_Leaf_Spot');

      final riceSpot = InferenceService.evaluateUnifiedProbabilities(
        labels: unifiedLabels,
        probabilities: const [0.01, 0.01, 0.01, 0.01, 0.02, 0.03, 0.89, 0.02],
      );
      expect(riceSpot.status, ScanStatus.valid);
      expect(riceSpot.cropId, 'rice');
      expect(riceSpot.label, 'Brownspot');

      // 4. Dual-model auto fallback picks decisive winner, asks confirmation on close tie
      final clearRice = InferenceService.evaluateAutoFallback(
        ricePred: InferenceService.summarizeSoftmax(
          cropId: 'rice',
          labels: const ['Bacterialblight', 'Brownspot', 'Leafsmut'],
          probabilities: const [0.96, 0.03, 0.01],
        ),
        cornPred: InferenceService.summarizeSoftmax(
          cropId: 'corn',
          labels: const ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'],
          probabilities: const [0.68, 0.16, 0.10, 0.06],
        ),
      );
      expect(clearRice.status, ScanStatus.valid);
      expect(clearRice.cropId, 'rice');
      expect(clearRice.label, 'Bacterialblight');

      final tiedBoth = InferenceService.evaluateAutoFallback(
        ricePred: InferenceService.summarizeSoftmax(
          cropId: 'rice',
          labels: const ['Bacterialblight', 'Brownspot', 'Leafsmut'],
          probabilities: const [0.95, 0.03, 0.02],
        ),
        cornPred: InferenceService.summarizeSoftmax(
          cropId: 'corn',
          labels: const ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'],
          probabilities: const [0.92, 0.04, 0.02, 0.02],
        ),
      );
      expect(tiedBoth.status, ScanStatus.cropMismatch);
      expect(tiedBoth.hasCropMismatch, isTrue);
    });

    test('Preprocessing uses anti-aliased resizing, [-1, 1] scaling, and optional viewfinder center-crop', () {
      // 1. 1px checkerboard downsampled 4x must average near 0.0 (not nearest-neighbor -1/+1 aliasing)
      final checker = img.Image(width: 128, height: 128);
      for (int y = 0; y < 128; y++) {
        for (int x = 0; x < 128; x++) {
          final v = ((x + y) % 2 == 0) ? 255 : 0;
          checker.setPixelRgb(x, y, v, v, v);
        }
      }
      final checkerBytes = Uint8List.fromList(img.encodePng(checker));
      final avgTensor = Preprocessing.preprocessBytes(checkerBytes, width: 32, height: 32);
      expect(avgTensor.length, 32 * 32 * 3);
      final meanVal = avgTensor.reduce((a, b) => a + b) / avgTensor.length;
      expect(meanVal.abs(), lessThan(0.15));

      // 2. Wide 400x300 frame with red outer background and green center leaf:
      //    cropToCenterViewfinder=true must isolate pure green center (no red border pixels).
      final framed = img.Image(width: 400, height: 300);
      for (int y = 0; y < 300; y++) {
        for (int x = 0; x < 400; x++) {
          final inCenter = x >= 80 && x < 320 && y >= 30 && y < 270;
          if (inCenter) {
            framed.setPixelRgb(x, y, 0, 255, 0);
          } else {
            framed.setPixelRgb(x, y, 255, 0, 0);
          }
        }
      }
      final framedBytes = Uint8List.fromList(img.encodePng(framed));
      final croppedTensor = Preprocessing.preprocessBytes(
        framedBytes,
        width: 260,
        height: 260,
        cropToCenterViewfinder: true,
      );
      expect(croppedTensor.length, 260 * 260 * 3);
      // Corner pixel (0,0) of cropped tensor should be green (-1, +1, -1), NOT red (+1, -1, -1)
      expect(croppedTensor[0], lessThan(-0.9));
      expect(croppedTensor[1], greaterThan(0.9));
      expect(croppedTensor[2], lessThan(-0.9));
    });
  });

  testWidgets('HomeScreen removes manual crop selector and displays Auto-Detect AI',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocalStorageService()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ChangeNotifierProvider(create: (_) => CropProvider()),
        ],
        child: const CropSightApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final skipBtn = find.text('Skip tour');
    if (skipBtn.evaluate().isNotEmpty) {
      await tester.tap(skipBtn);
      await tester.pumpAndSettle();
    }

    expect(find.text('CropSight'), findsOneWidget);
    expect(find.text('Auto-Detect AI'), findsOneWidget);
    expect(find.text('New Diagnosis'), findsOneWidget);
    expect(find.text('CROP MODULE'), findsNothing);
    expect(find.text('Banana'), findsNothing);
  });

  testWidgets('v2 DiagnosisView (Corn Gray Leaf Spot + Healthy), History, Dashboard, Settings, and PdfPreview render at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await TutorialGuide.markScreenSeen('results');
    await TutorialGuide.markScreenSeen('history');
    await TutorialGuide.markScreenSeen('dashboard');
    await TutorialGuide.markScreenSeen('settings');

    final cornRecord = DiagnosisRecord(
      id: 'corn-gls-001',
      timestamp: DateTime.utc(2026, 11, 28, 9, 42),
      imagePath: '',
      cropType: 'corn',
      diseaseClass: 'Gray_Leaf_Spot',
      confidence: 0.914,
      latitude: 15.6725,
      longitude: 120.8911,
      weatherStatus: 'synced',
      weatherData: {
        'temp': 27,
        'humidity': 82,
        'wind_speed': 3.8,
        'wind_deg': 45,
        'condition': 'Broken Clouds',
      },
      summaryStatus: 'synced',
      summaryText: 'Rectangular gray-tan lesions detected between corn leaf veins.',
      severityData: {
        'level': 'Severe',
        'riskScore': 74,
        'spreadRate': 'moderate',
        'spreadRisk': 'Elevated spread risk during warm humid nights.',
        'vectors': ['wind', 'rain splash', 'residue'],
      },
      nearbySources: [
        {
          'type': 'agricultural',
          'name': 'Corn Field Block 2',
          'distance_m': 640,
          'bearing_deg': 50,
          'bearing_label': 'NE',
        },
      ],
      forensicNarrative: 'Cercospora zeae-maydis confirmed at 91% confidence.',
      isBetaModel: false,
    );

    Widget wrap(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocalStorageService()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ChangeNotifierProvider(create: (_) => CropProvider()),
        ],
        child: MaterialApp(
          theme: CropSightTheme.buildTheme(),
          home: child,
        ),
      );
    }

    // 1. DiagnosisView for Corn Gray_Leaf_Spot (validated, NOT beta!) + differential note
    await tester.pumpWidget(wrap(Scaffold(
      body: DiagnosisView(
        record: cornRecord,
        mode: DiagnosisViewMode.result,
        secondaryDiseaseClass: 'Blight',
        secondaryConfidence: 0.22,
        onSave: () {},
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('CORN MODULE'), findsOneWidget);
    expect(find.text('BETA MODEL'), findsNothing);
    expect(find.text('Disease: Gray Leaf Spot'), findsOneWidget);
    expect(find.text('Also consider: Northern Corn Leaf Blight (22%)'), findsOneWidget);
    expect(find.text('Cercospora zeae-maydis'), findsOneWidget);

    await tester.tap(find.text('FORENSIC ANALYSIS'));
    await tester.pumpAndSettle();
    expect(find.text('Geospatial Dispersion Diagram'), findsOneWidget);

    // 2. DiagnosisView for Healthy Corn Leaf shows "Status:" instead of "Disease:"
    final healthyCorn = DiagnosisRecord(
      id: 'corn-ok-002',
      timestamp: DateTime.utc(2026, 11, 28, 10, 0),
      imagePath: '',
      cropType: 'corn',
      diseaseClass: 'Healthy',
      confidence: 0.96,
      severityData: const {
        'level': 'Healthy',
        'riskScore': 0,
        'spreadRate': 'none',
        'spreadRisk': 'No foliar disease symptoms detected.',
        'vectors': <String>[],
      },
      isBetaModel: false,
    );
    await tester.pumpWidget(wrap(Scaffold(
      body: DiagnosisView(
        record: healthyCorn,
        mode: DiagnosisViewMode.result,
        onSave: () {},
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Status: Healthy Corn Leaf'), findsOneWidget);

    // 3. History, Dashboard, Settings, PdfPreview
    await tester.pumpWidget(wrap(const HistoryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Diagnosis History'), findsOneWidget);

    await tester.pumpWidget(wrap(const DashboardScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsOneWidget);

    await tester.pumpWidget(wrap(const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.pumpWidget(wrap(PdfPreviewScreen(record: cornRecord)));
    await tester.pumpAndSettle();
    expect(find.text('Print / Save as PDF'), findsOneWidget);
  });
}
