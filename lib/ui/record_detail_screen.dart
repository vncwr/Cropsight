import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import '../storage/local_storage_service.dart';
import 'pdf_preview_screen.dart';
import 'theme/cropsight_theme.dart';
import 'tutorial_overlay.dart';
import 'widgets/agronomist_chat_sheet.dart';
import 'widgets/cs_components.dart';
import 'widgets/diagnosis_view.dart';

class RecordDetailScreen extends StatelessWidget {
  final String recordId;

  const RecordDetailScreen({super.key, required this.recordId});

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'detail', 13, 14);
    final lang = Provider.of<LanguageProvider>(context);

    return Consumer<LocalStorageService>(
      builder: (context, storage, child) {
        final record = storage.getRecord(recordId);
        if (record == null) {
          return Scaffold(
            backgroundColor: CropSightTheme.background,
            appBar: const CsAppBar(title: 'Record Not Found'),
            body: const Center(
              child: Text('This record has been deleted or is unavailable.'),
            ),
          );
        }

        return Scaffold(
          backgroundColor: CropSightTheme.background,
          appBar: CsAppBar(
            title: lang.t('diagnosis_details'),
            trailing: CsIconButton(
              key: TutorialGuide.detailPdfBtnKey,
              icon: Icons.picture_as_pdf,
              tooltip: lang.t('export_pdf'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PdfPreviewScreen(record: record),
                  ),
                );
              },
            ),
          ),
          body: DiagnosisView(
            record: record,
            mode: DiagnosisViewMode.detail,
          ),
          floatingActionButton: AskAgronomistFab(
            onPressed: () => AgronomistChatSheet.show(context, record),
          ),
        );
      },
    );
  }
}
