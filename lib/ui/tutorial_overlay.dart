import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';
import 'theme/cropsight_theme.dart';

class TutorialStep {
  final String titleEn;
  final String textEn;
  final String titleTl;
  final String textTl;
  final String mascot;
  final bool isHero;

  const TutorialStep({
    required this.titleEn,
    required this.textEn,
    required this.titleTl,
    required this.textTl,
    required this.mascot,
    this.isHero = false,
  });

  String title(bool isTagalog) => isTagalog ? titleTl : titleEn;
  String text(bool isTagalog) => isTagalog ? textTl : textEn;
}

const tutorialSteps = [
  // 0 - Home Hero Intro (Kiko the Egret)
  TutorialStep(
    titleEn: 'Mabuhay! I’m Kiko the Egret',
    textEn:
        'I’ll walk you through CropSight, your offline AI field assistant. Just scan any Rice or Corn leaf and CropSight automatically identifies the crop and disease.',
    titleTl: 'Mabuhay! Ako si Kiko the Egret',
    textTl:
        'Gagabayan kita sa CropSight, ang iyong offline AI na kasama sa bukid. I-scan lang ang dahon ng Palay o Mais at awtomatikong matutukoy ang pananim at sakit.',
    mascot: 'assets/tutorial/step_06.png',
    isHero: true,
  ),
  // 1 - Home: Automatic crop & leaf detection
  TutorialStep(
    titleEn: 'Automatic leaf detection',
    textEn:
        'No need to pick a crop first — CropSight checks for a real leaf, recognizes Rice or Corn automatically, and diagnoses the disease on-device.',
    titleTl: 'Awtomatikong pagsusuri ng dahon',
    textTl:
        'Hindi na kailangang pumili ng pananim — awtomatikong tinitiyak ng CropSight na totoong dahon ito, tinutukoy kung Palay o Mais, at sinusuri ang sakit.',
    mascot: 'assets/tutorial/step_01.png',
  ),
  // 2 - Home: Start a new diagnosis
  TutorialStep(
    titleEn: 'Start a new diagnosis',
    textEn:
        'Tap here whenever you notice spots, streaks, or discoloration on your crop’s leaves.',
    titleTl: 'Simulan ang bagong pagsusuri',
    textTl:
        'Pindutin dito kapag napansin mong may batik, guhit, o pagbabago ng kulay sa dahon ng iyong pananim.',
    mascot: 'assets/tutorial/step_02.png',
  ),
  // 3 - Camera: Frame the leaf
  TutorialStep(
    titleEn: 'Frame the leaf, then snap',
    textEn:
        'Fit the affected leaf inside the brackets and press the shutter, or upload a photo from your gallery.',
    titleTl: 'I-sentro ang dahon at kunan',
    textTl:
        'Ilagay ang apektadong dahon sa loob ng frame at pindutin ang shutter, o pumili ng larawan mula sa gallery.',
    mascot: 'assets/tutorial/step_03.png',
  ),
  // 4 - Camera: Shutter & Gallery controls
  TutorialStep(
    titleEn: 'Capture or upload a leaf',
    textEn:
        'Use the center green shutter to take a photo or tap the gallery button on the left to pick a saved leaf.',
    titleTl: 'Kunan o mag-upload ng larawan',
    textTl:
        'Gamitin ang berdeng shutter sa gitna o pindutin ang gallery sa kaliwa upang pumili ng nakasave na larawan.',
    mascot: 'assets/tutorial/step_04.png',
  ),
  // 5 - Results: Read your diagnosis
  TutorialStep(
    titleEn: 'Read your diagnosis',
    textEn:
        'See the disease name, how confident the AI is, and a severity rating with a 0–100 risk score.',
    titleTl: 'Basahin ang resulta',
    textTl:
        'Tingnan ang pangalan ng sakit, antas ng katiyakan ng AI, at kalubhaan na may 0–100 risk score.',
    mascot: 'assets/tutorial/step_04.png',
  ),
  // 6 - Results: Attention Heatmap
  TutorialStep(
    titleEn: 'See what the AI sees',
    textEn:
        'Toggle the attention heatmap to reveal exactly which lesion clusters drove the diagnosis.',
    titleTl: 'Tingnan ang nakikita ng AI',
    textTl:
        'Buksan ang attention heatmap upang makita kung aling mga batik sa dahon ang sinuri ng AI.',
    mascot: 'assets/tutorial/step_12.png',
  ),
  // 7 - Results: Treatment
  TutorialStep(
    titleEn: 'Follow treatment advice',
    textEn:
        'Read curated field recommendations and AI-tailored action steps for your crop.',
    titleTl: 'Sundin ang payo sa lunas',
    textTl:
        'Basahin ang inirerekomendang lunas at praktikal na hakbang para sa iyong bukid.',
    mascot: 'assets/tutorial/step_08.png',
  ),
  // 8 - Results: Weather & location context
  TutorialStep(
    titleEn: 'Weather & location context',
    textEn:
        'Every scan records GPS and live weather, so advice matches the humidity and wind in your field.',
    titleTl: 'Panahon at lokasyon (GPS)',
    textTl:
        'Awtomatikong naitatala ang GPS at lagay ng panahon upang tumugma ang payo sa halumigmig at hangin sa bukid.',
    mascot: 'assets/tutorial/step_09.png',
  ),
  // 9 - Results: Forensic analysis
  TutorialStep(
    titleEn: 'Forensic analysis',
    textEn:
        'Switch tabs to trace how wind and waterways could carry the disease to nearby farms within 2 km.',
    titleTl: 'Forensikong pagsusuri',
    textTl:
        'Lumipat ng tab upang makita kung paano maaaring dalhin ng hangin at irigasyon ang sakit sa kalapit na bukid sa loob ng 2 km.',
    mascot: 'assets/tutorial/step_10.png',
  ),
  // 10 - Results: Ask the AI Agronomist
  TutorialStep(
    titleEn: 'Ask the AI Agronomist',
    textEn:
        'Have a follow-up question? Chat with an agronomist that already knows this diagnosis and your weather.',
    titleTl: 'Magtanong sa AI Agronomist',
    textTl:
        'May karagdagang tanong? Makipag-chat sa AI Agronomist na alam na ang resulta at panahon ng pagsusuring ito.',
    mascot: 'assets/tutorial/step_11.png',
  ),
  // 11 - Results: Save to your records
  TutorialStep(
    titleEn: 'Save to your records',
    textEn:
        'Keep each diagnosis so you can track outbreaks and show results to your extension technician.',
    titleTl: 'I-save sa iyong talaan',
    textTl:
        'Itabi ang bawat pagsusuri upang masubaybayan ang mga sakit at maipakita sa iyong extension technician.',
    mascot: 'assets/tutorial/step_08.png',
  ),
  // 12 - History: Search & filter
  TutorialStep(
    titleEn: 'Search your history',
    textEn:
        'Find past scans by crop, disease, date, or severity using the search bar and filter chips.',
    titleTl: 'Maghanap sa kasaysayan',
    textTl:
        'Hanapin ang nakaraang pagsusuri ayon sa pananim, sakit, petsa, o kalubhaan gamit ang search at filter.',
    mascot: 'assets/tutorial/step_13.png',
  ),
  // 13 - History: Open any record
  TutorialStep(
    titleEn: 'Open any record',
    textEn:
        'Tap a record to revisit its full diagnosis, heatmap, and forensic analysis.',
    titleTl: 'Buksan ang anumang talaan',
    textTl:
        'Pindutin ang isang rekord upang balikan ang buong resulta, heatmap, at forensikong pagsusuri.',
    mascot: 'assets/tutorial/step_07.png',
  ),
  // 14 - Detail: Export PDF
  TutorialStep(
    titleEn: 'Export a PDF report',
    textEn:
        'Generate a printable 2-page report to share with your cooperative or municipal agriculturist.',
    titleTl: 'Mag-export ng PDF report',
    textTl:
        'Gumawa ng malinis na 2-pahinang report na maaaring i-print o ibahagi sa kooperatiba o municipal agriculturist.',
    mascot: 'assets/tutorial/step_14.png',
  ),
  // 15 - Dashboard
  TutorialStep(
    titleEn: 'Your farm dashboard',
    textEn:
        'Monitor total scans, crops monitored, disease frequency, severity trends, and recurring-outbreak alerts at a glance.',
    titleTl: 'Dashboard ng iyong bukid',
    textTl:
        'Subaybayan ang kabuuang scan, mga pananim, dalas ng sakit, kalubhaan, at mga babala sa isang tingin.',
    mascot: 'assets/tutorial/step_15.png',
  ),
  // 16 - Settings: Language
  TutorialStep(
    titleEn: 'English o Tagalog?',
    textEn:
        'Choose the language you’re most comfortable with. You can replay Kiko’s tour from Settings anytime.',
    titleTl: 'English o Tagalog?',
    textTl:
        'Piliin ang wikang pinakakomportable ka. Maaari mong ulitin ang gabay ni Kiko sa Settings anumang oras.',
    mascot: 'assets/tutorial/step_16.png',
  ),
  // 17 - Outro Hero
  TutorialStep(
    titleEn: 'You’re ready for the field!',
    textEn:
        'Healthy leaves, healthy harvest. Tap “New Diagnosis” whenever something looks off.',
    titleTl: 'Handa ka na para sa bukid!',
    textTl:
        'Malusog na dahon, masaganang ani. Pindutin ang “Bagong Pagsusuri” kapag may kakaiba sa iyong pananim.',
    mascot: 'assets/tutorial/step_17.png',
    isHero: true,
  ),
];

