import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../diagnosis/severity_service.dart';
import '../../localization/language_provider.dart';
import '../../models/crop_catalog.dart';
import '../../storage/diagnosis_record.dart';
import '../theme/cropsight_theme.dart';
import '../tutorial_overlay.dart';
import 'confidence_indicator.dart';
import 'cs_components.dart';
import 'lesion_attention_viewer.dart';
import 'vector_radar_map.dart';

enum DiagnosisViewMode { result, detail }

class DiagnosisView extends StatefulWidget {
  final DiagnosisRecord record;
  final DiagnosisViewMode mode;
  final String? treatmentText;
  final String? secondaryDiseaseClass;
  final double? secondaryConfidence;
  final bool isLoadingWeather;
  final bool isLoadingSeverity;
  final bool isLoadingSources;
  final bool isLoadingSummary;
  final bool isLoadingForensic;
  final bool isSaving;
  final VoidCallback? onSave;

  const DiagnosisView({
    super.key,
    required this.record,
    required this.mode,
    this.treatmentText,
    this.secondaryDiseaseClass,
    this.secondaryConfidence,
    this.isLoadingWeather = false,
    this.isLoadingSeverity = false,
    this.isLoadingSources = false,
    this.isLoadingSummary = false,
    this.isLoadingForensic = false,
    this.isSaving = false,
    this.onSave,
  });

  @override
  State<DiagnosisView> createState() => _DiagnosisViewState();
}

class _DiagnosisViewState extends State<DiagnosisView> {
  int _selectedTab = 0; // 0 = Treatment & Care, 1 = Forensic Analysis

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final record = widget.record;
    final diseaseInfo = CropCatalog.diseaseById(record.diseaseClass);
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final isBeta = record.isBetaModel || crop.isBeta;
    final diseaseDisplay = lang.diseaseName(record.diseaseClass);
    final treatment = widget.treatmentText ??
        record.treatmentText ??
        diseaseInfo?.defaultTreatment ??
        'No treatment info available.';

    final severityLevel = record.severityData?['level'] as String?;
    final riskScore = record.severityData?['riskScore'] as num?;
    final spreadRisk = record.severityData?['spreadRisk'] as String?;

    final formattedDate =
        DateFormat('MMM d, yyyy • h:mm a').format(record.timestamp.toLocal());

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Leaf photo with AI Attention Heatmap toggle
          LesionAttentionViewer(
            imagePath: record.imagePath,
            imageBytes: record.imageBytes,
            diseaseClass: record.diseaseClass,
            toggleButtonKey: widget.mode == DiagnosisViewMode.result
                ? TutorialGuide.resultsHeatmapKey
                : null,
          ),

          const SizedBox(height: 20),

