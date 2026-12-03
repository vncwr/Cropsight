import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../diagnosis/severity_service.dart';
import '../models/crop_catalog.dart';
import '../reports/pdf_report_service.dart';
import '../storage/diagnosis_record.dart';
import '../utils/platform_media.dart';
import 'theme/cropsight_theme.dart';
import 'widgets/cs_components.dart';
import 'widgets/vector_radar_map.dart';

/// In-app 2-page A4 Diagnostic Report PDF viewer matching Figma v2 (`pdf.tsx`)
/// backed by real PDF generation, saving, sharing, and printing via `PdfReportService`.
class PdfPreviewScreen extends StatefulWidget {
  final DiagnosisRecord record;

  const PdfPreviewScreen({super.key, required this.record});

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  static const double _pageWidth = 794.0;
  static const double _pageHeight = 1123.0;

  bool _zoomed = false;
  bool _busy = false;

  Future<void> _handleShare() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await PdfReportService.exportAndShareReport(widget.record);
    } catch (e) {
      if (mounted) showCsToast(context, 'Share failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSave() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final savedLocation =
          await PdfReportService.saveReportToDevice(widget.record);
      if (mounted) {
        showCsToast(context, 'Saved to $savedLocation');
      }
    } catch (e) {
      if (mounted) showCsToast(context, 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handlePrint() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await PdfReportService.printReport(widget.record);
    } catch (e) {
      if (mounted) showCsToast(context, 'Print failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileName = PdfReportService.suggestedFileName(widget.record);
    final viewportWidth = MediaQuery.of(context).size.width;
    final fitScale = ((viewportWidth - 24) / _pageWidth).clamp(0.25, 1.0);
    final scale = _zoomed ? (fitScale * 1.85).clamp(fitScale, 1.0) : fitScale;

    return Scaffold(
      backgroundColor: const Color(0xFF3C3F41),
      body: Column(
        children: [
          // Dark PDF viewer top bar
          Container(
            color: const Color(0xFF2B2D2F),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      tooltip: 'Close preview',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '2 pages • A4 • ${(scale * 100).round()}%',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.62),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _zoomed ? Icons.zoom_out : Icons.zoom_in,
                        color: Colors.white,
                      ),
                      tooltip: _zoomed ? 'Fit to width' : 'Zoom in',
                      onPressed: () => setState(() => _zoomed = !_zoomed),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share, color: Colors.white),
                      tooltip: 'Share PDF',
                      onPressed: _busy ? null : _handleShare,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Scrollable 2-page A4 sheet canvas
          Expanded(
            child: GestureDetector(
              onDoubleTap: () => setState(() => _zoomed = !_zoomed),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      _scaledPage(
                        scale: scale,
                        child: _ReportPageOne(record: widget.record),
                      ),
                      const SizedBox(height: 12),
                      _scaledPage(
                        scale: scale,
                        child: _ReportPageTwo(record: widget.record),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Bottom action bar: Save + Print / Save as PDF
          Container(
            color: const Color(0xFF2B2D2F),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _handleSave,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.download, size: 20),
                        label: const Text(
                          'Save',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 14,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _busy ? null : _handlePrint,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CropSightTheme.brand,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.print, size: 20),
                        label: const Text(
                          'Print / Save as PDF',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scaledPage({required double scale, required Widget child}) {
    return Container(
      width: _pageWidth * scale,
      height: _pageHeight * scale,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: FittedBox(
          fit: BoxFit.contain,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: _pageWidth,
            height: _pageHeight,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _A4PageFrame extends StatelessWidget {
  final int pageNumber;
  final String recordId;
  final Widget child;

  const _A4PageFrame({
    required this.pageNumber,
    required this.recordId,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final shortId = recordId.length >= 8
        ? recordId.substring(0, 8).toUpperCase()
        : recordId.toUpperCase();
    final generated = DateFormat('MMM d, yyyy • h:mm a').format(DateTime.now());

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(56, 48, 56, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 16),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: CropSightTheme.brand, width: 2),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const CsLogo(size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'CropSight',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: CropSightTheme.brandDark,
                              ),
                            ),
                            Text(
                              'Edge-AI Agronomic Intelligence & Forensic Diagnostics',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: CropSightTheme.brand,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'DIAGNOSTIC REPORT',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: CropSightTheme.textBody,
                      ),
                    ),
                    Text(
                      'Report ID: CS-$shortId-${DateTime.now().year}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: CropSightTheme.textSecondary,
                      ),
                    ),
                    Text(
                      'Generated: $generated',
                      style: const TextStyle(
                        fontSize: 11,
                        color: CropSightTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: child,
            ),
          ),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: CropSightTheme.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'CropSight v2.0.0 • Offline-first field build • AI can make mistakes; verify with an extension technician.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: CropSightTheme.textHint),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Page $pageNumber of 2',
                  style: const TextStyle(
                    fontSize: 10,
                    color: CropSightTheme.textHint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportPageOne extends StatelessWidget {
  final DiagnosisRecord record;

  const _ReportPageOne({required this.record});

  @override
  Widget build(BuildContext context) {
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final treatment = record.treatmentText ??
        disease?.defaultTreatment ??
        'No treatment info available.';
    final severity = (record.severityData?['level'] as String?) ?? 'Moderate';
    final risk = (record.severityData?['riskScore'] as num?)?.round() ?? 50;
    final spread = (record.severityData?['spreadRisk'] as String?) ?? '';
    final dateStr =
        DateFormat('MMM d, yyyy • h:mm a').format(record.timestamp.toLocal());
    final gps = record.latitude != null && record.longitude != null
        ? '${record.latitude!.toStringAsFixed(4)}, ${record.longitude!.toStringAsFixed(4)}'
        : 'Not available';
    final windDeg = record.weatherData?['wind_deg'] as num?;
    final windDir = SeverityService.windDegToDirection(windDeg);

    return _A4PageFrame(
      pageNumber: 1,
      recordId: record.id,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading('DIAGNOSIS SUMMARY', top: 0),
                    _kvRow(
                      'Crop module',
                      '${crop.nameEn} (${crop.nameTl})${(record.isBetaModel || crop.isBeta) ? ' — Beta model' : ''}',
                    ),
                    _kvRow('Disease', disease?.nameEn ?? record.diseaseClass),
                    _kvRow(
                      'Pathogen',
                      disease?.pathogen ?? 'Field pathogen',
                      italic: true,
                    ),
                    _kvRow(
                      'Confidence',
                      '${(record.confidence * 100).toStringAsFixed(1)}%',
                    ),
                    _kvRow(
                      'Severity',
                      '$severity (Risk $risk/100)',
                      valueColor: CropSightTheme.severityColor(severity),
                    ),
                    _kvRow('Captured', dateStr),
                    _kvRow('GPS', gps),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 8,
                        child: LinearProgressIndicator(
                          value: record.confidence.clamp(0.0, 1.0),
                          backgroundColor: CropSightTheme.brandBorderSoft,
                          valueColor: const AlwaysStoppedAnimation(
                            CropSightTheme.brand,
                          ),
                        ),
                      ),
                    ),
                    if (spread.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        spread,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: CropSightTheme.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 24),
              SizedBox(
                width: 260,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: mediaExists(
                              record.imagePath, record.imageBytes)
                          ? buildMediaImage(
                              imagePath: record.imagePath,
                              imageBytes: record.imageBytes,
                              width: 260,
                              height: 260,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 260,
                              height: 260,
                              color: CropSightTheme.surfaceSubtle,
                              child: const Icon(
                                Icons.image_not_supported,
                                size: 48,
                                color: CropSightTheme.textHint,
                              ),
                            ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Fig. 1 — Captured specimen',
                      style: TextStyle(
                        fontSize: 10,
                        color: CropSightTheme.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          _heading('RECOMMENDED TREATMENT'),
          Text(
            treatment,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.65,
              color: CropSightTheme.textBody,
            ),
          ),

          _heading('AI FIELD ADVICE'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CropSightTheme.brand.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: CropSightTheme.brand.withValues(alpha: 0.30),
              ),
            ),
            child: Text(
              record.summaryText ?? 'AI field advice unavailable.',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.65,
                color: CropSightTheme.textBody,
              ),
            ),
          ),

          _heading('FIELD CONDITIONS AT CAPTURE'),
          Row(
            children: [
              _weatherTile(
                'Temperature',
                '${record.weatherData?['temp'] ?? 'N/A'}°C',
              ),
              const SizedBox(width: 8),
              _weatherTile(
                'Humidity',
                '${record.weatherData?['humidity'] ?? 'N/A'}%',
              ),
              const SizedBox(width: 8),
              _weatherTile(
                'Wind',
                '${record.weatherData?['wind_speed'] ?? 'N/A'} m/s $windDir${windDeg != null ? ' (${windDeg.round()}°)' : ''}',
              ),
              const SizedBox(width: 8),
              _weatherTile(
                'Conditions',
                '${record.weatherData?['condition'] ?? 'N/A'}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kvRow(
    String k,
    String v, {
    bool italic = false,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: CropSightTheme.divider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              k,
              style: const TextStyle(
                fontSize: 12.5,
                color: CropSightTheme.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                color: valueColor ?? CropSightTheme.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weatherTile(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: CropSightTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: CropSightTheme.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: CropSightTheme.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportPageTwo extends StatelessWidget {
  final DiagnosisRecord record;

  const _ReportPageTwo({required this.record});

  @override
  Widget build(BuildContext context) {
    final sources = record.nearbySources ?? const [];

    return _A4PageFrame(
      pageNumber: 2,
      recordId: record.id,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('FORENSIC CAUSATION ANALYSIS', top: 0),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFF9800).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: const Color(0xFFFF9800).withValues(alpha: 0.30),
              ),
            ),
            child: Text(
              record.forensicNarrative ??
                  'Forensic causation analysis not available.',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.65,
                color: CropSightTheme.textBody,
              ),
            ),
          ),

          _heading('GEOSPATIAL DISPERSION DIAGRAM'),
          Center(
            child: SizedBox(
              width: 520,
              child: VectorRadarMap(
                latitude: record.latitude,
                longitude: record.longitude,
                windDeg: (record.weatherData?['wind_deg'] as num?)?.toDouble(),
                windSpeed:
                    (record.weatherData?['wind_speed'] as num?)?.toDouble(),
                nearbySources: record.nearbySources,
              ),
            ),
          ),

          _heading('NEARBY SOURCES WITHIN 2 KM'),
          if (sources.isNotEmpty)
            Column(
              children: [
                Container(
                  color: const Color(0xFFF1F8F1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: const [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'TYPE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.brand,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Text(
                          'NAME',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.brand,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'DISTANCE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.brand,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'BEARING',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.brand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...sources.take(6).map(
                  (s) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: CropSightTheme.divider),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${s['type'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: CropSightTheme.textMuted,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Text(
                            '${s['name'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${s['distance_m'] ?? ''} m',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${s['bearing_label'] ?? ''} (${s['bearing_deg'] ?? ''}°)',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          else
            const Text(
              'No significant contamination sources detected within 2 km.',
              style: TextStyle(fontSize: 12, color: CropSightTheme.textMuted),
            ),

          const Spacer(),

          Row(
            children: const [
              Expanded(
                child: _SignatureBlock(
                  label: 'Prepared by (Farmer / Field Operator)',
                ),
              ),
              SizedBox(width: 40),
              Expanded(
                child: _SignatureBlock(
                  label: 'Verified by (Agricultural Extension Technician)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SignatureBlock extends StatelessWidget {
  final String label;

  const _SignatureBlock({required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 40,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: CropSightTheme.textHint)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: CropSightTheme.textMuted),
        ),
      ],
    );
  }
}

Widget _heading(String title, {double top = 24}) {
  return Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.4,
        color: CropSightTheme.brand,
      ),
    ),
  );
}
