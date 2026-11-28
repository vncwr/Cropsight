import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import '../models/crop_catalog.dart';
import '../storage/diagnosis_record.dart';
import '../storage/local_storage_service.dart';
import 'record_detail_screen.dart';
import 'theme/cropsight_theme.dart';
import 'tutorial_overlay.dart';
import 'widgets/cs_components.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'dashboard', 14, 15);
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: CropSightTheme.background,
      appBar: CsAppBar(title: lang.t('dashboard')),
      body: Consumer<LocalStorageService>(
        builder: (context, storage, child) {
          final records = storage.getRecords();

          if (records.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.analytics_outlined,
                      size: 48,
                      color: CropSightTheme.textHint,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      lang.t('no_records_dashboard'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: CropSightTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lang.t('no_records_dashboard_sub'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: CropSightTheme.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final stats = _computeStats(records, lang);
          final total = records.length;
          final byCrop = stats['byCrop'] as List<MapEntry<String, int>>;
          final byDisease = stats['byDisease'] as List<MapEntry<String, int>>;
          final bySeverity = stats['bySeverity'] as Map<String, int>;
          final alerts = stats['alerts'] as List<String>;
          final avgSeverity = stats['avgSeverity'] as String;
          final avgRisk = stats['avgRisk'] as int;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary stat cards (2x2 + spanning Avg Severity card)
                Container(
                  key: TutorialGuide.dashboardStatsKey,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _statCard(
                              icon: Icons.document_scanner,
                              value: '$total',
                              label: lang.t('total_scans'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _statCard(
                              icon: Icons.grass,
                              value: '${byCrop.length}',
                              label: lang.t('crops_monitored'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _statCard(
                              icon: Icons.bug_report,
                              value: '${byDisease.length}',
                              label: lang.t('diseases_found'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _statCard(
                              icon: Icons.analytics,
                              value: '${stats['avgConfidence']}%',
                              label: lang.t('avg_confidence'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: CropSightTheme.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 28,
                              color: CropSightTheme.textMuted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.t('avg_severity'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: CropSightTheme.textMuted,
                                    ),
                                  ),
                                  Text(
                                    lang.severityLabel(avgSeverity),
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: CropSightTheme.severityColor(
                                          avgSeverity),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${lang.t('risk')} $avgRisk/100',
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
                ),

                // Scans by Crop
                const SizedBox(height: 28),
                CsSectionTitle(lang.t('scans_by_crop')),
                _barCard(
                  children: byCrop.map((entry) {
                    final crop = CropCatalog.cropById(entry.key);
                    final pct = ((entry.value / total) * 100).round();
                    final label =
                        '${crop.label(lang.isTagalog)}${crop.isBeta ? ' (beta)' : ''}';
                    return _progressBarRow(
                      label: label,
                      value: entry.value,
                      pct: pct,
                      color: CropSightTheme.brand,
                    );
                  }).toList(),
                ),

                // Disease Frequency
                if (byDisease.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  CsSectionTitle(lang.t('disease_frequency')),
                  _barCard(
                    children: byDisease.map((entry) {
                      final disease = CropCatalog.diseaseById(entry.key);
                      final crop = CropCatalog.cropById(disease?.cropId);
                      final pct = ((entry.value / total) * 100).round();
                      final label =
                          '${disease?.nameEn ?? entry.key} · ${crop.label(lang.isTagalog)}';
                      return _progressBarRow(
                        label: label,
                        value: entry.value,
                        pct: pct,
                        color: CropSightTheme.brandBarSecondary,
                      );
                    }).toList(),
                  ),
                ],

                // Severity Distribution
                const SizedBox(height: 28),
                CsSectionTitle(lang.t('severity_distribution')),
                _barCard(
                  children: [
                    'Critical',
                    'Severe',
                    'Moderate',
                    'Mild',
                    if ((bySeverity['Healthy'] ?? 0) > 0) 'Healthy',
                  ].map((s) {
                    final count = bySeverity[s] ?? 0;
                    final pct = ((count / total) * 100).round();
                    return _progressBarRow(
                      label: lang.severityLabel(s),
                      value: count,
                      pct: pct,
                      color: CropSightTheme.severityColor(s),
                    );
                  }).toList(),
                ),

                // Alerts
                if (alerts.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  CsSectionTitle(lang.t('alerts')),
                  ...alerts.map(
                    (alert) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF9800).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFF9800).withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning,
                            size: 22,
                            color: Color(0xFFFF9800),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              alert,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.35,
                                color: CropSightTheme.textBody,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Recent Activity Timeline
                const SizedBox(height: 28),
                CsSectionTitle(lang.t('recent_activity')),
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: CropSightTheme.brandBorderSoft,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Column(
                    children: records.take(8).map((r) {
                      final severity =
                          (r.severityData?['level'] as String?) ?? 'Moderate';
                      final crop = CropCatalog.cropForRecord(
                        cropType: r.cropType,
                        diseaseClass: r.diseaseClass,
                      );
                      final formattedDate = DateFormat('MMM d, yyyy • h:mm a')
                          .format(r.timestamp.toLocal());

                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RecordDetailScreen(recordId: r.id),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 4, 8, 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Transform.translate(
                                offset: const Offset(-7, 4),
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color:
                                        CropSightTheme.severityColor(severity),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: CropSightTheme.background,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w500,
                                          color: CropSightTheme.textPrimary,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: lang
                                                .diseaseName(r.diseaseClass),
                                          ),
                                          TextSpan(
                                            text:
                                                ' · ${crop.label(lang.isTagalog)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.normal,
                                              color: CropSightTheme.brand,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Wrap(
                                      spacing: 8,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          formattedDate,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: CropSightTheme.textMuted,
                                          ),
                                        ),
                                        CsSeverityBadge(severity: severity),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Map<String, dynamic> _computeStats(
    List<DiagnosisRecord> records,
    LanguageProvider lang,
  ) {
    final cropCount = <String, int>{};
    final diseaseCount = <String, int>{};
    final severityCount = <String, int>{
      'Critical': 0,
      'Severe': 0,
      'Moderate': 0,
      'Mild': 0,
      'Healthy': 0,
    };
    double totalConfidence = 0;
    double totalRisk = 0;

    for (final r in records) {
      final crop = CropCatalog.cropForRecord(
        cropType: r.cropType,
        diseaseClass: r.diseaseClass,
      );
      cropCount[crop.id] = (cropCount[crop.id] ?? 0) + 1;

      final isHealthy = CropCatalog.isHealthyClass(r.diseaseClass);
      if (!isHealthy) {
        final canonicalId =
            CropCatalog.diseaseById(r.diseaseClass)?.id ?? r.diseaseClass;
        diseaseCount[canonicalId] = (diseaseCount[canonicalId] ?? 0) + 1;
      }
      totalConfidence += r.confidence;

      final severity = (r.severityData?['level'] as String?) ??
          (isHealthy ? 'Healthy' : 'Moderate');
      if (severityCount.containsKey(severity)) {
        severityCount[severity] = severityCount[severity]! + 1;
      }

      final risk = (r.severityData?['riskScore'] as num?)?.toDouble() ??
          (severity == 'Critical'
              ? 85.0
              : severity == 'Severe'
                  ? 70.0
                  : severity == 'Moderate'
                      ? 52.0
                      : severity == 'Healthy'
                          ? 0.0
                          : 25.0);
      totalRisk += risk;
    }

    final byCrop = cropCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final byDisease = diseaseCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final avgRiskVal = totalRisk / records.length;
    final avgSeverity = avgRiskVal >= 80
        ? 'Critical'
        : avgRiskVal >= 60
            ? 'Severe'
            : avgRiskVal >= 40
                ? 'Moderate'
                : avgRiskVal > 0
                    ? 'Mild'
                    : 'Healthy';

    final alerts = <String>[];
    final now = DateTime.now();
    final recent30 = records
        .where((r) => now.difference(r.timestamp).inDays <= 30)
        .toList();

    if (byDisease.isNotEmpty) {
      final top = byDisease.first;
      final recentTopCount = recent30.where((r) {
        final cid = CropCatalog.diseaseById(r.diseaseClass)?.id ?? r.diseaseClass;
        return cid == top.key;
      }).length;
      if (recentTopCount >= 2) {
        final disease = CropCatalog.diseaseById(top.key);
        final crop = CropCatalog.cropById(disease?.cropId);
        alerts.add(
          '${disease?.nameEn ?? top.key} (${crop.nameEn}) detected $recentTopCount times in the last 30 days — possible recurring issue',
        );
      }
    }

    final urgent =
        (severityCount['Critical'] ?? 0) + (severityCount['Severe'] ?? 0);
    if (urgent > 0) {
      alerts.add(
        '$urgent critical/severe diagnosis(es) recorded — immediate attention recommended',
      );
    }

    return {
      'byCrop': byCrop,
      'byDisease': byDisease,
      'bySeverity': severityCount,
      'avgConfidence': ((totalConfidence / records.length) * 100).round(),
      'avgRisk': avgRiskVal.round(),
      'avgSeverity': avgSeverity,
      'alerts': alerts,
    };
  }

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CropSightTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 28, color: CropSightTheme.textMuted),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: CropSightTheme.textPrimary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: CropSightTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CropSightTheme.border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      ),
    );
  }

  Widget _progressBarRow({
    required String label,
    required int value,
    required int pct,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: CropSightTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$value ($pct%)',
              style: const TextStyle(
                fontSize: 13.5,
                color: CropSightTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 8,
            child: LinearProgressIndicator(
              value: (pct / 100.0).clamp(0.0, 1.0),
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
  }
}
