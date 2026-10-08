import 'dart:io';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../storage/diagnosis_record.dart';
import '../diagnosis/severity_service.dart';

class PdfReportService {
  static Future<void> exportAndShareReport(DiagnosisRecord record) async {
    final pdf = pw.Document();

    // Load image
    pw.Widget imageWidget = pw.Container(
      height: 150,
      color: PdfColors.grey300,
      child: pw.Center(child: pw.Text('Image unavailable')),
    );
    if (File(record.imagePath).existsSync()) {
      final imageBytes = File(record.imagePath).readAsBytesSync();
      final image = pw.MemoryImage(imageBytes);
      imageWidget = pw.Image(image, height: 180, fit: pw.BoxFit.contain);
    }

    // Severity info
    final severityLevel = record.severityData?['level'] ?? 'N/A';
    final riskScore = record.severityData?['riskScore']?.toString() ?? 'N/A';
    final spreadRisk = record.severityData?['spreadRisk'] ?? 'N/A';

    // GPS formatted
    final gpsText = record.latitude != null && record.longitude != null
        ? '${record.latitude!.toStringAsFixed(6)}, ${record.longitude!.toStringAsFixed(6)}'
        : 'Not available';

    // Wind direction
    final windDir = record.weatherData?['wind_deg'] != null
        ? SeverityService.windDegToDirection(record.weatherData!['wind_deg'])
        : 'N/A';

    // ─── PAGE 1: Diagnosis Overview ───
    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.green800, width: 2),
                ),
                child: pw.Column(
                  children: [
                    pw.Text('CROPSIGHT FORENSIC FIELD REPORT',
                      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.green900)),
                    pw.SizedBox(height: 4),
                    pw.Text('Automated Agricultural Diagnosis & Contamination Analysis',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Metadata row
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Report ID: ${record.id.substring(0, 8).toUpperCase()}',
                    style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('Date: ${record.timestamp.toLocal().toString().split('.')[0]}',
                    style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
              pw.Text('GPS: $gpsText', style: const pw.TextStyle(fontSize: 9)),
              pw.Divider(),
              pw.SizedBox(height: 8),

              // Photo
              pw.Center(child: imageWidget),
              pw.SizedBox(height: 16),

              // Diagnosis
              _sectionHeader('1. DIAGNOSIS'),
              pw.SizedBox(height: 6),
              _keyValue('Crop Type', record.cropType.toUpperCase()),
              _keyValue('Disease Identified', record.diseaseClass),
              _keyValue('Confidence', '${(record.confidence * 100).toStringAsFixed(1)}%'),
              pw.SizedBox(height: 12),

              // Severity
              _sectionHeader('2. SEVERITY ASSESSMENT'),
              pw.SizedBox(height: 6),
              _keyValue('Severity Level', severityLevel),
              _keyValue('Risk Score', '$riskScore / 100'),
              _keyValue('Spread Prognosis', spreadRisk),
            ],
          );
        },
      ),
    );

    // ─── PAGE 2: Environmental Data ───
    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _pageHeader('ENVIRONMENTAL ANALYSIS'),
              pw.SizedBox(height: 16),

              _sectionHeader('3. WEATHER CONDITIONS AT TIME OF DIAGNOSIS'),
              pw.SizedBox(height: 8),

              // Weather table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(3),
                },
                children: [
                  _tableRow('Temperature', '${record.weatherData?['temp'] ?? 'N/A'}°C'),
                  _tableRow('Humidity', '${record.weatherData?['humidity'] ?? 'N/A'}%'),
                  _tableRow('Atmospheric Pressure', '${record.weatherData?['pressure'] ?? 'N/A'} hPa'),
                  _tableRow('Wind Speed', '${record.weatherData?['wind_speed'] ?? 'N/A'} m/s'),
                  _tableRow('Wind Direction', '$windDir (${record.weatherData?['wind_deg'] ?? 'N/A'}°)'),
                  _tableRow('Cloud Cover', '${record.weatherData?['clouds'] ?? 'N/A'}%'),
                  _tableRow('Conditions', '${record.weatherData?['condition'] ?? 'N/A'}'),
                ],
              ),

              pw.SizedBox(height: 20),

              // Nearby Sources
              _sectionHeader('4. GEOSPATIAL CONTEXT'),
              pw.SizedBox(height: 8),

              if (record.nearbySources != null && record.nearbySources!.isNotEmpty) ...[
                pw.Text('Detected features within 2km radius:',
                  style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey400),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(3),
                    2: const pw.FlexColumnWidth(1.5),
                    3: const pw.FlexColumnWidth(1.5),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        _tableCell('Type', bold: true),
                        _tableCell('Name', bold: true),
                        _tableCell('Distance', bold: true),
                        _tableCell('Bearing', bold: true),
                      ],
                    ),
                    ...record.nearbySources!.take(8).map((s) => pw.TableRow(
                      children: [
                        _tableCell(s['type'] ?? ''),
                        _tableCell(s['name'] ?? ''),
                        _tableCell('${s['distance_m']}m'),
                        _tableCell('${s['bearing_label']} (${s['bearing_deg']}°)'),
                      ],
                    )),
                  ],
                ),
              ] else
                pw.Text('No significant contamination sources detected within 2km.',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
            ],
          );
        },
      ),
    );

    // ─── PAGE 3: Forensic Narrative ───
    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _pageHeader('FORENSIC ANALYSIS'),
              pw.SizedBox(height: 16),

              _sectionHeader('5. CONTAMINATION VECTOR ANALYSIS'),
              pw.SizedBox(height: 8),

              if (record.forensicNarrative != null)
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                  ),
                  child: pw.Text(record.forensicNarrative!,
                    style: const pw.TextStyle(fontSize: 10, lineSpacing: 4)),
                )
              else
                pw.Text('Forensic analysis not available.',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),

              pw.SizedBox(height: 20),

              _sectionHeader('6. AI FIELD SUMMARY'),
              pw.SizedBox(height: 8),

              if (record.summaryText != null)
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.green400),
                    color: PdfColors.green50,
                  ),
                  child: pw.Text(record.summaryText!,
                    style: const pw.TextStyle(fontSize: 10, lineSpacing: 4)),
                )
              else
                pw.Text('AI summary not available.',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),

              pw.Spacer(),

              // Disclaimer
              pw.Divider(),
              pw.Text(
                'DISCLAIMER: This report is generated by CropSight AI for informational purposes. '
                'Contamination vector analysis is probabilistic and should be verified by qualified agricultural inspectors. '
                'This document may be used as supporting evidence but does not constitute a certified laboratory analysis.',
                style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
              ),
            ],
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'CropSight_Report_${record.id.substring(0, 8).toUpperCase()}.pdf',
    );
  }

  // ─── Helper widgets ───

  static pw.Widget _sectionHeader(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: PdfColors.green50,
      child: pw.Text(title,
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.green900)),
    );
  }

  static pw.Widget _pageHeader(String title) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text('CROPSIGHT',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
        pw.Text(title,
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static pw.Widget _keyValue(String key, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(width: 140, child: pw.Text('$key:', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))),
          pw.Expanded(child: pw.Text(value, style: const pw.TextStyle(fontSize: 10))),
        ],
      ),
    );
  }

  static pw.TableRow _tableRow(String key, String value) {
    return pw.TableRow(
      children: [
        _tableCell(key, bold: true),
        _tableCell(value),
      ],
    );
  }

  static pw.Widget _tableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
    );
  }
}
