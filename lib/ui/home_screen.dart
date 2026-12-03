import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../diagnosis/camera_screen.dart';
import '../diagnosis/inference_service.dart';
import '../localization/language_provider.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'theme/cropsight_theme.dart';
import 'tutorial_overlay.dart';
import 'widgets/cs_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, lang, child) {
        TutorialGuide.showOnce(context, 'home', 0, 3);

        return Scaffold(
          backgroundColor: CropSightTheme.background,
          body: Stack(
            children: [
              // Soft green gradient backdrop at top matching Figma v2
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 280,
                child: IgnorePointer(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          CropSightTheme.brandSoft,
                          Color(0x00E8F5E9),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Main centered content
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight - 52,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 20),
                            Container(
                              key: TutorialGuide.homeLogoKey,
                              child: const CsLogo(size: 108),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              lang.t('app_title'),
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.4,
                                color: CropSightTheme.brandDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              lang.t('tagline'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: CropSightTheme.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: CropSightTheme.brandSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.wifi_off,
                                    size: 14,
                                    color: CropSightTheme.brand,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    lang.t('works_offline'),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: CropSightTheme.brand,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 28),

                            // Automatic crop & disease detection status card
                            Container(
                              key: TutorialGuide.homeCropsKey,
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: CropSightTheme.brandBorderSoft,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: CropSightTheme.brandSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.auto_awesome,
                                      size: 20,
                                      color: CropSightTheme.brand,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                lang.t('auto_detect_title'),
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      CropSightTheme.brandDark,
                                                ),
                                              ),
                                            ),
                                            ValueListenableBuilder<bool>(
                                              valueListenable:
                                                  InferenceService.readyNotifier,
                                              builder: (context, _, __) {
                                                final unifiedLoaded =
                                                    InferenceService
                                                        .hasUnifiedModel;
                                                final isLoading =
                                                    InferenceService
                                                        .isInitializing;
                                                return Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        CropSightTheme.brandSoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Text(
                                                    unifiedLoaded
                                                        ? lang.t(
                                                            'unified_8class_badge')
                                                        : isLoading
                                                            ? 'Loading…'
                                                            : lang.t(
                                                                'dual_model_badge'),
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: CropSightTheme
                                                          .brand,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          lang.t('auto_detect_desc'),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            height: 1.38,
                                            color: CropSightTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Action CTA Pill Buttons
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                key: TutorialGuide.homeNewDiagKey,
                                icon: const Icon(Icons.camera_alt, size: 22),
                                label: Text(
                                  lang.t('new_diagnosis'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: CropSightTheme.brand,
                                  foregroundColor: Colors.white,
                                  elevation: 3,
                                  shadowColor: CropSightTheme.brand
                                      .withValues(alpha: 0.45),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const CameraScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                key: TutorialGuide.homeHistoryKey,
                                icon: const Icon(Icons.history, size: 22),
                                label: Text(
                                  lang.t('view_history'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: CropSightTheme.brand,
                                  side: const BorderSide(
                                    color: CropSightTheme.brand,
                                    width: 1.1,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const HistoryScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                key: TutorialGuide.homeDashboardKey,
                                icon: const Icon(Icons.dashboard, size: 22),
                                label: Text(
                                  lang.t('dashboard'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: CropSightTheme.brand,
                                  side: const BorderSide(
                                    color: CropSightTheme.brand,
                                    width: 1.1,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const DashboardScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Top-right floating Settings button
              Positioned(
                top: 0,
                right: 8,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: CsIconButton(
                      key: TutorialGuide.homeSettingsKey,
                      icon: Icons.settings,
                      tooltip: lang.t('settings'),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
