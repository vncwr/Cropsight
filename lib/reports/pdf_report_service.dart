import 'dart:io';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../diagnosis/severity_service.dart';
import '../models/crop_catalog.dart';
import '../storage/diagnosis_record.dart';

class PdfReportService {
  static String suggestedFileName(DiagnosisRecord record) {
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final safeDisease = (disease?.nameEn ?? record.diseaseClass)
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '');
    final shortId = record.id.length >= 8
        ? record.id.substring(0, 8).toUpperCase()
        : record.id.toUpperCase();
    return 'CropSight_${safeDisease}_$shortId.pdf';
  }

  /// Generates the 2-page A4 CropSight Diagnostic Report PDF matching the v2 layout.
  static Future<Uint8List> buildReportBytes(DiagnosisRecord record) async {
    final pdf = pw.Document();

    pw.MemoryImage? logoImage;
    try {
      final data = await rootBundle.load('assets/icons/cropsight_logo_v2.png');
      logoImage = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      try {
        final data = await rootBundle.load('assets/icons/app_icon.png');
        logoImage = pw.MemoryImage(data.buffer.asUint8List());
      } catch (_) {}
    }

    pw.MemoryImage? specimenImage;
    if (record.imagePath.isNotEmpty && File(record.imagePath).existsSync()) {
      specimenImage = pw.MemoryImage(File(record.imagePath).readAsBytesSync());
    }

    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final diseaseName = disease?.nameEn ?? record.diseaseClass;
    final pathogen = disease?.pathogen ?? 'Field pathogen';
    final treatment = record.treatmentText ??
        disease?.defaultTreatment ??
        'Consult local agricultural extension technician.';

    final severityLevel = (record.severityData?['level'] as String?) ?? 'N/A';
    final riskScore =
        (record.severityData?['riskScore'] as num?)?.round().toString() ?? 'N/A';
    final spreadRisk = (record.severityData?['spreadRisk'] as String?) ?? '';

    final capturedAt =
        DateFormat('MMM d, yyyy • h:mm a').format(record.timestamp.toLocal());
    final generatedAt = DateFormat('MMM d, yyyy • h:mm a').format(DateTime.now());
    final shortId = record.id.length >= 8
        ? record.id.substring(0, 8).toUpperCase()
        : record.id.toUpperCase();
    final reportId = 'CS-$shortId-${record.timestamp.year}';

    final gpsText = record.latitude != null && record.longitude != null
        ? '${record.latitude!.toStringAsFixed(4)}, ${record.longitude!.toStringAsFixed(4)}'
        : 'Not available';

    final windDeg = record.weatherData?['wind_deg'] as num?;
    final windDir = SeverityService.windDegToDirection(windDeg);
    final confPct = (record.confidence * 100).toStringAsFixed(1);

    final brandGreen = PdfColor.fromHex('#2E7D32');
    final brandDark = PdfColor.fromHex('#1B5E20');
    final severityPdfColor = _pdfSeverityColor(severityLevel);

    pw.Widget buildPageHeader() {
      return pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 12),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: brandGreen, width: 2)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(
              children: [
                if (logoImage != null) ...[
                  pw.Image(logoImage, width: 38, height: 38),
                  pw.SizedBox(width: 10),
                ],
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CropSight',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: brandDark,
                      ),
                    ),
                    pw.Text(
                      'Edge-AI Agronomic Intelligence & Forensic Diagnostics',
                      style: pw.TextStyle(fontSize: 8.5, color: brandGreen),
                    ),
                  ],
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'DIAGNOSTIC REPORT',
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                pw.Text(
                  'Report ID: $reportId',
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Generated: $generatedAt',
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                ),
              ],
            ),
          ],
        ),
      );
    }

    pw.Widget buildPageFooter(int pageNum) {
      return pw.Container(
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'CropSight v2.0.0 • Offline-first field build • AI can make mistakes; verify with an extension technician.',
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page $pageNum of 2',
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
            ),
          ],
        ),
      );
    }

    pw.Widget sectionHeading(String title) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
        child: pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1.1,
            color: brandGreen,
          ),
        ),
      );
    }

    // ─── PAGE 1: Diagnosis Summary, Specimen, Treatment, AI Advice & Weather ───
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              buildPageHeader(),
              pw.SizedBox(height: 14),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'DIAGNOSIS SUMMARY',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 1.1,
                            color: brandGreen,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        _summaryRow(
                          'Crop module',
                          '${crop.nameEn} (${crop.nameTl})${(record.isBetaModel || crop.isBeta) ? ' — Beta model' : ''}',
                        ),
                        _summaryRow('Disease', diseaseName),
                        _summaryRow('Pathogen', pathogen, italicValue: true),
                        _summaryRow('Confidence', '$confPct%'),
                        _summaryRow(
                          'Severity',
                          '$severityLevel (Risk $riskScore/100)',
                          valueColor: severityPdfColor,
                        ),
                        _summaryRow('Captured', capturedAt),
                        _summaryRow('GPS', gpsText),
                        pw.SizedBox(height: 8),
                        // Confidence progress bar
                        pw.Container(
                          height: 6,
                          decoration: pw.BoxDecoration(
                            color: PdfColor.fromHex('#C8E6C9'),
                            borderRadius: pw.BorderRadius.circular(3),
                          ),
                          child: pw.Row(
                            children: [
                              pw.Expanded(
                                flex: (record.confidence * 100).round().clamp(1, 100),
                                child: pw.Container(
                                  decoration: pw.BoxDecoration(
                                    color: brandGreen,
                                    borderRadius: pw.BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                flex: (100 - (record.confidence * 100).round()).clamp(0, 99),
                                child: pw.SizedBox(),
                              ),
                            ],
                          ),
                        ),
                        if (spreadRisk.isNotEmpty) ...[
                          pw.SizedBox(height: 6),
                          pw.Text(
                            spreadRisk,
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 18),
                  pw.Container(
                    width: 175,
                    child: pw.Column(
                      children: [
                        pw.Container(
                          width: 175,
                          height: 175,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: pw.BorderRadius.circular(6),
                          ),
                          child: specimenImage != null
                              ? pw.ClipRRect(
                                  horizontalRadius: 6,
                                  verticalRadius: 6,
                                  child: pw.Image(
                                    specimenImage,
                                    fit: pw.BoxFit.cover,
                                  ),
                                )
                              : pw.Center(
                                  child: pw.Text(
                                    'Specimen unavailable',
                                    style: const pw.TextStyle(
                                      fontSize: 9,
                                      color: PdfColors.grey600,
                                    ),
                                  ),
                                ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          'Fig. 1 — Captured specimen',
                          style: const pw.TextStyle(
                            fontSize: 8,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              sectionHeading('RECOMMENDED TREATMENT'),
              pw.Text(
                treatment,
                style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 3),
              ),

              sectionHeading('AI FIELD ADVICE'),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#EBF5EC'),
                  borderRadius: pw.BorderRadius.circular(5),
                  border: pw.Border.all(color: PdfColor.fromHex('#A5D6A7')),
                ),
                child: pw.Text(
                  record.summaryText ?? 'AI field advice pending or unavailable.',
                  style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 3),
                ),
              ),

              sectionHeading('FIELD CONDITIONS AT CAPTURE'),
              pw.Row(
                children: [
                  _weatherCard(
                    'Temperature',
                    '${record.weatherData?['temp'] ?? 'N/A'}°C',
                  ),
                  pw.SizedBox(width: 6),
                  _weatherCard(
                    'Humidity',
                    '${record.weatherData?['humidity'] ?? 'N/A'}%',
                  ),
                  pw.SizedBox(width: 6),
                  _weatherCard(
                    'Wind',
                    '${record.weatherData?['wind_speed'] ?? 'N/A'} m/s $windDir${windDeg != null ? ' (${windDeg.round()}°)' : ''}',
                  ),
                  pw.SizedBox(width: 6),
                  _weatherCard(
                    'Conditions',
                    '${record.weatherData?['condition'] ?? 'N/A'}',
                  ),
                ],
              ),

              pw.Spacer(),
              buildPageFooter(1),
            ],
          );
        },
      ),
    );

    // ─── PAGE 2: Forensic Causation, Nearby Sources & Signatures ───
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 32),
        build: (context) {
          final sources = record.nearbySources ?? const [];
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              buildPageHeader(),
              sectionHeading('FORENSIC CAUSATION ANALYSIS'),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#FFF8EE'),
                  borderRadius: pw.BorderRadius.circular(5),
                  border: pw.Border.all(color: PdfColor.fromHex('#FFCC80')),
                ),
                child: pw.Text(
                  record.forensicNarrative ??
                      'Forensic causation analysis not available for this record.',
                  style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 3.2),
                ),
              ),

              sectionHeading('NEARBY SOURCES WITHIN 2 KM'),
              if (sources.isNotEmpty)
                pw.Table(
                  border: const pw.TableBorder(
                    horizontalInside: pw.BorderSide(color: PdfColors.grey300),
                    bottom: pw.BorderSide(color: PdfColors.grey300),
                  ),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(1.5),
                    1: pw.FlexColumnWidth(3.0),
                    2: pw.FlexColumnWidth(1.3),
                    3: pw.FlexColumnWidth(1.5),
                  },
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#F1F8F1'),
                      ),
                      children: [
                        _tableHeader('TYPE', brandGreen),
                        _tableHeader('NAME', brandGreen),
                        _tableHeader('DISTANCE', brandGreen),
                        _tableHeader('BEARING', brandGreen),
                      ],
                    ),
                    ...sources.take(10).map(
                      (s) => pw.TableRow(
                        children: [
                          _tableCell('${s['type'] ?? ''}', muted: true),
                          _tableCell('${s['name'] ?? ''}', bold: true),
                          _tableCell('${s['distance_m'] ?? ''} m'),
                          _tableCell(
                            '${s['bearing_label'] ?? ''} (${s['bearing_deg'] ?? ''}°)',
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                pw.Text(
                  'No significant contamination sources detected within 2 km.',
                  style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey600),
                ),

              pw.Spacer(),

              // Signature lines matching pdf.tsx
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          height: 28,
                          decoration: const pw.BoxDecoration(
                            border: pw.Border(
                              bottom: pw.BorderSide(color: PdfColors.grey500),
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Prepared by (Farmer / Field Operator)',
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 32),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          height: 28,
                          decoration: const pw.BoxDecoration(
                            border: pw.Border(
                              bottom: pw.BorderSide(color: PdfColors.grey500),
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Verified by (Agricultural Extension Technician)',
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              buildPageFooter(2),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> exportAndShareReport(DiagnosisRecord record) async {
    final bytes = await buildReportBytes(record);
    await Printing.sharePdf(
      bytes: bytes,
      filename: suggestedFileName(record),
    );
  }

  static Future<void> printReport(DiagnosisRecord record) async {
    final bytes = await buildReportBytes(record);
    await Printing.layoutPdf(
      name: suggestedFileName(record),
      onLayout: (_) async => bytes,
    );
  }

  static Future<File> saveReportToDevice(DiagnosisRecord record) async {
    final bytes = await buildReportBytes(record);
    final dir = await getApplicationDocumentsDirectory();
    final reportsDir = Directory('${dir.path}/CropSight_Reports');
    if (!reportsDir.existsSync()) {
      await reportsDir.create(recursive: true);
    }
    final file = File('${reportsDir.path}/${suggestedFileName(record)}');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static PdfColor _pdfSeverityColor(String level) {
    switch (level) {
      case 'Critical':
        return PdfColor.fromHex('#F44336');
      case 'Severe':
        return PdfColor.fromHex('#FF9800');
      case 'Moderate':
        return PdfColor.fromHex('#F9A825');
      case 'Healthy':
        return PdfColor.fromHex('#2E7D32');
      default:
        return PdfColor.fromHex('#4CAF50');
    }
  }

  static pw.Widget _summaryRow(
    String key,
    String value, {
    bool italicValue = false,
    PdfColor? valueColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 82,
            child: pw.Text(
              key,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                fontStyle: italicValue ? pw.FontStyle.italic : pw.FontStyle.normal,
                color: valueColor ?? PdfColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _weatherCard(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(7),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(4),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _tableHeader(String text, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  static pw.Widget _tableCell(
    String text, {
    bool bold = false,
    bool muted = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: muted ? PdfColors.grey700 : PdfColors.black,
        ),
      ),
    );
  }
}
