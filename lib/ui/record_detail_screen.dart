import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../storage/local_storage_service.dart';
import '../reports/pdf_report_service.dart';
import '../diagnosis/severity_service.dart';
import '../localization/language_provider.dart';
import 'widgets/confidence_indicator.dart';
import 'widgets/vector_radar_map.dart';
import 'widgets/lesion_attention_viewer.dart';
import 'widgets/agronomist_chat_sheet.dart';
import 'tutorial_overlay.dart';

class RecordDetailScreen extends StatefulWidget {
  final String recordId;

  const RecordDetailScreen({Key? key, required this.recordId}) : super(key: key);

  @override
  _RecordDetailScreenState createState() => _RecordDetailScreenState();
}

class _RecordDetailScreenState extends State<RecordDetailScreen> {
  int _selectedTab = 0; // 0 = Treatment & Care, 1 = Forensic Analysis

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'detail', 13, 14);
    return Consumer<LocalStorageService>(
      builder: (context, storage, child) {
        final record = storage.getRecord(widget.recordId);
        if (record == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Record Not Found')),
            body: const Center(child: Text('This record has been deleted or is unavailable.')),
          );
        }

        final windDir = record.weatherData?['wind_deg'] != null
            ? SeverityService.windDegToDirection(record.weatherData!['wind_deg'])
            : null;

        final severityLevel = record.severityData?['level'] as String?;
        final riskScore = record.severityData?['riskScore'];
        final spreadRisk = record.severityData?['spreadRisk'] as String?;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Diagnosis Details'),
            actions: [
              IconButton(
                key: TutorialGuide.detailPdfBtnKey,
                icon: const Icon(Icons.picture_as_pdf),
                onPressed: () => PdfReportService.exportAndShareReport(record),
                tooltip: 'Export PDF Report',
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Permanent Leaf Photo / Attention Viewer ──
                if (File(record.imagePath).existsSync())
                  LesionAttentionViewer(
                    imageFile: File(record.imagePath),
                    diseaseClass: record.diseaseClass,
                  )
                else
                  Container(
                    height: 300,
                    color: Colors.grey[300],
                    child: const Icon(Icons.image_not_supported, size: 50),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Consumer<LanguageProvider>(
                        builder: (context, lang, child) {
                          return Text(
                            lang.diseaseName(record.diseaseClass),
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text('Date: ${record.timestamp.toLocal().toString().split('.')[0]}',
                          style: Theme.of(context).textTheme.bodyLarge),
                      if (record.latitude != null && record.longitude != null) ...[
                        const SizedBox(height: 4),
                        Text('GPS: ${record.latitude!.toStringAsFixed(6)}, ${record.longitude!.toStringAsFixed(6)}',
                            style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                      ],
                      const SizedBox(height: 16),
                      ConfidenceIndicator(confidence: record.confidence),
                      if (severityLevel != null) ...[
                        const SizedBox(height: 12),
                        _buildSeverityBadge(context, severityLevel, riskScore, spreadRisk),
                      ],
                      const SizedBox(height: 20),

                      // ── Noticeable Segmented Switcher (No distracting icons) ──
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _selectedTab = 0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _selectedTab == 0 ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: _selectedTab == 0
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.08),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'TREATMENT & CARE',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        color: _selectedTab == 0 ? const Color(0xFF2E7D32) : Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _selectedTab = 1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _selectedTab == 1 ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: _selectedTab == 1
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.08),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'FORENSIC ANALYSIS',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        color: _selectedTab == 1 ? const Color(0xFF2E7D32) : Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Tab 0: Treatment & Care ──
                      if (_selectedTab == 0) ...[
                        if (record.summaryText != null) ...[
                          Text('AI Field Advice', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.withOpacity(0.3)),
                            ),
                            child: Text(record.summaryText!),
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                        ],
                        if (record.weatherData != null) ...[
                          Text('Weather Info', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Text('Temp: ${record.weatherData!['temp']}°C'),
                          Text('Humidity: ${record.weatherData!['humidity']}%'),
                          Text('Wind: ${record.weatherData!['wind_speed']} m/s, Direction: ${windDir ?? 'N/A'} (${record.weatherData!['wind_deg'] ?? 'N/A'}°)'),
                          Text('Conditions: ${record.weatherData!['condition']}'),
                        ] else if (record.weatherStatus == 'pending')
                          const Text('Weather data syncing...', style: TextStyle(fontStyle: FontStyle.italic)),
                      ],

                      // ── Tab 1: Forensic Analysis ──
                      if (_selectedTab == 1) ...[
                        if (record.forensicNarrative != null) ...[
                          Text('Forensic Causation Analysis', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.withOpacity(0.2)),
                            ),
                            child: Text(record.forensicNarrative!, style: const TextStyle(fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                        ],
                        if (record.weatherData != null) ...[
                          VectorRadarMap(
                            latitude: record.latitude,
                            longitude: record.longitude,
                            windDeg: (record.weatherData!['wind_deg'] as num?)?.toDouble(),
                            windSpeed: (record.weatherData!['wind_speed'] as num?)?.toDouble(),
                            nearbySources: record.nearbySources,
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                        ],
                        if (record.nearbySources != null && record.nearbySources!.isNotEmpty) ...[
                          Text('Nearby Sources (2km)', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          ...record.nearbySources!.take(8).map((s) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              '${s['type']} — ${s['name']} (${s['distance_m']}m ${s['bearing_label']})',
                              style: const TextStyle(fontSize: 13),
                            ),
                          )),
                        ],
                      ],
                      const SizedBox(height: 16),

                      // AI Disclaimer Notice
                      Consumer<LanguageProvider>(
                        builder: (context, lang, child) {
                          return Center(
                            child: Text(
                              lang.t('ai_disclaimer'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade500,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 95), // Generous space so FAB never covers disclaimer
                    ],
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: Colors.green.shade800,
            foregroundColor: Colors.white,
            elevation: 4,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Ask Agronomist'),
            onPressed: () => AgronomistChatSheet.show(context, record),
          ),
        );
      },
    );
  }

  Widget _buildSeverityBadge(BuildContext context, String level, dynamic riskScore, String? spreadRisk) {
    final color = level == 'Critical' ? Colors.red
        : level == 'Severe' ? Colors.orange
        : level == 'Moderate' ? Colors.amber.shade700
        : Colors.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text('Severity: ', style: Theme.of(context).textTheme.titleMedium),
          Text(level, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
          if (riskScore != null) ...[
            const SizedBox(width: 8),
            Text('(Risk: ${(riskScore as num).toStringAsFixed(0)}/100)', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          ],
        ]),
        if (spreadRisk != null) ...[
          const SizedBox(height: 4),
          Text(spreadRisk, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
        ],
      ],
    );
  }
}