/// Represents a single interactive coach-mark step tied to an optional widget [targetKey].
class CoachStepConfig {
  final int stepIndex;
  final GlobalKey? targetKey;
  final VoidCallback? onBeforeStep;
  final EdgeInsets spotlightPadding;
  final BorderRadius spotlightRadius;

  const CoachStepConfig({
    required this.stepIndex,
    this.targetKey,
    this.onBeforeStep,
    this.spotlightPadding = const EdgeInsets.all(6),
    this.spotlightRadius = const BorderRadius.all(Radius.circular(16)),
  });
}

class TutorialGuide {
  static const String _boxName = 'app_settings';
  static const String _seenKey = 'tutorial_seen_screens';
  static const String _disabledKey = 'tutorial_disabled_all';

  static final Set<String> _sessionShown = {};
  static bool _isShowing = false;

  /// Standardized GlobalKeys for spotlighting real UI targets across screens.
  static final GlobalKey homeLogoKey = GlobalKey(debugLabel: 'homeLogo');
  static final GlobalKey homeCropsKey = GlobalKey(debugLabel: 'homeCrops');
  static final GlobalKey homeNewDiagKey = GlobalKey(debugLabel: 'homeNewDiag');
  static final GlobalKey homeHistoryKey = GlobalKey(debugLabel: 'homeHistory');
  static final GlobalKey homeDashboardKey =
      GlobalKey(debugLabel: 'homeDashboard');
  static final GlobalKey homeSettingsKey =
      GlobalKey(debugLabel: 'homeSettings');

