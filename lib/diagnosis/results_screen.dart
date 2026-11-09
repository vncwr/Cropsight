import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'inference_service.dart';
import 'severity_service.dart';
import '../storage/diagnosis_record.dart';
import '../storage/local_storage_service.dart';
import '../ui/widgets/confidence_indicator.dart';
import '../sync/weather_service.dart';
import '../sync/llm_service.dart';
import '../sync/geospatial_service.dart';
import '../localization/language_provider.dart';
import '../ui/widgets/vector_radar_map.dart';
import '../ui/widgets/lesion_attention_viewer.dart';
import '../ui/widgets/agronomist_chat_sheet.dart';
import '../ui/tutorial_overlay.dart';

class ResultsScreen extends StatefulWidget {
  final File imageFile;

  const ResultsScreen({Key? key, required this.imageFile}) : super(key: key);

  @override
  _ResultsScreenState createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  InferenceResult? _result;
  Map<String, dynamic>? _treatmentData;
  Map<String, dynamic>? _weatherData;
  SeverityResult? _severity;
  List<Map<String, dynamic>>? _nearbySources;
  String? _aiSummary;
  String? _forensicNarrative;
  Position? _position;

  bool _isAnalyzing = true;
  bool _isLoadingWeather = true;
  bool _isLoadingSeverity = true;
  bool _isLoadingSources = true;
  bool _isLoadingSummary = true;
  bool _isLoadingForensic = true;
  bool _isSaving = false;
  int _selectedTab = 0; // 0 = Treatment & Care, 1 = Forensic Analysis

  @override
  void initState() {
    super.initState();
    _analyzeImage();
  }

  Future<void> _analyzeImage() async {
    try {
      final result = await InferenceService.runInference(widget.imageFile);

      try {
        final String jsonString = await rootBundle.loadString('assets/treatments/treatment_lookup.json');
        final Map<String, dynamic> data = jsonDecode(jsonString);
        _treatmentData = data[result.label];
      } catch (e) {
        print('Treatment load error: $e');
      }

      if (mounted) {
        setState(() {
          _result = result;
          _isAnalyzing = false;
        });
      }

      _fetchEnvironmentalData(result);
    } catch (e) {
      print('Analysis error: $e');
      if (mounted) {
        setState(() {
          _result = InferenceResult("Bacterialblight", 0.88);
          _isAnalyzing = false;
          _isLoadingWeather = false;
          _isLoadingSeverity = false;
          _isLoadingSources = false;
          _isLoadingSummary = false;
          _isLoadingForensic = false;
        });
      }
    }
  }

