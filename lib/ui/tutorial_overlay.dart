import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:provider/provider.dart';
import '../localization/language_provider.dart';

class TutorialStep {
  final String titleEn;
  final String textEn;
  final String titleTl;
  final String textTl;
  final String mascot;

  const TutorialStep({
    required this.titleEn,
    required this.textEn,
    required this.titleTl,
    required this.textTl,
    required this.mascot,
  });

  String title(bool isTagalog) => isTagalog ? titleTl : titleEn;
  String text(bool isTagalog) => isTagalog ? textTl : textEn;
}

const tutorialSteps = [
  // 0 - Home 1
  TutorialStep(
    titleEn: 'Welcome to CropSight',
    textEn: 'Your offline AI field companion for fast, accurate rice leaf diagnosis.',
    titleTl: 'Maligayang Pagdating sa CropSight',
    textTl: 'Ang iyong offline AI na kasama sa bukid para sa mabilis na pagsusuri ng dahon ng palay.',
    mascot: 'assets/tutorial/step_01.png',
  ),
  // 1 - Home 2
  TutorialStep(
    titleEn: 'Start a Diagnosis',
    textEn: 'Tap "New Diagnosis" right here to scan a rice leaf with your camera or gallery.',
    titleTl: 'Simulan ang Pagsusuri',
    textTl: 'Pindutin ang "Bagong Pagsusuri" dito upang kunan ng larawan ang dahon ng palay.',
    mascot: 'assets/tutorial/step_02.png',
  ),
  // 2 - Camera 1
  TutorialStep(
    titleEn: 'Frame the Leaf',
    textEn: 'Center a single affected leaf clearly inside the camera viewfinder.',
    titleTl: 'I-sentro ang Dahon',
    textTl: 'Ilagay nang malinaw ang isang dahon sa gitna ng camera screen.',
    mascot: 'assets/tutorial/step_03.png',
  ),
  // 3 - Camera 2
  TutorialStep(
    titleEn: 'Capture or Upload',
    textEn: 'Snap a fresh photo or pick an existing leaf image from your phone gallery.',
    titleTl: 'Kunan o Pumili ng Larawan',
    textTl: 'Kumuha ng larawan o pumili mula sa gallery ng iyong telepono.',
    mascot: 'assets/tutorial/step_04.png',
  ),
  // 4 - Analyzing
  TutorialStep(
    titleEn: 'On-Device AI Analysis',
    textEn: 'CropSight runs neural inference right on your phone—no internet needed.',
    titleTl: 'Pagsusuri Gamit ang AI',
    textTl: 'Sinusuri ng CropSight ang larawan mismo sa iyong telepono kahit walang internet.',
    mascot: 'assets/tutorial/step_05.png',
  ),
  // 5 - Results: Disease & Confidence
  TutorialStep(
    titleEn: 'Review the Diagnosis',
    textEn: 'Check the detected rice disease and how confident the AI model is.',
    titleTl: 'Tingnan ang Resulta',
    textTl: 'Basahin ang natukoy na sakit ng palay at ang antas ng kumpiyansa ng AI.',
    mascot: 'assets/tutorial/step_06.png',
  ),
  // 6 - Results: Severity
  TutorialStep(
    titleEn: 'Check Risk & Severity',
    textEn: 'See the risk score and spread forecast so you know how urgently to act.',
    titleTl: 'Suriin ang Kalubhaan',
    textTl: 'Tingnan ang antas ng panganib upang malaman kung gaano kabilis dapat kumilos.',
    mascot: 'assets/tutorial/step_07.png',
  ),
  // 7 - Results: Treatment
  TutorialStep(
    titleEn: 'Follow Treatment Advice',
    textEn: 'Read curated field recommendations and AI-tailored action steps.',
    titleTl: 'Sundin ang Payo sa Lunas',
    textTl: 'Basahin ang inirerekomendang lunas at mga hakbang para sa iyong palayan.',
    mascot: 'assets/tutorial/step_08.png',
  ),
  // 8 - Results: Weather & GPS
  TutorialStep(
    titleEn: 'Weather & GPS Context',
    textEn: 'Local temperature, humidity, and wind are logged automatically as field evidence.',
    titleTl: 'Panahon at Lokasyon (GPS)',
    textTl: 'Awtomatikong naitatala ang temperatura, halumigmig, at hangin bilang ebidensya.',
    mascot: 'assets/tutorial/step_09.png',
  ),
  // 9 - Results: Forensic Analysis Tab
  TutorialStep(
    titleEn: 'Forensic Vector Analysis',
    textEn: 'Switch to Forensic Analysis to inspect wind dispersion vectors and nearby sources.',
    titleTl: 'Pagsusuri ng Pinagmulan',
    textTl: 'Lumipat sa Forensic Analysis upang makita ang direksyon ng hangin at kalapit na lugar.',
    mascot: 'assets/tutorial/step_10.png',
  ),
  // 10 - Results: Ask Agronomist
  TutorialStep(
    titleEn: 'Ask the AI Agronomist',
    textEn: 'Have questions? Chat with the AI Agronomist with your full diagnosis context attached.',
    titleTl: 'Magtanong sa AI Agronomist',
    textTl: 'May tanong ka ba? Makipag-chat sa AI Agronomist tungkol sa resulta ng iyong pagsusuri.',
    mascot: 'assets/tutorial/step_11.png',
  ),
  // 11 - Results: Save Record
  TutorialStep(
    titleEn: 'Save to Field Records',
    textEn: 'Save this diagnosis to your offline history so you can track it or export a PDF later.',
    titleTl: 'I-save sa mga Rekord',
    textTl: 'I-save ang pagsusuring ito upang mabalikan o mai-export bilang PDF report.',
    mascot: 'assets/tutorial/step_12.png',
  ),
  // 12 - History
  TutorialStep(
    titleEn: 'Search & Filter History',
    textEn: 'Quickly find past scans by disease name or filter by severity level.',
    titleTl: 'Maghanap sa Kasaysayan',
    textTl: 'Madaling hanapin ang mga nakaraang pagsusuri gamit ang search at filter.',
    mascot: 'assets/tutorial/step_13.png',
  ),
  // 13 - Detail: Export PDF
  TutorialStep(
    titleEn: 'Export Official PDF Report',
    textEn: 'Tap the PDF icon in the top bar to generate and share a 3-page forensic field dossier.',
    titleTl: 'Mag-export ng PDF Report',
    textTl: 'Pindutin ang PDF icon sa itaas upang gumawa at magbahagi ng kumpletong report.',
    mascot: 'assets/tutorial/step_14.png',
  ),
  // 14 - Dashboard
  TutorialStep(
    titleEn: 'Field Health Dashboard',
    textEn: 'Monitor total scans, disease frequency, severity trends, and outbreak alerts.',
    titleTl: 'Dashboard ng Palayan',
    textTl: 'Subaybayan ang bilang ng scan, dalas ng sakit, kalubhaan, at mga babala.',
    mascot: 'assets/tutorial/step_15.png',
  ),
  // 15 - Settings: Language
  TutorialStep(
    titleEn: 'Choose Your Language',
    textEn: 'Switch seamlessly between English and Tagalog anytime here in Settings.',
    titleTl: 'Piliin ang Iyong Wika',
    textTl: 'Maaaring magpalit sa pagitan ng English at Tagalog anumang oras dito sa Settings.',
    mascot: 'assets/tutorial/step_16.png',
  ),
  // 16 - Settings: Ready
  TutorialStep(
    titleEn: 'You Are Ready!',
    textEn: 'Start scanning leaves to protect your harvest. You can replay this tour anytime below.',
    titleTl: 'Handa Ka Na!',
    textTl: 'Simulan na ang pagsusuri upang maprotektahan ang iyong ani. Maaari itong ulitin sa ibaba.',
    mascot: 'assets/tutorial/step_17.png',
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
    this.spotlightPadding = const EdgeInsets.all(8),
    this.spotlightRadius = const BorderRadius.all(Radius.circular(14)),
  });
}