  static final GlobalKey cameraPreviewKey =
      GlobalKey(debugLabel: 'cameraPreview');
  static final GlobalKey cameraControlsKey =
      GlobalKey(debugLabel: 'cameraControls');

  static final GlobalKey resultsHeaderKey =
      GlobalKey(debugLabel: 'resultsHeader');
  static final GlobalKey resultsHeatmapKey =
      GlobalKey(debugLabel: 'resultsHeatmap');
  static final GlobalKey resultsSeverityKey =
      GlobalKey(debugLabel: 'resultsSeverity');
  static final GlobalKey resultsTabsKey = GlobalKey(debugLabel: 'resultsTabs');
  static final GlobalKey resultsTreatmentKey =
      GlobalKey(debugLabel: 'resultsTreatment');
  static final GlobalKey resultsWeatherKey =
      GlobalKey(debugLabel: 'resultsWeather');
  static final GlobalKey resultsAskFabKey =
      GlobalKey(debugLabel: 'resultsAskFab');
  static final GlobalKey resultsSaveBtnKey =
      GlobalKey(debugLabel: 'resultsSaveBtn');

  static final GlobalKey historyFilterKey =
      GlobalKey(debugLabel: 'historyFilter');
  static final GlobalKey historyFirstRecordKey =
      GlobalKey(debugLabel: 'historyFirstRecord');
  static final GlobalKey detailPdfBtnKey =
      GlobalKey(debugLabel: 'detailPdfBtn');
  static final GlobalKey dashboardStatsKey =
      GlobalKey(debugLabel: 'dashboardStats');
  static final GlobalKey settingsLangKey =
      GlobalKey(debugLabel: 'settingsLang');

