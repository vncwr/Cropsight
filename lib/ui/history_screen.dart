import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import '../models/crop_catalog.dart';
import '../storage/diagnosis_record.dart';
import '../storage/local_storage_service.dart';
import '../utils/platform_media.dart';
import 'record_detail_screen.dart';
import 'theme/cropsight_theme.dart';
import 'tutorial_overlay.dart';
import 'widgets/cs_components.dart';
import 'widgets/sync_status_badge.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCropFilter = 'All';
  String _selectedDiseaseFilter = 'All';
  String _selectedSeverityFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DiagnosisRecord record,
    LocalStorageService storage,
    LanguageProvider lang,
  ) async {
    final diseaseName = lang.diseaseName(record.diseaseClass);
    final severity = (record.severityData?['level'] as String?) ?? 'Moderate';
    final formattedDate =
        DateFormat('MMM d, yyyy • h:mm a').format(record.timestamp.toLocal());

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: CropSightTheme.dialogSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.delete_outline,
                  size: 28,
                  color: CropSightTheme.danger,
                ),
                const SizedBox(height: 14),
                Text(
                  lang.t('delete_title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    height: 1.27,
                    color: CropSightTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CropSightTheme.border),
                  ),
                  child: Row(
                    children: [
                      _recordAvatar(record, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              diseaseName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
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
                const SizedBox(height: 16),
                Text(
                  lang.t('delete_body'),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Color(0xFF424242),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(false),
                      style: TextButton.styleFrom(
                        foregroundColor: CropSightTheme.brand,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        lang.t('cancel'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: CropSightTheme.danger,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        lang.t('delete'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true) {
      await storage.deleteRecord(record.id);
      if (context.mounted) {
        showCsToast(context, lang.t('deleted_toast'));
      }
    }
  }

  Widget _recordAvatar(DiagnosisRecord record, {double size = 48}) {
    final exists = mediaExists(record.imagePath, record.imageBytes);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: CropSightTheme.brandSoft, width: 2),
        color: CropSightTheme.surfaceSubtle,
      ),
      clipBehavior: Clip.antiAlias,
      child: exists
          ? buildMediaImage(
              imagePath: record.imagePath,
              imageBytes: record.imageBytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
            )
          : const Icon(
              Icons.image_not_supported,
              size: 20,
              color: CropSightTheme.textHint,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'history', 12, 13);
    final lang = Provider.of<LanguageProvider>(context);

    final availableDiseases = CropCatalog.diseasesForCrop(_selectedCropFilter);
    final validDiseaseIds = availableDiseases.map((d) => d.id).toSet();
    final effectiveDiseaseFilter = _selectedDiseaseFilter == 'All' ||
            validDiseaseIds.contains(_selectedDiseaseFilter)
        ? _selectedDiseaseFilter
        : 'All';

    return Scaffold(
      backgroundColor: CropSightTheme.background,
      appBar: CsAppBar(title: lang.t('diagnosis_history')),
      body: Consumer<LocalStorageService>(
        builder: (context, storage, child) {
          final allRecords = storage.getRecords();

          final filteredRecords = allRecords.where((record) {
            final crop = CropCatalog.cropForRecord(
              cropType: record.cropType,
              diseaseClass: record.diseaseClass,
            );
            final diseaseInfo = CropCatalog.diseaseById(record.diseaseClass);
            final severity =
                (record.severityData?['level'] as String?) ?? 'Moderate';
            final dateStr = DateFormat('MMM d, yyyy h:mm a')
                .format(record.timestamp.toLocal());

            final haystack = [
              record.diseaseClass,
              diseaseInfo?.nameEn ?? '',
              diseaseInfo?.nameTl ?? '',
              crop.nameEn,
              crop.nameTl,
              dateStr,
              severity,
            ].join(' ').toLowerCase();

            final matchesSearch = _searchQuery.isEmpty ||
                haystack.contains(_searchQuery.toLowerCase());
            final matchesCrop = _selectedCropFilter == 'All' ||
                crop.id == _selectedCropFilter;
            final canonicalDiseaseId = diseaseInfo?.id ?? record.diseaseClass;
            final matchesDisease = effectiveDiseaseFilter == 'All' ||
                canonicalDiseaseId == effectiveDiseaseFilter;
            final matchesSeverity = _selectedSeverityFilter == 'All' ||
                severity == _selectedSeverityFilter;

            return matchesSearch &&
                matchesCrop &&
                matchesDisease &&
                matchesSeverity;
          }).toList();

          return Column(
            children: [
              // Search, Crop Chips, and Dropdown Filters Panel
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: CropSightTheme.surfaceSubtle,
                  border: Border(
                    bottom: BorderSide(color: CropSightTheme.border),
                  ),
                ),
                child: Column(
                  children: [
                    // Search bar
                    Container(
                      key: TutorialGuide.historyFilterKey,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: CropSightTheme.border),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search,
                            size: 20,
                            color: CropSightTheme.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              style: const TextStyle(fontSize: 14),
                              decoration: InputDecoration(
                                hintText: lang.t('search_hint'),
                                hintStyle: const TextStyle(
                                  color: CropSightTheme.textHint,
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (val) =>
                                  setState(() => _searchQuery = val),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: const Icon(
                                Icons.close,
                                size: 18,
                                color: CropSightTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Horizontal Crop Filter Chips
                    SizedBox(
                      height: 32,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _cropFilterChip(
                            label: lang.t('all_crops'),
                            active: _selectedCropFilter == 'All',
                            onTap: () => setState(() {
                              _selectedCropFilter = 'All';
                              _selectedDiseaseFilter = 'All';
                            }),
                          ),
                          ...CropCatalog.crops.map(
                            (c) => Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _cropFilterChip(
                                label: c.label(lang.isTagalog),
                                active: _selectedCropFilter == c.id,
                                onTap: () => setState(() {
                                  _selectedCropFilter = c.id;
                                  _selectedDiseaseFilter = 'All';
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Disease + Severity dropdowns
                    Row(
                      children: [
                        Text(
                          lang.t('filter_label'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: CropSightTheme.textBody,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _styledDropdown(
                            value: effectiveDiseaseFilter,
                            items: [
                              DropdownMenuItem(
                                value: 'All',
                                child: Text(
                                  lang.t('all_diseases'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ...availableDiseases.map(
                                (d) => DropdownMenuItem(
                                  value: d.id,
                                  child: Text(
                                    d.filterLabel,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) => setState(
                              () => _selectedDiseaseFilter = val ?? 'All',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _styledDropdown(
                            value: _selectedSeverityFilter,
                            items: [
                              DropdownMenuItem(
                                value: 'All',
                                child: Text(
                                  lang.t('all_severities'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              for (final sev in [
                                'Critical',
                                'Severe',
                                'Moderate',
                                'Mild',
                                'Healthy',
                              ])
                                DropdownMenuItem(
                                  value: sev,
                                  child: Text(
                                    lang.severityLabel(sev),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (val) => setState(
                              () => _selectedSeverityFilter = val ?? 'All',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Records List or Empty State
              Expanded(
                child: filteredRecords.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off,
                                size: 46,
                                color: CropSightTheme.textHint,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                allRecords.isEmpty
                                    ? lang.t('no_records')
                                    : lang.t('no_matching'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: CropSightTheme.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.white,
                        child: ListView.separated(
                          itemCount: filteredRecords.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            thickness: 1,
                            color: CropSightTheme.divider,
                          ),
                          itemBuilder: (context, index) {
                            final record = filteredRecords[index];
                            final crop = CropCatalog.cropForRecord(
                              cropType: record.cropType,
                              diseaseClass: record.diseaseClass,
                            );
                            final severity =
                                (record.severityData?['level'] as String?) ??
                                    'Moderate';
                            final formattedDate =
                                DateFormat('MMM d, yyyy • h:mm a')
                                    .format(record.timestamp.toLocal());

                            return InkWell(
                              key: index == 0
                                  ? TutorialGuide.historyFirstRecordKey
                                  : null,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        RecordDetailScreen(recordId: record.id),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    16, 12, 8, 12),
                                child: Row(
                                  children: [
                                    _recordAvatar(record, size: 48),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      CropSightTheme.brandSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  crop
                                                      .label(lang.isTagalog)
                                                      .toUpperCase(),
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 0.4,
                                                    color: CropSightTheme.brand,
                                                  ),
                                                ),
                                              ),
                                              if (record.weatherStatus !=
                                                      'pending' ||
                                                  record.summaryStatus !=
                                                      'pending') ...[
                                                const SizedBox(width: 6),
                                                SyncStatusBadge(
                                                  weatherStatus:
                                                      record.weatherStatus,
                                                  summaryStatus:
                                                      record.summaryStatus,
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            lang.diseaseName(
                                                record.diseaseClass),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              color: CropSightTheme.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                formattedDate,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      CropSightTheme.textMuted,
                                                ),
                                              ),
                                              CsSeverityBadge(
                                                severity: severity,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 22,
                                        color: CropSightTheme.textMuted,
                                      ),
                                      hoverColor: CropSightTheme.dangerHover,
                                      tooltip: lang.t('delete'),
                                      onPressed: () => _confirmDelete(
                                        context,
                                        record,
                                        storage,
                                        lang,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _cropFilterChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? CropSightTheme.brand : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: active ? null : Border.all(color: CropSightTheme.border),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: active ? Colors.white : const Color(0xFF424242),
            ),
          ),
        ),
      ),
    );
  }

  Widget _styledDropdown({
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CropSightTheme.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.arrow_drop_down,
            color: CropSightTheme.textSecondary,
          ),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: CropSightTheme.textPrimary,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