class TutorialGuide {
  static const String _boxName = 'app_settings';
  static const String _seenKey = 'tutorial_seen_screens';
  static const String _disabledKey = 'tutorial_disabled_all';

  static final Set<String> _sessionShown = {};
  static bool _isShowing = false;

  /// Standardized GlobalKeys for spotlighting real UI targets across screens
  static final GlobalKey homeLogoKey = GlobalKey(debugLabel: 'homeLogo');
  static final GlobalKey homeNewDiagKey = GlobalKey(debugLabel: 'homeNewDiag');
  static final GlobalKey homeHistoryKey = GlobalKey(debugLabel: 'homeHistory');
  static final GlobalKey homeDashboardKey = GlobalKey(debugLabel: 'homeDashboard');
  static final GlobalKey homeSettingsKey = GlobalKey(debugLabel: 'homeSettings');

  static final GlobalKey cameraPreviewKey = GlobalKey(debugLabel: 'cameraPreview');
  static final GlobalKey cameraControlsKey = GlobalKey(debugLabel: 'cameraControls');

  static final GlobalKey resultsHeaderKey = GlobalKey(debugLabel: 'resultsHeader');
  static final GlobalKey resultsSeverityKey = GlobalKey(debugLabel: 'resultsSeverity');
  static final GlobalKey resultsTabsKey = GlobalKey(debugLabel: 'resultsTabs');
  static final GlobalKey resultsTreatmentKey = GlobalKey(debugLabel: 'resultsTreatment');
  static final GlobalKey resultsWeatherKey = GlobalKey(debugLabel: 'resultsWeather');
  static final GlobalKey resultsAskFabKey = GlobalKey(debugLabel: 'resultsAskFab');
  static final GlobalKey resultsSaveBtnKey = GlobalKey(debugLabel: 'resultsSaveBtn');

