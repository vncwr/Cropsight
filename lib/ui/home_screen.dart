import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../diagnosis/camera_screen.dart';
import '../localization/language_provider.dart';
import 'history_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'tutorial_overlay.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, lang, child) {
        TutorialGuide.showOnce(context, 'home', 0, 2);
        return Scaffold(
          appBar: AppBar(
            title: Text(lang.t('app_title')),
            centerTitle: true,
            actions: [
              IconButton(
                key: TutorialGuide.homeSettingsKey,
                icon: const Icon(Icons.settings),
                onPressed: () {
                  Navigator.push(context,
                    MaterialPageRoute(builder: (context) => const SettingsScreen()));
                },
                tooltip: lang.t('settings'),
              ),
            ],
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/icons/app_icon.png',
                      key: TutorialGuide.homeLogoKey,
                      width: 120,
                      height: 120,
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    key: TutorialGuide.homeNewDiagKey,
                    icon: const Icon(Icons.camera_alt, size: 28),
                    label: Text(lang.t('new_diagnosis'), style: const TextStyle(fontSize: 20)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      Navigator.push(context,
                        MaterialPageRoute(builder: (context) => const CameraScreen()));
                    },
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: TutorialGuide.homeHistoryKey,
                    icon: const Icon(Icons.history, size: 28),
                    label: Text(lang.t('view_history'), style: const TextStyle(fontSize: 20)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      Navigator.push(context,
                        MaterialPageRoute(builder: (context) => const HistoryScreen()));
                    },
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: TutorialGuide.homeDashboardKey,
                    icon: const Icon(Icons.dashboard, size: 28),
                    label: Text(lang.t('dashboard'), style: const TextStyle(fontSize: 20)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      Navigator.push(context,
                        MaterialPageRoute(builder: (context) => const DashboardScreen()));
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
