import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import 'tutorial_overlay.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    TutorialGuide.showOnce(context, 'settings', 15, 17);
    return Consumer<LanguageProvider>(
      builder: (context, lang, child) {
        return Scaffold(
          appBar: AppBar(title: Text(lang.t('settings'))),
          body: ListView(
            children: [
              const SizedBox(height: 16),

              // Language section (Spotlight Target)
              Container(
                key: TutorialGuide.settingsLangKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(lang.t('language'),
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Text(lang.t('language_desc'),
                          style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                    ),
                    const SizedBox(height: 8),
                    RadioListTile<String>(
                      title: const Text('English'),
                      subtitle: const Text('Default language'),
                      value: 'en',
                      groupValue: lang.language,
                      onChanged: (value) => lang.setLanguage(value!),
                    ),
                    RadioListTile<String>(
                      title: const Text('Tagalog'),
                      subtitle: const Text('Para sa mga magsasaka sa Pilipinas'),
                      value: 'tl',
                      groupValue: lang.language,
                      onChanged: (value) => lang.setLanguage(value!),
                    ),
                  ],
                ),
              ),

              const Divider(height: 24),

              // Interactive Tutorial Replay
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.explore_outlined, color: Color(0xFF2E7D32)),
                ),
                title: Text(
                  lang.isTagalog ? 'Ulitin ang Gabay sa App' : 'Replay Interactive Tutorial',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  lang.isTagalog
                      ? 'I-reset at ipakita muli ang step-by-step na gabay'
                      : 'Reset and launch the spotlight walkthrough tour',
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: const Icon(Icons.replay_rounded, color: Color(0xFF2E7D32)),
                onTap: () async {
                  await TutorialGuide.resetTutorial();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          lang.isTagalog
                              ? 'Na-reset na ang gabay! Bumalik sa Home upang magsimula.'
                              : 'Tutorial reset! Returning to Home screen to start the tour.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
              ),

              const Divider(height: 24),

              // Engineering Credits & Academic Compliance
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.green.shade200, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with brand badge
                    Row(
                      children: [
                        Image.asset(
                          'assets/icons/app_icon.png',
                          width: 44,
                          height: 44,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CropSight System',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                'Edge-AI Agronomic Intelligence & Forensic Diagnostics',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28),

                    // Lead Developer
                    Text(
                      'LEAD ARCHITECT & DEVELOPER',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Vince Warren Pradas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const Text(
                      'System Architecture • Neural Model Integration • Forensic Vector Engine',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),

                    // Team Members
                    Text(
                      'CORE DEVELOPMENT & RESEARCH TEAM',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Mark Niel Mahinay',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const Text(
                      'Field Validation • Data Engineering • System Testing',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Arbe Maquiling',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const Text(
                      'Agronomic Knowledge Modeling • UX & Interaction Design',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),

                    const Divider(height: 28),

                    // Academic Compliance
                    Text(
                      'ACADEMIC COMPLIANCE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: const Text(
                        'Developed in compliance with the academic and research requirements for the subject Application Development.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: Colors.black87,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Inspiring Tough Statement
                    Text(
                      'MISSION & COMMITMENT',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Engineered with relentless grit to protect Philippine agriculture. CropSight fuses offline edge deep learning, atmospheric dispersion modeling, and forensic contamination tracing to arm smallholder rice farmers with enterprise-grade science — turning smartphones into an unyielding frontline defense for national food security.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                        color: Colors.blueGrey.shade800,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // About & Version
              ListTile(
                leading: const Icon(Icons.verified_outlined, color: Colors.green),
                title: const Text('CropSight v1.0.0'),
                subtitle: const Text('Production Field-Ready Build • Offline First'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