  static final GlobalKey historyFilterKey = GlobalKey(debugLabel: 'historyFilter');
  static final GlobalKey detailPdfBtnKey = GlobalKey(debugLabel: 'detailPdfBtn');
  static final GlobalKey dashboardStatsKey = GlobalKey(debugLabel: 'dashboardStats');
  static final GlobalKey settingsLangKey = GlobalKey(debugLabel: 'settingsLang');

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

  /// Resets all tutorial progress so the interactive tour can be replayed from the beginning.
  static Future<void> resetTutorial() async {
    _sessionShown.clear();
    final box = _box;
    if (box != null) {
      await box.put(_seenKey, <String>[]);
      await box.put(_disabledKey, false);
    }
  }

  /// Launches an interactive spotlight coach-mark tour for [screen] if not yet seen.
  static void showSpotlightsOnce(
    BuildContext context,
    String screen,
    List<CoachStepConfig> steps, {
    bool force = false,
  }) {
    if (_isShowing) return;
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
        transitionDuration: const Duration(milliseconds: 280),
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

  /// Legacy signature mapped automatically to screen-specific spotlight targets.
  static void showOnce(BuildContext context, String screen, int firstStep, int lastStep) {
    final steps = _defaultConfigsForScreen(screen, firstStep, lastStep);
    showSpotlightsOnce(context, screen, steps);
  }

  static List<CoachStepConfig> _defaultConfigsForScreen(String screen, int firstStep, int lastStep) {
    switch (screen) {
      case 'home':
        return [
          CoachStepConfig(
            stepIndex: 0,
            targetKey: homeLogoKey,
            spotlightPadding: const EdgeInsets.all(14),
            spotlightRadius: const BorderRadius.all(Radius.circular(24)),
          ),
          CoachStepConfig(
            stepIndex: 1,
            targetKey: homeNewDiagKey,
            spotlightPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            spotlightRadius: const BorderRadius.all(Radius.circular(30)),
          ),
        ];
      case 'camera':
        return [
          CoachStepConfig(
            stepIndex: 2,
            targetKey: cameraPreviewKey,
            spotlightPadding: const EdgeInsets.all(12),
            spotlightRadius: const BorderRadius.all(Radius.circular(20)),
          ),
          CoachStepConfig(
            stepIndex: 3,
            targetKey: cameraControlsKey,
            spotlightPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            spotlightRadius: const BorderRadius.all(Radius.circular(28)),
          ),
        ];
      case 'results':
        return [
          CoachStepConfig(stepIndex: 5, targetKey: resultsHeaderKey),
          CoachStepConfig(stepIndex: 6, targetKey: resultsSeverityKey),
          CoachStepConfig(stepIndex: 7, targetKey: resultsTreatmentKey),
          CoachStepConfig(stepIndex: 8, targetKey: resultsWeatherKey),
          CoachStepConfig(stepIndex: 9, targetKey: resultsTabsKey),
          CoachStepConfig(
            stepIndex: 10,
            targetKey: resultsAskFabKey,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightRadius: const BorderRadius.all(Radius.circular(28)),
          ),
          CoachStepConfig(
            stepIndex: 11,
            targetKey: resultsSaveBtnKey,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightRadius: const BorderRadius.all(Radius.circular(28)),
          ),
        ];
      case 'history':
        return [
          CoachStepConfig(stepIndex: 12, targetKey: historyFilterKey),
        ];
      case 'detail':
        return [
          CoachStepConfig(
            stepIndex: 13,
            targetKey: detailPdfBtnKey,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightRadius: const BorderRadius.all(Radius.circular(24)),
          ),
        ];
      case 'dashboard':
        return [
          CoachStepConfig(stepIndex: 14, targetKey: dashboardStatsKey),
        ];
      case 'settings':
        return [
          CoachStepConfig(stepIndex: 15, targetKey: settingsLangKey),
          const CoachStepConfig(stepIndex: 16, targetKey: null),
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
  State<_InteractiveSpotlightOverlay> createState() => _InteractiveSpotlightOverlayState();
}

class _InteractiveSpotlightOverlayState extends State<_InteractiveSpotlightOverlay>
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
          alignment: 0.35,
        );
      } catch (_) {
        // Not inside a Scrollable; safe to ignore.
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 60));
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
    final raw = Rect.fromLTWH(
      topLeft.dx - pad.left,
      topLeft.dy - pad.top,
      size.width + pad.left + pad.right,
      size.height + pad.top + pad.bottom,
    );
    setState(() => _targetRect = raw);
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
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final rect = _targetRect;

