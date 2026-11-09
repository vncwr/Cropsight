import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../storage/local_storage_service.dart';
import '../storage/diagnosis_record.dart';
import 'tutorial_overlay.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'dashboard', 14, 15);
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: Consumer<LocalStorageService>(
        builder: (context, storage, child) {
          final records = storage.getRecords();

          if (records.isEmpty) {
            return const Center(child: Text('No diagnosis records yet.\nStart scanning crops to build your dashboard.', textAlign: TextAlign.center));
          }

          final stats = _computeStats(records);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary cards (Spotlight Target)
                Container(
                  key: TutorialGuide.dashboardStatsKey,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _statCard(context, 'Total Scans', '${stats['totalScans']}', Icons.document_scanner),
                          const SizedBox(width: 12),
                          _statCard(context, 'Diseases Found', '${stats['uniqueDiseases']}', Icons.bug_report),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _statCard(context, 'Avg Confidence', '${stats['avgConfidence']}%', Icons.analytics),
                          const SizedBox(width: 12),
                          _statCard(context, 'Avg Severity', '${stats['avgSeverity']}', Icons.warning_amber),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Disease breakdown
                Text('Disease Frequency', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...(_buildDiseaseBreakdown(context, stats['diseaseCount'] as Map<String, int>, stats['totalScans'] as int)),

                const SizedBox(height: 24),

                // Severity distribution
                Text('Severity Distribution', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...(_buildSeverityBreakdown(context, stats['severityCount'] as Map<String, int>, stats['totalScans'] as int)),

                const SizedBox(height: 24),

                // Alerts
                if ((stats['alerts'] as List).isNotEmpty) ...[
                  Text('Alerts', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ...(stats['alerts'] as List<String>).map((alert) => Card(
                    color: Colors.orange.shade50,
                    child: ListTile(
                      leading: const Icon(Icons.warning, color: Colors.orange),
                      title: Text(alert, style: const TextStyle(fontSize: 13)),
                    ),
                  )),
                ],

                const SizedBox(height: 24),

                // Recent timeline
                Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...records.take(10).map((r) => _timelineItem(context, r)),
              ],
            ),
          );
        },
      ),
    );
  }

  Map<String, dynamic> _computeStats(List<DiagnosisRecord> records) {
    final diseaseCount = <String, int>{};
    final severityCount = <String, int>{'Critical': 0, 'Severe': 0, 'Moderate': 0, 'Mild': 0};
    double totalConfidence = 0;
    final alerts = <String>[];

    for (final r in records) {
      diseaseCount[r.diseaseClass] = (diseaseCount[r.diseaseClass] ?? 0) + 1;
      totalConfidence += r.confidence;

      final severity = r.severityData?['level'] as String?;
      if (severity != null && severityCount.containsKey(severity)) {
        severityCount[severity] = severityCount[severity]! + 1;
      }
    }

    // Generate alerts
    final now = DateTime.now();
    final recentRecords = records.where((r) => now.difference(r.timestamp).inDays <= 30).toList();

    for (final entry in diseaseCount.entries) {
      final recentCount = recentRecords.where((r) => r.diseaseClass == entry.key).length;
      if (recentCount >= 3) {
        alerts.add('${entry.key} detected $recentCount times in the last 30 days — possible recurring issue');
      }
    }

    final criticalCount = severityCount['Critical']! + severityCount['Severe']!;
    if (criticalCount > 0) {
      alerts.add('$criticalCount critical/severe diagnosis(es) recorded — immediate attention recommended');
    }

    // Determine most common severity
    String avgSeverity = 'N/A';
    int maxSevCount = 0;
    severityCount.forEach((key, value) {
      if (value > maxSevCount) {
        maxSevCount = value;
        avgSeverity = key;
      }
    });

    return {
      'totalScans': records.length,
      'uniqueDiseases': diseaseCount.keys.length,
      'avgConfidence': (totalConfidence / records.length * 100).toStringAsFixed(0),
      'avgSeverity': avgSeverity,
      'diseaseCount': diseaseCount,
      'severityCount': severityCount,
      'alerts': alerts,
    };
  }

  Widget _statCard(BuildContext context, String label, String value, IconData icon) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 28, color: Colors.grey),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.headlineSmall),
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDiseaseBreakdown(BuildContext context, Map<String, int> counts, int total) {
    return counts.entries.map((entry) {
      final percentage = total > 0 ? entry.value / total : 0.0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(entry.key, style: const TextStyle(fontSize: 14)),
                Text('${entry.value} (${(percentage * 100).toStringAsFixed(0)}%)',
                  style: TextStyle(fontSize: 13, color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey[200],
              color: Colors.green[700],
              minHeight: 8,
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildSeverityBreakdown(BuildContext context, Map<String, int> counts, int total) {
    final colors = {
      'Critical': Colors.red[400]!,
      'Severe': Colors.orange[400]!,
      'Moderate': Colors.amber[400]!,
      'Mild': Colors.green[400]!,
    };

    return counts.entries.where((e) => e.value > 0).map((entry) {
      final percentage = total > 0 ? entry.value / total : 0.0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(entry.key, style: const TextStyle(fontSize: 14)),
                Text('${entry.value}', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey[200],
              color: colors[entry.key] ?? Colors.grey,
              minHeight: 8,
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _timelineItem(BuildContext context, DiagnosisRecord record) {
    final severity = record.severityData?['level'] ?? '';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        dense: true,
        title: Text(record.diseaseClass),
        subtitle: Text(record.timestamp.toLocal().toString().split('.')[0]),
        trailing: Text(severity, style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: severity == 'Critical' ? Colors.red
              : severity == 'Severe' ? Colors.orange
              : severity == 'Moderate' ? Colors.amber[700]
              : Colors.green,
        )),
      ),
    );
  }
}