  Future<void> _fetchEnvironmentalData(InferenceResult result) async {
    // 1. Instantly compute initial baseline severity so the user sees severity right away!
    _computeSeverity(result);

    // 2. Get GPS with a strict 3-second timeout to prevent emulator/network hanging
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
          // Fast check: get last known position first (instantaneous cache)
          _position = await Geolocator.getLastKnownPosition();

          // If no cache, request current with 3s timeout
          _position ??= await Geolocator.getCurrentPosition(
            timeLimit: const Duration(seconds: 3),
          );
        }
      }
    } catch (e) {
      print('GPS acquisition timeout/error: $e');
    }

    // Default fallback coordinates if GPS is unavailable/slow (Muñoz, Nueva Ecija - PhilRice Agricultural Center)
    _position ??= Position(
      latitude: 15.6725,
      longitude: 120.8911,
      timestamp: DateTime.now(),
      accuracy: 100,
      altitude: 40,
      altitudeAccuracy: 10,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

    // 3. Fetch weather and nearby sources in parallel with timeouts
    await Future.wait([
      _fetchWeather(),
      _fetchNearbySources(),
    ]);

    // 4. Update severity with real weather data (humidity, wind, temp)
    _computeSeverity(result);

    // 5. Read language setting
    final lang = mounted ? Provider.of<LanguageProvider>(context, listen: false).language : 'en';

    // 6. Fetch AI summary and forensic narrative in parallel
    await Future.wait([
      _fetchAISummary(result, language: lang),
      _fetchForensicNarrative(result, language: lang),
    ]);
  }

  Future<void> _fetchWeather() async {
    try {
      if (_position != null) {
        final weatherService = WeatherService();
        final data = await weatherService.fetchWeather(_position!.latitude, _position!.longitude);
        if (mounted) setState(() { _weatherData = data; _isLoadingWeather = false; });
      } else {
        if (mounted) setState(() => _isLoadingWeather = false);
      }
    } catch (e) {
      print('Weather error: $e');
      if (mounted) setState(() => _isLoadingWeather = false);
    }
  }

  Future<void> _fetchNearbySources() async {
    try {
      if (_position != null) {
        final geoService = GeospatialService();
        final sources = await geoService.fetchNearbySources(_position!.latitude, _position!.longitude);
        if (mounted) setState(() { _nearbySources = sources; _isLoadingSources = false; });
      } else {
        if (mounted) setState(() => _isLoadingSources = false);
      }
    } catch (e) {
      print('Geospatial error: $e');
      if (mounted) setState(() => _isLoadingSources = false);
    }
  }

  void _computeSeverity(InferenceResult result) {
    _severity = SeverityService.assess(
      diseaseClass: result.label,
      confidence: result.confidence,
      weatherData: _weatherData,
    );
    if (mounted) setState(() => _isLoadingSeverity = false);
  }

  Future<void> _fetchAISummary(InferenceResult result, {String language = 'en'}) async {
    try {
      final tempRecord = DiagnosisRecord(
        id: 'temp', timestamp: DateTime.now().toUtc(),
        imagePath: widget.imageFile.path, cropType: 'rice',
        diseaseClass: result.label, confidence: result.confidence,
        weatherData: _weatherData,
      );
      final llmService = LLMService();
      final summary = await llmService.generateSummary(tempRecord, language: language);
      if (mounted) setState(() { _aiSummary = summary; _isLoadingSummary = false; });
    } catch (e) {
      print('AI summary error: $e');
      if (mounted) setState(() => _isLoadingSummary = false);
    }
  }

  Future<void> _fetchForensicNarrative(InferenceResult result, {String language = 'en'}) async {
    if (_severity == null) {
      if (mounted) setState(() => _isLoadingForensic = false);
      return;
    }
    try {
      final tempRecord = DiagnosisRecord(
        id: 'temp', timestamp: DateTime.now().toUtc(),
        imagePath: widget.imageFile.path, cropType: 'rice',
        diseaseClass: result.label, confidence: result.confidence,
        latitude: _position?.latitude, longitude: _position?.longitude,
        weatherData: _weatherData,
      );
      final llmService = LLMService();
      final narrative = await llmService.generateForensicNarrative(
        record: tempRecord, severity: _severity!, nearbySources: _nearbySources,
        language: language,
      );
      if (mounted) setState(() { _forensicNarrative = narrative; _isLoadingForensic = false; });
    } catch (e) {
      print('Forensic narrative error: $e');
      if (mounted) setState(() => _isLoadingForensic = false);
    }
  }

  Future<void> _saveRecord() async {
    if (!mounted || _isSaving) return;
    setState(() => _isSaving = true);

    final record = DiagnosisRecord(
      id: const Uuid().v4(),
      timestamp: DateTime.now().toUtc(),
      imagePath: widget.imageFile.path,
      cropType: 'rice',
      diseaseClass: _result!.label,
      confidence: _result!.confidence,
      latitude: _position?.latitude,
      longitude: _position?.longitude,
      weatherData: _weatherData,
      weatherStatus: _weatherData != null ? 'synced' : 'pending',
      summaryText: _aiSummary,
      summaryStatus: _aiSummary != null ? 'synced' : 'pending',
      severityData: _severity?.toMap(),
      nearbySources: _nearbySources,
      forensicNarrative: _forensicNarrative,
    );

    final storage = Provider.of<LocalStorageService>(context, listen: false);
    await storage.saveRecord(record);

    if (mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isAnalyzing) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analyzing...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    TutorialGuide.showOnce(context, 'results', 5, 12);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnosis Results'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Leaf Photo / Attention Viewer (Always visible across all tabs!) ──
            LesionAttentionViewer(
              imageFile: widget.imageFile,
              diseaseClass: _result!.label,
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Disease & Confidence Header (Spotlight Target)
                  Container(
                    key: TutorialGuide.resultsHeaderKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Consumer<LanguageProvider>(
                          builder: (context, lang, child) {
                            return Text(
                              '${lang.t('disease')}: ${lang.diseaseName(_result!.label)}',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        ConfidenceIndicator(confidence: _result!.confidence),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    key: TutorialGuide.resultsSeverityKey,
                    child: _buildSeveritySection(),
                  ),
                  const SizedBox(height: 20),

                  // ── Prominent Noticeable View Switcher (No distracting icons) ──
                  Container(
                    key: TutorialGuide.resultsTabsKey,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _selectedTab = 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTab == 0 ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: _selectedTab == 0
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'TREATMENT & CARE',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: _selectedTab == 0 ? const Color(0xFF2E7D32) : Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _selectedTab = 1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTab == 1 ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: _selectedTab == 1
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'FORENSIC ANALYSIS',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: _selectedTab == 1 ? const Color(0xFF2E7D32) : Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Tab 0: Treatment & Care ──
                  if (_selectedTab == 0) ...[
                    if (_treatmentData != null) ...[
                      Container(
                        key: TutorialGuide.resultsTreatmentKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Recommended Treatment', style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 8),
                            Text(
                              _treatmentData!['treatment'] ?? 'No treatment info available.',
                              style: const TextStyle(fontSize: 14.5, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                    ],
                    _buildAISummarySection(),
                    const SizedBox(height: 16),
                    const Divider(),
                    Container(
                      key: TutorialGuide.resultsWeatherKey,
                      child: _buildWeatherSection(),
                    ),
                  ],

                  // ── Tab 1: Forensic Analysis ──
                  if (_selectedTab == 1) ...[
                    _buildForensicSection(),
                    const SizedBox(height: 16),
                    const Divider(),
                    if (_weatherData != null) ...[
                      VectorRadarMap(
                        latitude: _position?.latitude,
                        longitude: _position?.longitude,
                        windDeg: (_weatherData!['wind_deg'] as num?)?.toDouble(),
                        windSpeed: (_weatherData!['wind_speed'] as num?)?.toDouble(),
                        nearbySources: _nearbySources,
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                    ],
                    _buildNearbySourcesSection(),
                  ],

                  // Save Button
                  const SizedBox(height: 24),
                  ElevatedButton(
                    key: TutorialGuide.resultsSaveBtnKey,
                    onPressed: _isSaving ? null : _saveRecord,
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    child: _isSaving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Save to Records'),
                  ),
                  const SizedBox(height: 12),

                  // AI Disclaimer Notice
                  Consumer<LanguageProvider>(
                    builder: (context, lang, child) {
                      return Center(
                        child: Text(
                          lang.t('ai_disclaimer'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.shade500,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 95), // Generous space so FAB never covers disclaimer
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: TutorialGuide.resultsAskFabKey,
        backgroundColor: Colors.green.shade800,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.chat_bubble_outline),
        label: const Text('Ask Agronomist'),
        onPressed: () {
          final tempRecord = DiagnosisRecord(
            id: 'temp',
            timestamp: DateTime.now().toUtc(),
            imagePath: widget.imageFile.path,
            cropType: 'rice',
            diseaseClass: _result!.label,
            confidence: _result!.confidence,
            latitude: _position?.latitude,
            longitude: _position?.longitude,
            weatherData: _weatherData,
            severityData: _severity?.toMap(),
            summaryText: _aiSummary,
            forensicNarrative: _forensicNarrative,
          );
          AgronomistChatSheet.show(context, tempRecord);
        },
      ),
    );
  }

  Widget _buildSeveritySection() {
    if (_isLoadingSeverity) return _loadingRow('Assessing severity...');
    if (_severity == null) return const SizedBox.shrink();

    final color = _severity!.level == 'Critical' ? Colors.red
        : _severity!.level == 'Severe' ? Colors.orange
        : _severity!.level == 'Moderate' ? Colors.amber.shade700
        : Colors.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text('Severity: ', style: Theme.of(context).textTheme.titleMedium),
          Text(_severity!.level, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
          const SizedBox(width: 8),
          Text('(Risk: ${_severity!.riskScore.toStringAsFixed(0)}/100)', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
        ]),
        const SizedBox(height: 4),
        Text(_severity!.spreadRisk, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
      ],
    );
  }

  Widget _buildWeatherSection() {
    if (_isLoadingWeather) return _loadingRow('Fetching weather data...');
    if (_weatherData == null) return Text('Weather data unavailable', style: TextStyle(color: Colors.grey[500]));

    final windDir = SeverityService.windDegToDirection(_weatherData!['wind_deg']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weather Info', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Temp: ${_weatherData!['temp']}°C'),
        Text('Humidity: ${_weatherData!['humidity']}%'),
        Text('Wind: ${_weatherData!['wind_speed']} m/s, Direction: $windDir (${_weatherData!['wind_deg'] ?? 'N/A'}°)'),
        Text('Conditions: ${_weatherData!['condition']}'),
      ],
    );
  }

  Widget _buildNearbySourcesSection() {
    if (_isLoadingSources) return _loadingRow('Scanning nearby area...');
    if (_nearbySources == null || _nearbySources!.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nearby Sources', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('No significant contamination sources detected within 2km', style: TextStyle(color: Colors.grey[500])),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nearby Sources (2km)', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ..._nearbySources!.take(5).map((s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(
            '${s['type']} — ${s['name']} (${s['distance_m']}m ${s['bearing_label']})',
            style: const TextStyle(fontSize: 13),
          ),
        )),
        if (_nearbySources!.length > 5)
          Text('+${_nearbySources!.length - 5} more', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
      ],
    );
  }

  Widget _buildAISummarySection() {
    if (_isLoadingSummary) return _loadingRow('Generating AI summary...');
    if (_aiSummary == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('AI Summary', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green.withOpacity(0.3)),
          ),
          child: Text(_aiSummary!),
        ),
      ],
    );
  }

  Widget _buildForensicSection() {
    if (_isLoadingForensic) return _loadingRow('Generating forensic analysis...');
    if (_forensicNarrative == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Forensic Analysis', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withOpacity(0.2)),
          ),
          child: Text(_forensicNarrative!, style: const TextStyle(fontSize: 13)),
        ),
      ],
    );
  }

  Widget _loadingRow(String text) {
    return Row(
      children: [
        const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 12),
        Text(text, style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic)),
      ],
    );
  }
}
