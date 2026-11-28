import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../localization/language_provider.dart';
import '../../models/crop_catalog.dart';
import '../../storage/diagnosis_record.dart';
import '../../sync/llm_service.dart';
import '../theme/cropsight_theme.dart';

class AgronomistChatSheet extends StatefulWidget {
  final DiagnosisRecord record;

  const AgronomistChatSheet({super.key, required this.record});

  static void show(BuildContext context, DiagnosisRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.40),
      builder: (context) => AgronomistChatSheet(record: record),
    );
  }

  @override
  State<AgronomistChatSheet> createState() => _AgronomistChatSheetState();
}

class _AgronomistChatSheetState extends State<AgronomistChatSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final LLMService _llmService = LLMService();

  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lang = Provider.of<LanguageProvider>(context, listen: false);
      final disease = lang.diseaseName(widget.record.diseaseClass);
      final crop = CropCatalog.cropForRecord(
        cropType: widget.record.cropType,
        diseaseClass: widget.record.diseaseClass,
      );
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': lang.isTagalog
              ? 'Kumusta! Ako si CropSight Agronomist. Hawak ko ang buong detalye ng panahon at pagsusuri para sa $disease sa iyong ${crop.nameTl}. Ano ang nais mong itanong?'
              : 'Hello! I am your CropSight Agronomist. I have the full environmental and diagnosis context for this $disease record (${crop.nameEn}). What would you like to ask?',
        });
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String text) async {
    final query = text.trim();
    if (query.isEmpty || _isLoading) return;

    _controller.clear();
    setState(() {
      _messages.add({'role': 'user', 'content': query});
      _isLoading = true;
    });
    _scrollToBottom();

    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final history = _messages
        .sublist(0, _messages.length - 1)
        .map((m) => {'role': m['role']!, 'content': m['content']!})
        .toList();

    final reply = await _llmService.chatWithAgronomist(
      record: widget.record,
      conversationHistory: history,
      userQuestion: query,
      language: lang.language,
    );

    if (mounted) {
      setState(() {
        _messages.add({'role': 'assistant', 'content': reply});
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final crop = CropCatalog.cropForRecord(
      cropType: widget.record.cropType,
      diseaseClass: widget.record.diseaseClass,
    );

    final quickPrompts = lang.isTagalog
        ? [
            'Ano ang mabisang gamot dito?',
            'Mabilis ba itong kumalat?',
            'Maapektuhan ba ang aking ani?',
            'Paano maiiwasan sa susunod?',
          ]
        : [
            'What is the best treatment?',
            'How fast will it spread?',
            'Will this affect my yield?',
            'How to prevent recurrence?',
          ];

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFBDBDBD),
              borderRadius: BorderRadius.circular(999),
            ),
          ),

          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: CropSightTheme.divider)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: CropSightTheme.brandSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: CropSightTheme.brand,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CropSight Field Agronomist',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: CropSightTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Context: ${lang.diseaseName(widget.record.diseaseClass)} · ${crop.label(lang.isTagalog)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CropSightTheme.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 22,
                    color: CropSightTheme.textSecondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Message list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isLoading && index == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: CropSightTheme.surfaceSubtle,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(14),
                          topRight: Radius.circular(14),
                          bottomRight: Radius.circular(14),
                          bottomLeft: Radius.circular(4),
                        ),
                        border: Border.all(color: CropSightTheme.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: CropSightTheme.brand,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            lang.isTagalog
                                ? 'Sumasagot ang Agronomist...'
                                : 'Agronomist is typing...',
                            style: const TextStyle(
                              fontSize: 12,
                              color: CropSightTheme.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width *
                          (isUser ? 0.80 : 0.85),
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? CropSightTheme.brandMid
                          : CropSightTheme.surfaceSubtle,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(14),
                        topRight: const Radius.circular(14),
                        bottomLeft: Radius.circular(isUser ? 14 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 14),
                      ),
                      border: isUser
                          ? null
                          : Border.all(color: CropSightTheme.border),
                    ),
                    child: Text(
                      msg['content'] ?? '',
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: isUser ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Quick prompt chips
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: quickPrompts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => _sendMessage(quickPrompts[index]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: CropSightTheme.brandSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: CropSightTheme.brandBorder),
                    ),
                    child: Center(
                      child: Text(
                        quickPrompts[index],
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: CropSightTheme.brandDark,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Input Bar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: CropSightTheme.divider)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendMessage,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: lang.isTagalog
                            ? 'Magtanong tungkol sa sakit na ito...'
                            : 'Ask a question about this diagnosis...',
                        hintStyle: const TextStyle(
                          color: CropSightTheme.textHint,
                          fontSize: 13.5,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        filled: true,
                        fillColor: CropSightTheme.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: CropSightTheme.brandBorder,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      icon: const Icon(
                        Icons.send_rounded,
                        color: CropSightTheme.brand,
                      ),
                      onPressed: _isLoading
                          ? null
                          : () => _sendMessage(_controller.text),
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
}