  static Box? get _box => Hive.isBoxOpen(_boxName) ? Hive.box(_boxName) : null;

  static Set<String> _getSeenScreens() {
    final box = _box;
    if (box == null) return _sessionShown;
    final list = box.get(_seenKey, defaultValue: <dynamic>[]) as List<dynamic>;
    return {...list.map((e) => e.toString()), ..._sessionShown};
  }

  static bool get isTutorialDisabled {
    final box = _box;
    if (box == null) return false;
    return box.get(_disabledKey, defaultValue: false) as bool;
  }

  static Future<void> markScreenSeen(String screen) async {
    _sessionShown.add(screen);
    final box = _box;
    if (box != null) {
      final seen = _getSeenScreens()..add(screen);
      await box.put(_seenKey, seen.toList());
    }
  }

  static Future<void> skipEntireTutorial() async {
    final box = _box;
    if (box != null) {
      await box.put(_disabledKey, true);
    }
  }

  /// Resets all tutorial progress so Kiko's interactive tour replays cleanly.
  static Future<void> resetTutorial() async {
    _sessionShown.clear();
    final box = _box;
    if (box != null) {
      await box.put(_seenKey, <String>[]);
      await box.put(_disabledKey, false);
    }
  }

  /// Launches an interactive Kiko the Egret spotlight tour for [screen] if unseen.
  static void showSpotlightsOnce(
    BuildContext context,
    String screen,
    List<CoachStepConfig> steps, {
    bool force = false,
  }) {
    if (_isShowing || steps.isEmpty) return;
    if (!force) {
      if (isTutorialDisabled) return;
      if (_getSeenScreens().contains(screen)) return;
    }
    _sessionShown.add(screen);
    markScreenSeen(screen);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || _isShowing) return;
      _isShowing = true;
      showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'CropSight Tutorial',
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (ctx, anim, secAnim) {
          return _InteractiveSpotlightOverlay(
            steps: steps,
            onFinish: () {
              _isShowing = false;
              Navigator.of(ctx).pop();
            },
            onSkipAll: () async {
              await skipEntireTutorial();
              _isShowing = false;
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          );
        },
      ).then((_) => _isShowing = false);
    });
  }

  /// Screen-specific spotlight mapping aligned with Figma v2 `tour.tsx`.
  static void showOnce(
    BuildContext context,
    String screen,
    int firstStep,
    int lastStep,
  ) {
    final steps = _defaultConfigsForScreen(screen, firstStep, lastStep);
    showSpotlightsOnce(context, screen, steps);
  }

  static List<CoachStepConfig> _defaultConfigsForScreen(
    String screen,
    int firstStep,
    int lastStep,
  ) {
    switch (screen) {
      case 'home':
        return [
          const CoachStepConfig(stepIndex: 0, targetKey: null),
          CoachStepConfig(
            stepIndex: 1,
            targetKey: homeCropsKey,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightRadius: const BorderRadius.all(Radius.circular(16)),
          ),
          CoachStepConfig(
            stepIndex: 2,
            targetKey: homeNewDiagKey,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightRadius: const BorderRadius.all(Radius.circular(999)),
          ),
        ];
      case 'camera':
        return [
          CoachStepConfig(
            stepIndex: 3,
            targetKey: cameraPreviewKey,
            spotlightPadding: const EdgeInsets.all(10),
            spotlightRadius: const BorderRadius.all(Radius.circular(20)),
          ),
          CoachStepConfig(
            stepIndex: 4,
            targetKey: cameraControlsKey,
            spotlightPadding: const EdgeInsets.all(8),
            spotlightRadius: const BorderRadius.all(Radius.circular(999)),
          ),
        ];
      case 'results':
        return [
          CoachStepConfig(stepIndex: 5, targetKey: resultsHeaderKey),
          CoachStepConfig(
            stepIndex: 6,
            targetKey: resultsHeatmapKey,
            spotlightRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          CoachStepConfig(stepIndex: 8, targetKey: resultsWeatherKey),
          CoachStepConfig(stepIndex: 9, targetKey: resultsTabsKey),
          CoachStepConfig(
            stepIndex: 10,
            targetKey: resultsAskFabKey,
            spotlightRadius: const BorderRadius.all(Radius.circular(18)),
          ),
          CoachStepConfig(
            stepIndex: 11,
            targetKey: resultsSaveBtnKey,
            spotlightRadius: const BorderRadius.all(Radius.circular(999)),
          ),
        ];
      case 'history':
        return [
          CoachStepConfig(stepIndex: 12, targetKey: historyFilterKey),
          if (historyFirstRecordKey.currentContext != null)
            CoachStepConfig(stepIndex: 13, targetKey: historyFirstRecordKey),
        ];
      case 'detail':
        return [
          CoachStepConfig(
            stepIndex: 14,
            targetKey: detailPdfBtnKey,
            spotlightRadius: const BorderRadius.all(Radius.circular(999)),
          ),
        ];
      case 'dashboard':
        return [
          CoachStepConfig(stepIndex: 15, targetKey: dashboardStatsKey),
        ];
      case 'settings':
        return [
          CoachStepConfig(stepIndex: 16, targetKey: settingsLangKey),
          const CoachStepConfig(stepIndex: 17, targetKey: null),
        ];
      default:
        return [
          for (int i = firstStep; i < lastStep && i < tutorialSteps.length; i++)
            CoachStepConfig(stepIndex: i),
        ];
    }
  }
}

