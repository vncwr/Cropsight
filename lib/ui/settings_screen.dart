import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import 'theme/cropsight_theme.dart';
import 'tutorial_overlay.dart';
import 'widgets/cs_components.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'settings', 15, 17);
    return Consumer<LanguageProvider>(
      builder: (context, lang, child) {
        return Scaffold(
          backgroundColor: CropSightTheme.background,
          appBar: CsAppBar(title: lang.t('settings')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              // Language section
              Container(
                key: TutorialGuide.settingsLangKey,
                padding: const EdgeInsets.only(top: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: CsSectionTitle(
                        lang.t('language'),
                        padding: const EdgeInsets.only(bottom: 2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        lang.t('language_desc'),
                        style: const TextStyle(
                          fontSize: 13,
                          color: CropSightTheme.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _langRadioRow(
                      title: 'English',
                      subtitle: lang.t('default_lang'),
                      selected: lang.language == 'en',
                      onTap: () => lang.setLanguage('en'),
                    ),
                    _langRadioRow(
                      title: 'Tagalog',
                      subtitle: 'Para sa mga magsasaka sa Pilipinas',
                      selected: lang.language == 'tl',
                      onTap: () => lang.setLanguage('tl'),
                    ),
                  ],
                ),
              ),

              const CsDivider(verticalMargin: 8),

              // Replay Interactive Tutorial
              InkWell(
                onTap: () async {
                  await TutorialGuide.resetTutorial();
                  if (context.mounted) {
                    final msg = lang.isTagalog
                        ? 'Na-reset na ang gabay! Bumalik sa Home upang magsimula.'
                        : 'Tutorial reset! Returning to Home to launch Kiko’s tour.';
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    showCsToast(context, msg);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: CropSightTheme.brand.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.explore_outlined,
                          color: CropSightTheme.brand,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.t('replay_tutorial'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: CropSightTheme.textPrimary,
                              ),
                            ),
                            Text(
                              lang.t('replay_tutorial_sub'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: CropSightTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.replay_rounded,
                        color: CropSightTheme.brand,
                      ),
                    ],
                  ),
                ),
              ),

              const CsDivider(verticalMargin: 8),

              // Engineering Credits & Academic Compliance Card
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: CropSightTheme.brandBorder),
                  boxShadow: [
                    BoxShadow(
                      color: CropSightTheme.brandDark.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CsLogo(size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'CropSight System',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: CropSightTheme.textPrimary,
                                ),
                              ),
                              Text(
                                'Edge-AI Agronomic Intelligence & Forensic Diagnostics',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.25,
                                  fontWeight: FontWeight.w500,
                                  color: CropSightTheme.brand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const CsDivider(verticalMargin: 16),

                    _sectionTag('LEAD ARCHITECT & DEVELOPER'),
                    const SizedBox(height: 6),
                    const Text(
                      'Vince Warren Pradas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: CropSightTheme.textPrimary,
                      ),
                    ),
                    const Text(
                      'System Architecture • Neural Model Integration • Forensic Vector Engine',
                      style: TextStyle(
                        fontSize: 12,
                        color: CropSightTheme.textMuted,
                      ),
                    ),

                    const SizedBox(height: 18),
                    _sectionTag('CORE DEVELOPMENT & RESEARCH TEAM'),
                    const SizedBox(height: 6),
                    const Text(
                      'Mark Niel Mahinay',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: CropSightTheme.textPrimary,
                      ),
                    ),
                    const Text(
                      'Field Validation • Data Engineering • System Testing',
                      style: TextStyle(
                        fontSize: 12,
                        color: CropSightTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Arbe Maquiling',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: CropSightTheme.textPrimary,
                      ),
                    ),
                    const Text(
                      'Agronomic Knowledge Modeling • UX & Interaction Design',
                      style: TextStyle(
                        fontSize: 12,
                        color: CropSightTheme.textMuted,
                      ),
                    ),

                    const CsDivider(verticalMargin: 16),

                    _sectionTag('ACADEMIC COMPLIANCE'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: CropSightTheme.brand.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: CropSightTheme.brand.withValues(alpha: 0.20),
                        ),
                      ),
                      child: const Text(
                        'Developed in compliance with the academic and research requirements for the subject Application Development.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: CropSightTheme.brandDark,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
                    _sectionTag('MISSION & COMMITMENT'),
                    const SizedBox(height: 8),
                    const Text(
                      'Empowering Filipino farmers with accessible, offline-first AI crop diagnostics. Rice and Corn now run dedicated on-device neural models, with banana, root crops, and fruit trees in beta so every harvest stays protected.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        height: 1.5,
                        color: Color(0xFF546E7A),
                      ),
                    ),
                  ],
                ),
              ),

              // Version footer
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified,
                      color: CropSightTheme.brand,
                      size: 24,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.t('version'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: CropSightTheme.textPrimary,
                            ),
                          ),
                          const Text(
                            'Production Field-Ready Build • Offline First • Multi-Crop Beta',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: CropSightTheme.textMuted,
                            ),
                          ),
                        ],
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

  Widget _langRadioRow({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? CropSightTheme.brand
                      : CropSightTheme.textMuted,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: CropSightTheme.brand,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      color: CropSightTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: CropSightTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTag(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: CropSightTheme.textMuted,
      ),
    );
  }
}