    // Decide whether the callout card should sit below or above the spotlighted widget
    bool placeBelow = true;
    double cardTop = screenSize.height * 0.32;
    if (rect != null) {
      final spaceBelow = screenSize.height - rect.bottom - media.padding.bottom;
      final spaceAbove = rect.top - media.padding.top;
      placeBelow = spaceBelow >= 235 || spaceBelow >= spaceAbove;
      if (placeBelow) {
        cardTop = math.min(rect.bottom + 18, screenSize.height - 250);
      } else {
        cardTop = math.max(media.padding.top + 16, rect.top - 235);
      }
    }

    final double arrowCenterX = rect != null
        ? rect.center.dx.clamp(44.0, screenSize.width - 44.0)
        : screenSize.width / 2;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // 1. Dimmed backdrop with glowing animated cutout around target widget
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

          // 2. Floating Coach-Mark Callout Card
          AnimatedPositioned(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            left: 16,
            right: 16,
            top: rect == null ? null : cardTop,
            bottom: rect == null ? (screenSize.height * 0.25) : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (rect != null && placeBelow)
                  _PointerTriangle(
                    centerX: arrowCenterX - 16,
                    pointingUp: true,
                  ),
                _buildCoachCard(context, isTl),
                if (rect != null && !placeBelow)
                  _PointerTriangle(
                    centerX: arrowCenterX - 16,
                    pointingUp: false,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoachCard(BuildContext context, bool isTl) {
    final total = widget.steps.length;
    final isLast = _index + 1 == total;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9F4),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFB7DEC0), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top header bar: pill badge + Skip tour button
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D32).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, size: 13, color: Color(0xFF2E7D32)),
                    const SizedBox(width: 5),
                    Text(
                      isTl
                          ? 'Gabay ${_index + 1} sa $total'
                          : 'Tip ${_index + 1} of $total',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2E7D32),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: widget.onSkipAll,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey.shade700,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                child: Text(
                  isTl ? 'Laktawan' : 'Skip tour',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Mascot + Title & Explanation
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Row(
              key: ValueKey<int>(_currentConfig.stepIndex),
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.shade100),
                  ),
                  child: Image.asset(
                    _currentStep.mascot,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentStep.title(isTl),
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1B3B1E),
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _currentStep.text(isTl),
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.38,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Bottom row: step dots + Back / Next buttons
          Row(
            children: [
              // Animated step indicator dots
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(total, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(right: 5),
                    height: 7,
                    width: active ? 20 : 7,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF2E7D32) : Colors.green.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const Spacer(),
              if (_index > 0)
                TextButton(
                  onPressed: _prev,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF2E7D32),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  child: Text(
                    isTl ? 'Bumalik' : 'Back',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: Icon(
                  isLast ? Icons.check_circle_outline : Icons.arrow_forward_rounded,
                  size: 17,
                ),
                label: Text(
                  isLast
                      ? (isTl ? 'Nakuha ko' : 'Got it')
                      : (isTl ? 'Susunod' : 'Next'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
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
    final backdropPaint = Paint()..color = Colors.black.withOpacity(0.68);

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

    // Outer pulsing halo ring
    final inflate = 3.0 + (pulseValue * 5.0);
    final haloRRect = borderRadius.toRRect(targetRect!.inflate(inflate));
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFF81C784).withOpacity(0.75 - pulseValue * 0.35);
    canvas.drawRRect(haloRRect, haloPaint);

    // Crisp inner highlight border
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFF66BB6A);
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _PointerTriangle extends StatelessWidget {
  final double centerX;
  final bool pointingUp;

  const _PointerTriangle({
    required this.centerX,
    required this.pointingUp,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 11),
      painter: _TrianglePainter(centerX: centerX, pointingUp: pointingUp),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final double centerX;
  final bool pointingUp;

  _TrianglePainter({required this.centerX, required this.pointingUp});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF6F9F4)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFFB7DEC0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final double x = centerX.clamp(28.0, size.width - 28.0);
    final path = Path();
    if (pointingUp) {
      path.moveTo(x - 10, size.height);
      path.lineTo(x, 0);
      path.lineTo(x + 10, size.height);
    } else {
      path.moveTo(x - 10, 0);
      path.lineTo(x, size.height);
      path.lineTo(x + 10, 0);
    }
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _TrianglePainter oldDelegate) {
    return oldDelegate.centerX != centerX || oldDelegate.pointingUp != pointingUp;
  }
}
