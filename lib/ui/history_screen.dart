import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../storage/local_storage_service.dart';
import '../storage/diagnosis_record.dart';
import 'record_detail_screen.dart';
import 'widgets/sync_status_badge.dart';
import '../localization/language_provider.dart';
import 'tutorial_overlay.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _searchQuery = '';
  String _selectedDiseaseFilter = 'All';
  String _selectedSeverityFilter = 'All';

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'history', 12, 13);
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('diagnosis_history')),
      ),
      body: Consumer<LocalStorageService>(
        builder: (context, storage, child) {
          final allRecords = storage.getRecords();

          if (allRecords.isEmpty) {
            return Center(child: Text(lang.t('no_records')));
          }

          // Filter records
          final filteredRecords = allRecords.where((record) {
            // Search query filter (matches disease class or localized name)
            final localizedName = lang.diseaseName(record.diseaseClass).toLowerCase();
            final matchesSearch = _searchQuery.isEmpty ||
                record.diseaseClass.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                localizedName.contains(_searchQuery.toLowerCase());

            // Disease category filter
            final matchesDisease = _selectedDiseaseFilter == 'All' ||
                record.diseaseClass == _selectedDiseaseFilter;

            // Severity filter
            final recSeverity = record.severityData?['level'] as String? ?? 'Moderate';
            final matchesSeverity = _selectedSeverityFilter == 'All' ||
                recSeverity == _selectedSeverityFilter;

            return matchesSearch && matchesDisease && matchesSeverity;
          }).toList();

          return Column(
            children: [
              // Search & Filter Header
              Container(
                key: TutorialGuide.historyFilterKey,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.grey.shade100,
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search diagnoses, dates...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () => setState(() => _searchQuery = ''),
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 8),
                    // Filter Chips Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text('Filter: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 4),
                          DropdownButton<String>(
                            value: _selectedDiseaseFilter,
                            underline: const SizedBox(),
                            style: const TextStyle(fontSize: 12, color: Colors.black87),
                            items: const [
                              DropdownMenuItem(value: 'All', child: Text('All Diseases')),
                              DropdownMenuItem(value: 'Bacterialblight', child: Text('Bacterial Blight')),
                              DropdownMenuItem(value: 'Brownspot', child: Text('Brown Spot')),
                              DropdownMenuItem(value: 'Leafsmut', child: Text('Leaf Smut')),
                            ],
                            onChanged: (val) => setState(() => _selectedDiseaseFilter = val!),
                          ),
                          const SizedBox(width: 12),
                          DropdownButton<String>(
                            value: _selectedSeverityFilter,
                            underline: const SizedBox(),
                            style: const TextStyle(fontSize: 12, color: Colors.black87),
                            items: const [
                              DropdownMenuItem(value: 'All', child: Text('All Severities')),
                              DropdownMenuItem(value: 'Critical', child: Text('Critical')),
                              DropdownMenuItem(value: 'Severe', child: Text('Severe')),
                              DropdownMenuItem(value: 'Moderate', child: Text('Moderate')),
                              DropdownMenuItem(value: 'Mild', child: Text('Mild')),
                            ],
                            onChanged: (val) => setState(() => _selectedSeverityFilter = val!),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Records List
              Expanded(
                child: filteredRecords.isEmpty
                    ? const Center(
                        child: Text(
                          'No records match your filters.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredRecords.length,
                        itemBuilder: (context, index) {
                          final record = filteredRecords[index];
                          final severity = record.severityData?['level'] as String? ?? 'Moderate';
                          final sevColor = severity == 'Critical'
                              ? Colors.red
                              : severity == 'Severe'
                                  ? Colors.orange
                                  : severity == 'Moderate'
                                      ? Colors.amber.shade700
                                      : Colors.green;

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundImage: File(record.imagePath).existsSync()
                                  ? FileImage(File(record.imagePath))
                                  : null,
                              child: !File(record.imagePath).existsSync()
                                  ? const Icon(Icons.image_not_supported)
                                  : null,
                            ),
                            title: Text(lang.diseaseName(record.diseaseClass)),
                            subtitle: Row(
                              children: [
                                Text(record.timestamp.toLocal().toString().split('.')[0],
                                    style: const TextStyle(fontSize: 12)),
                                const SizedBox(width: 8),
                                Text(
                                  severity,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: sevColor,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (record.weatherStatus != 'pending' || record.summaryStatus != 'pending')
                                  SyncStatusBadge(
                                    weatherStatus: record.weatherStatus,
                                    summaryStatus: record.summaryStatus,
                                  ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RecordDetailScreen(recordId: record.id),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