class _InteractiveSpotlightOverlay extends StatefulWidget {
  final List<CoachStepConfig> steps;
  final VoidCallback onFinish;
  final VoidCallback onSkipAll;

  const _InteractiveSpotlightOverlay({
    required this.steps,
    required this.onFinish,
    required this.onSkipAll,
  });

  @override
  State<_InteractiveSpotlightOverlay> createState() =>
      _InteractiveSpotlightOverlayState();
}

class _InteractiveSpotlightOverlayState
    extends State<_InteractiveSpotlightOverlay>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  Rect? _targetRect;
  late final AnimationController _pulseController;

  CoachStepConfig get _currentConfig => widget.steps[_index];
  TutorialStep get _currentStep => tutorialSteps[_currentConfig.stepIndex];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _prepareCurrentStep();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _prepareCurrentStep() async {
    _currentConfig.onBeforeStep?.call();

    final key = _currentConfig.targetKey;
    final ctx = key?.currentContext;
    if (ctx != null && ctx.mounted) {
      try {
        await Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOut,
          alignment: 0.4,
        );
      } catch (_) {}
    }

    await Future<void>.delayed(const Duration(milliseconds: 70));
    if (!mounted) return;
    _computeTargetRect();
  }

  void _computeTargetRect() {
    final key = _currentConfig.targetKey;
    final ctx = key?.currentContext;
    if (ctx == null || !ctx.mounted) {
      setState(() => _targetRect = null);
      return;
    }
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) {
      setState(() => _targetRect = null);
      return;
    }
    final topLeft = renderObj.localToGlobal(Offset.zero);
    final size = renderObj.size;
    final pad = _currentConfig.spotlightPadding;
    setState(() {
      _targetRect = Rect.fromLTWH(
        topLeft.dx - pad.left,
        topLeft.dy - pad.top,
        size.width + pad.left + pad.right,
        size.height + pad.top + pad.bottom,
      );
    });
  }

  void _next() {
    if (_index + 1 >= widget.steps.length) {
      widget.onFinish();
    } else {
      setState(() => _index++);
      _prepareCurrentStep();
    }
  }

  void _prev() {
    if (_index > 0) {
      setState(() => _index--);
      _prepareCurrentStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final isTl = lang.isTagalog;
    final rect = _targetRect;

    // Centered Hero Card (Welcome / Ready or missing target) matching Figma v2 `tour.tsx`
    if (rect == null) {
      return Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                child: Container(color: Colors.black.withValues(alpha: 0.78)),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: _buildHeroCard(isTl),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Spotlight + compact Kiko mascot callout card
    final media = MediaQuery.of(context);
    final screenH = media.size.height;
    const estCardH = 190.0;
    const gap = 14.0;
    final spaceBelow = screenH - rect.bottom - media.padding.bottom;
    final placeBelow = spaceBelow >= estCardH + gap + 8 || spaceBelow > rect.top;
    final double cardTop = placeBelow
        ? math.min(rect.bottom + gap, screenH - estCardH - media.padding.bottom - 12)
        : math.max(media.padding.top + 12, rect.top - gap - estCardH);

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _SpotlightPainter(
                      targetRect: rect,
                      borderRadius: _currentConfig.spotlightRadius,
                      pulseValue: _pulseController.value,
                    ),
                  );
                },
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            left: 12,
            right: 12,
            top: cardTop,
            child: _buildCompactCard(isTl),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(bool isTl) {
    final isFirstIntro = _currentConfig.stepIndex == 0;
    final isLast = _index + 1 == widget.steps.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Green gradient hero banner with curved hill silhouette and big Kiko sprite
          SizedBox(
            height: 210,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          CropSightTheme.brandBorderSoft,
                          CropSightTheme.brandSoft,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -64,
                  child: Container(
                    width: 260,
                    height: 150,
                    decoration: BoxDecoration(
                      color: CropSightTheme.brandBorder.withValues(alpha: 0.58),
                      borderRadius: const BorderRadius.all(
                        Radius.elliptical(260, 150),
                      ),
                    ),
                  ),
                ),
                Image.asset(
                  _currentStep.mascot,
                  width: 196,
                  height: 196,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDots(),
                const SizedBox(height: 12),
                Text(
                  _currentStep.title(isTl),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                    color: CropSightTheme.brandDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _currentStep.text(isTl),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: CropSightTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                _buildControls(
                  isTl: isTl,
                  isFirstIntro: isFirstIntro,
                  isLast: isLast,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactCard(bool isTl) {
    final isLast = _index + 1 == widget.steps.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            _currentStep.mascot,
            width: 92,
            height: 118,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDots(),
                const SizedBox(height: 8),
                Text(
                  _currentStep.title(isTl),
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                    color: CropSightTheme.brandDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currentStep.text(isTl),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.38,
                    color: CropSightTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                _buildControls(
                  isTl: isTl,
                  isFirstIntro: false,
                  isLast: isLast,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDots() {
    final total = widget.steps.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final active = i == _index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 4),
          height: 6,
          width: active ? 16 : 6,
          decoration: BoxDecoration(
            color: active
                ? CropSightTheme.brand
                : CropSightTheme.brandBorderSoft,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }

  Widget _buildControls({
    required bool isTl,
    required bool isFirstIntro,
    required bool isLast,
  }) {
    final nextText = isLast
        ? (isTl ? 'Simulan na' : 'Let’s go')
        : isFirstIntro
            ? (isTl ? 'Simulan' : 'Start tour')
            : (isTl ? 'Susunod' : 'Next');

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: widget.onSkipAll,
          style: TextButton.styleFrom(
            foregroundColor: CropSightTheme.textMuted,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            isTl ? 'Laktawan' : 'Skip tour',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_index > 0) ...[
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _prev,
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: CropSightTheme.brand,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
            FilledButton(
              onPressed: _next,
              style: FilledButton.styleFrom(
                backgroundColor: CropSightTheme.brand,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
                minimumSize: const Size(0, 36),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    nextText,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isLast ? Icons.check : Icons.arrow_forward,
                    size: 18,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  final BorderRadius borderRadius;
  final double pulseValue;

  _SpotlightPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final backdropPaint = Paint()..color = Colors.black.withValues(alpha: 0.70);

    if (targetRect == null) {
      canvas.drawRect(fullRect, backdropPaint);
      return;
    }

    final rrect = borderRadius.toRRect(targetRect!);
    final cutoutPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(fullRect)
      ..addRRect(rrect);

    canvas.drawPath(cutoutPath, backdropPaint);

    // Outer pulsing soft green halo
    final inflate = 3.0 + (pulseValue * 5.0);
    final haloRRect = borderRadius.toRRect(targetRect!.inflate(inflate));
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = CropSightTheme.brandBorder.withValues(
        alpha: 0.72 - pulseValue * 0.30,
      );
    canvas.drawRRect(haloRRect, haloPaint);

    // Crisp inner ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = CropSightTheme.brandBorder;
    canvas.drawRRect(rrect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.borderRadius != borderRadius;
  }
}