          // 2. Disease, crop module badge, confidence & severity header
          Container(
            key: widget.mode == DiagnosisViewMode.result
                ? TutorialGuide.resultsHeaderKey
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: CropSightTheme.brandSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(crop.icon, size: 14, color: CropSightTheme.brand),
                          const SizedBox(width: 4),
                          Text(
                            '${crop.label(lang.isTagalog)} ${lang.t('module_suffix')}'
                                .toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              color: CropSightTheme.brand,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isBeta)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: CropSightTheme.betaBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          lang.t('beta_model'),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: CropSightTheme.betaText,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${diseaseInfo?.isHealthy == true ? lang.t('status') : lang.t('disease')}: $diseaseDisplay',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                    color: CropSightTheme.textPrimary,
                  ),
                ),
                if (diseaseInfo != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    diseaseInfo.pathogen,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: CropSightTheme.textMuted,
                    ),
                  ),
                ],
                if (widget.mode == DiagnosisViewMode.detail) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 14,
                            color: CropSightTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: CropSightTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (record.latitude != null && record.longitude != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 14,
                              color: CropSightTheme.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${record.latitude!.toStringAsFixed(4)}, ${record.longitude!.toStringAsFixed(4)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: CropSightTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                ConfidenceIndicator(confidence: record.confidence),
                if (widget.secondaryDiseaseClass != null &&
                    widget.secondaryConfidence != null &&
                    widget.secondaryDiseaseClass != record.diseaseClass) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 15,
                          color: Color(0xFFE65100),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            lang.isTagalog
                                ? 'Maaari ring suriin: ${lang.diseaseName(widget.secondaryDiseaseClass!)} (${(widget.secondaryConfidence! * 100).toStringAsFixed(0)}%)'
                                : 'Also consider: ${lang.diseaseName(widget.secondaryDiseaseClass!)} (${(widget.secondaryConfidence! * 100).toStringAsFixed(0)}%)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF5D4037),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  key: widget.mode == DiagnosisViewMode.result
                      ? TutorialGuide.resultsSeverityKey
                      : null,
                  child: _buildSeveritySection(
                    lang,
                    severityLevel,
                    riskScore,
                    spreadRisk,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. Two-tab segmented switcher
          Container(
            key: widget.mode == DiagnosisViewMode.result
                ? TutorialGuide.resultsTabsKey
                : null,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEEEE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _segmentTab(
                  index: 0,
                  label: lang.t('tab_treatment'),
                ),
                _segmentTab(
                  index: 1,
                  label: lang.t('tab_forensic'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 4. Tab content
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _selectedTab == 0
                ? _buildTreatmentTab(lang, record, treatment)
                : _buildForensicTab(lang, record),
          ),

          // 5. Save button (result mode only)
          if (widget.mode == DiagnosisViewMode.result && widget.onSave != null) ...[
            const SizedBox(height: 28),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                key: TutorialGuide.resultsSaveBtnKey,
                onPressed: widget.isSaving ? null : widget.onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: CropSightTheme.brand,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: const StadiumBorder(),
                ),
                icon: widget.isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save, size: 20),
                label: Text(
                  widget.isSaving
                      ? lang.t('saving')
                      : lang.t('save_to_records'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),
          Text(
            lang.t('ai_disclaimer'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontStyle: FontStyle.italic,
              color: CropSightTheme.textHint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentTab({required int index, required String label}) {
    final active = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: active ? CropSightTheme.brand : CropSightTheme.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSeveritySection(
    LanguageProvider lang,
    String? level,
    num? riskScore,
    String? spreadRisk,
  ) {
    if (widget.isLoadingSeverity) {
      return _loadingRow(lang.t('assessing_severity'));
    }
    if (level == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${lang.t('severity')}:',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: CropSightTheme.textPrimary,
              ),
            ),
            CsSeverityText(severity: level, fontSize: 16),
            if (riskScore != null)
              Text(
                '(${lang.t('risk')}: ${riskScore.round()}/100)',
                style: const TextStyle(
                  fontSize: 14,
                  color: CropSightTheme.textMuted,
                ),
              ),
          ],
        ),
        if (spreadRisk != null && spreadRisk.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            spreadRisk,
            style: const TextStyle(
              fontSize: 13,
              color: CropSightTheme.textMuted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTreatmentTab(
    LanguageProvider lang,
    DiagnosisRecord record,
    String treatment,
  ) {
    return Column(
      key: const ValueKey<int>(0),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.mode == DiagnosisViewMode.result) ...[
          Container(
            key: TutorialGuide.resultsTreatmentKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CsSectionTitle(lang.t('recommended_treatment')),
                Text(
                  treatment,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.6,
                    color: CropSightTheme.textBody,
                  ),
                ),
              ],
            ),
          ),
          const CsDivider(),
        ],

        CsSectionTitle(
          widget.mode == DiagnosisViewMode.result
              ? lang.t('ai_summary')
              : lang.t('ai_field_advice'),
          icon: Icons.auto_awesome,
        ),
        if (widget.isLoadingSummary)
          _loadingRow(lang.t('generating_summary'))
        else if (record.summaryText != null && record.summaryText!.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CropSightTheme.brand.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: CropSightTheme.brand.withValues(alpha: 0.30),
              ),
            ),
            child: Text(
              record.summaryText!,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: CropSightTheme.textBody,
              ),
            ),
          )
        else if (record.summaryStatus == 'pending')
          Text(
            lang.t('summary_syncing'),
            style: const TextStyle(
              fontStyle: FontStyle.italic,
              color: CropSightTheme.textMuted,
            ),
          ),

        if (widget.mode == DiagnosisViewMode.detail) ...[
          const SizedBox(height: 12),
          Text(
            treatment,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.6,
              color: CropSightTheme.textBody,
            ),
          ),
        ],

        const CsDivider(),

        // Weather 2x2 card grid
        Container(
          key: widget.mode == DiagnosisViewMode.result
              ? TutorialGuide.resultsWeatherKey
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CsSectionTitle(lang.t('weather_info')),
              if (widget.isLoadingWeather)
                _loadingRow(lang.t('fetching_weather'))
              else if (record.weatherData != null)
                _buildWeatherGrid(lang, record.weatherData!)
              else if (record.weatherStatus == 'pending')
                Text(
                  lang.t('weather_syncing'),
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: CropSightTheme.textMuted,
                  ),
                )
              else
                Text(
                  lang.t('weather_unavailable'),
                  style: const TextStyle(color: CropSightTheme.textHint),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWeatherGrid(
    LanguageProvider lang,
    Map<String, dynamic> weather,
  ) {
    final windDeg = weather['wind_deg'] as num?;
    final windDir = SeverityService.windDegToDirection(windDeg);
    final windSpeed = weather['wind_speed'] ?? 'N/A';
    final windText = windDeg != null
        ? '$windSpeed m/s, $windDir (${windDeg.round()}°)'
        : '$windSpeed m/s';

    final items = [
      (Icons.thermostat, lang.t('temp'), '${weather['temp'] ?? 'N/A'}°C'),
      (
        Icons.water_drop_outlined,
        lang.t('humidity'),
        '${weather['humidity'] ?? 'N/A'}%',
      ),
      (Icons.air, lang.t('wind'), windText),
      (
        Icons.wb_cloudy_outlined,
        lang.t('conditions'),
        '${weather['condition'] ?? 'N/A'}',
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, index) {
        final (icon, label, value) = items[index];
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: CropSightTheme.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 20, color: CropSightTheme.brand),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: CropSightTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                        color: CropSightTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildForensicTab(LanguageProvider lang, DiagnosisRecord record) {
    return Column(
      key: const ValueKey<int>(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CsSectionTitle(
          widget.mode == DiagnosisViewMode.result
              ? lang.t('forensic_analysis')
              : lang.t('forensic_causation'),
        ),
        if (widget.isLoadingForensic)
          _loadingRow(lang.t('generating_forensic'))
        else if (record.forensicNarrative != null &&
            record.forensicNarrative!.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFF9800).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFFFF9800).withValues(alpha: 0.22),
              ),
            ),
            child: Text(
              record.forensicNarrative!,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: CropSightTheme.textBody,
              ),
            ),
          )
        else
          Text(
            'Forensic narrative unavailable.',
            style: const TextStyle(color: CropSightTheme.textHint),
          ),

        const CsDivider(),

        CsSectionTitle(lang.t('radar_title')),
        VectorRadarMap(
          latitude: record.latitude,
          longitude: record.longitude,
          windDeg: (record.weatherData?['wind_deg'] as num?)?.toDouble(),
          windSpeed: (record.weatherData?['wind_speed'] as num?)?.toDouble(),
          nearbySources: record.nearbySources,
        ),

        const CsDivider(),

        CsSectionTitle(lang.t('nearby_sources')),
        if (widget.isLoadingSources)
          _loadingRow(lang.t('scanning_area'))
        else if (record.nearbySources == null || record.nearbySources!.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CropSightTheme.border),
            ),
            child: Text(
              lang.t('no_sources'),
              style: const TextStyle(
                fontSize: 13.5,
                color: CropSightTheme.textMuted,
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CropSightTheme.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: record.nearbySources!.take(8).length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                thickness: 1,
                color: CropSightTheme.divider,
              ),
              itemBuilder: (context, index) {
                final src = record.nearbySources![index];
                final type = (src['type'] ?? 'site').toString();
                final name = (src['name'] ?? 'Nearby site').toString();
                final dist = (src['distance_m'] as num?)?.round() ?? 0;
                final bearing = (src['bearing_label'] ?? '').toString();
                final style = _sourceBadgeStyle(type);

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: style.$1,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(style.$3, size: 20, color: style.$2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: CropSightTheme.textBody,
                                ),
                                children: [
                                  TextSpan(
                                    text: '${_formatSourceType(type)} — ',
                                    style: const TextStyle(
                                      color: CropSightTheme.textMuted,
                                    ),
                                  ),
                                  TextSpan(
                                    text: name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${NumberFormat.decimalPattern().format(dist)}m $bearing',
                              style: const TextStyle(
                                fontSize: 12,
                                color: CropSightTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  (Color, Color, IconData) _sourceBadgeStyle(String type) {
    switch (type) {
      case 'water_body':
      case 'waterway':
        return (
          const Color(0xFFE3F2FD),
          const Color(0xFF1E88E5),
          Icons.water,
        );
      case 'industrial':
      case 'waste_facility':
        return (
          const Color(0xFFFFF3E0),
          const Color(0xFFE65100),
          Icons.factory_outlined,
        );
      case 'major_road':
        return (
          const Color(0xFFF5F5F5),
          const Color(0xFF616161),
          Icons.alt_route,
        );
      case 'agricultural':
      case 'farmland':
      default:
        return (
          CropSightTheme.brandSoft,
          CropSightTheme.brand,
          Icons.agriculture,
        );
    }
  }

  String _formatSourceType(String type) {
    switch (type) {
      case 'water_body':
        return 'waterway';
      case 'agricultural':
        return 'farmland';
      case 'waste_facility':
        return 'waste site';
      case 'major_road':
        return 'road';
      default:
        return type;
    }
  }

  Widget _loadingRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: CropSightTheme.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: CropSightTheme.textSecondary,
                fontStyle: FontStyle.italic,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AskAgronomistFab extends StatelessWidget {
  final VoidCallback onPressed;
  final Key? fabKey;

  const AskAgronomistFab({
    super.key,
    required this.onPressed,
    this.fabKey,
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    return FloatingActionButton.extended(
      key: fabKey,
      backgroundColor: CropSightTheme.brand,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: const Icon(Icons.chat_bubble_outline, size: 22),
      label: Text(
        lang.t('ask_agronomist'),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      onPressed: onPressed,
    );
  }
}
