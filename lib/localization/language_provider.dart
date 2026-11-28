import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import '../models/crop_catalog.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _boxKey = 'app_settings';
  static const String _langKey = 'language';

  String _language = 'en';

  String get language => _language;
  bool get isTagalog => _language == 'tl';
  bool get isEnglish => _language == 'en';

  LanguageProvider() {
    _loadLanguage();
  }

  void _loadLanguage() {
    if (!Hive.isBoxOpen(_boxKey)) return;
    final box = Hive.box(_boxKey);
    _language = box.get(_langKey, defaultValue: 'en') as String;
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    if (Hive.isBoxOpen(_boxKey)) {
      final box = Hive.box(_boxKey);
      await box.put(_langKey, lang);
    }
    notifyListeners();
  }

  /// Get a localized string by key.
  String t(String key) {
    final strings = _language == 'tl' ? _tagalog : _english;
    return strings[key] ?? _english[key] ?? key;
  }

  /// Get localized disease name with local Filipino farmer terminology across all crops.
  String diseaseName(String rawClass) {
    final info = CropCatalog.diseaseById(rawClass);
    if (info != null) {
      return info.label(isTagalog);
    }
    return rawClass;
  }

  /// Localized severity label (Critical / Severe / Moderate / Mild / Healthy).
  String severityLabel(String level) {
    if (!isTagalog) return level;
    switch (level) {
      case 'Critical':
        return 'Kritikal';
      case 'Severe':
        return 'Malubha';
      case 'Moderate':
        return 'Katamtaman';
      case 'Mild':
        return 'Banayad';
      case 'Healthy':
        return 'Malusog';
      default:
        return level;
    }
  }

  static const Map<String, String> _english = {
    // Home
    'app_title': 'CropSight',
    'tagline': 'Edge-AI crop disease diagnostics',
    'works_offline': 'Works offline in the field',
    'crop_module': 'CROP MODULE',
    'field_validated': 'Field-validated',
    'beta_label': 'Beta',
    'beta_model': 'BETA MODEL',
    'module_suffix': 'module',
    'new_diagnosis': 'New Diagnosis',
    'view_history': 'View History',
    'dashboard': 'Dashboard',
    'settings': 'Settings',

    // Camera & Gallery
    'capture_image': 'Capture Image',
    'frame_hint': 'Position the affected leaf inside the frame',
    'analyzing_leaf': 'Analyzing leaf on-device',
    'choose_photo': 'Choose a Photo',
    'choose_photo_sub':
        'Upload from your device or try an offline field sample photo.',
    'upload_from_device': 'Upload from device',
    'model_ready': 'model ready',
    'beta_model_ready': 'model (beta) ready',
    'camera_unavailable': 'Camera unavailable — choose a photo from gallery below',

    // Results & Details
    'analyzing': 'Analyzing...',
    'diagnosis_results': 'Diagnosis Results',
    'diagnosis_details': 'Diagnosis Details',
    'disease': 'Disease',
    'status': 'Status',
    'confidence': 'Confidence',
    'confidence_level': 'Confidence Level',
    'severity': 'Severity',
    'risk': 'Risk',
    'tab_treatment': 'TREATMENT & CARE',
    'tab_forensic': 'FORENSIC ANALYSIS',
    'recommended_treatment': 'Recommended Treatment',
    'weather_info': 'Weather Info',
    'temp': 'Temp',
    'humidity': 'Humidity',
    'wind': 'Wind',
    'direction': 'Direction',
    'conditions': 'Conditions',
    'nearby_sources': 'Nearby Sources (2km)',
    'no_sources': 'No significant contamination sources detected within 2km',
    'ai_summary': 'AI Summary',
    'ai_field_advice': 'AI Field Advice',
    'forensic_analysis': 'Forensic Analysis',
    'forensic_causation': 'Forensic Causation Analysis',
    'radar_title': 'Geospatial Dispersion Diagram',
    'save_to_records': 'Save to Records',
    'saved_toast': 'Diagnosis saved to records',
    'saving': 'Saving...',
    'fetching_weather': 'Fetching weather data...',
    'scanning_area': 'Scanning nearby area...',
    'generating_summary': 'Generating AI summary...',
    'generating_forensic': 'Generating forensic analysis...',
    'assessing_severity': 'Assessing severity...',
    'weather_unavailable': 'Weather data unavailable',
    'ask_agronomist': 'Ask Agronomist',
    'heatmap': 'AI Attention Heatmap',
    'standard_view': 'Standard View',

    // History
    'diagnosis_history': 'Diagnosis History',
    'search_hint': 'Search diagnoses, dates...',
    'filter_label': 'Filter: ',
    'all_crops': 'All Crops',
    'all_diseases': 'All Diseases',
    'all_severities': 'All Severities',
    'no_records': 'No saved diagnoses yet',
    'no_matching': 'No matching diagnoses',
    'delete_title': 'Delete this diagnosis?',
    'delete_body':
        'This record will be permanently removed from your history and dashboard.',
    'delete': 'Delete',
    'cancel': 'Cancel',
    'deleted_toast': 'Diagnosis deleted',
    'date': 'Date',
    'gps': 'GPS',
    'export_pdf': 'Export PDF Report',
    'weather_syncing': 'Weather data syncing...',
    'summary_syncing': 'AI summary syncing...',

    // Dashboard
    'total_scans': 'Total Scans',
    'crops_monitored': 'Crops Monitored',
    'diseases_found': 'Diseases Found',
    'avg_confidence': 'Avg Confidence',
    'avg_severity': 'Avg Severity',
    'scans_by_crop': 'Scans by Crop',
    'disease_frequency': 'Disease Frequency',
    'severity_distribution': 'Severity Distribution',
    'alerts': 'Alerts',
    'recent_activity': 'Recent Activity',
    'no_records_dashboard': 'No diagnoses to analyze yet',
    'no_records_dashboard_sub': 'Saved scans will appear here.',

    // Settings
    'language': 'Language',
    'language_desc': 'Choose your preferred language',
    'default_lang': 'Default language',
    'english': 'English',
    'tagalog': 'Tagalog',
    'replay_tutorial': 'Replay Interactive Tutorial',
    'replay_tutorial_sub': 'Reset and launch the spotlight walkthrough tour',
    'about': 'About',
    'version': 'CropSight v2.0.0',

    // Disclaimer
    'ai_disclaimer':
        'AI can make mistakes. Verify important agricultural advice with an extension technician.',

    // Leaf validation & Crop mismatch
    'scan_check_title': 'Scan Verification',
    'not_leaf_badge': 'Not a Crop Leaf',
    'not_leaf_title': 'No Crop Leaf Detected',
    'uncertain_badge': 'Unclear Leaf',
    'uncertain_title': 'Uncertain Leaf Scan',
    'reject_skin':
        'This photo appears to show skin or a non-plant subject (such as a foot, hand, or body part) instead of a crop leaf.',
    'reject_no_foliage':
        'No green crop leaf foliage was detected in the frame. Please photograph a real crop leaf up close.',
    'reject_lighting':
        'This photo is too dark or overexposed to analyze leaf symptoms. Retake in even natural daylight.',
    'reject_blurry':
        'This photo is too flat or blurry to see leaf veins and lesions. Hold steady 15–25 cm from the leaf.',
    'scan_tips_title': 'Tips for an accurate scan',
    'scan_tips_body':
        '• Center one crop leaf inside the camera brackets.\n• Shoot in bright natural light without blocking the leaf.\n• Avoid floors, shoes, skin, or blank walls filling the frame.',
    'retake_photo': 'Retake Photo',
    'crop_mismatch_title': 'Check Crop Module',
    'crop_mismatch_badge': 'Possible Crop Mismatch',
    'confirm_crop_title': 'Confirm Crop Type',
    'confirm_crop_badge': 'Close Match',
    'stronger_match': 'stronger match',
    'selected_module': 'selected',
    'auto_detect_title': 'Auto-Detect AI',
    'auto_detect_desc':
        'Point at any Rice, Corn, Banana, Tomato, Cassava, or Mango leaf — CropSight automatically identifies the crop and diagnoses disease.',
    'unified_8class_badge': '6 crops · 35 classes',
    'dual_model_badge': '6-Crop AI',
    'camera_auto_pill': 'Auto-Detect: 6 Crops',
    'unified_model_ready': 'Unified 6-crop AI model ready',
    'auto_model_ready': 'Auto-detect ready (Rice & Corn)',
  };

  static const Map<String, String> _tagalog = {
    // Home
    'app_title': 'CropSight',
    'tagline': 'Edge-AI na pagsusuri ng sakit ng pananim',
    'works_offline': 'Gumagana kahit walang internet',
    'crop_module': 'URI NG PANANIM',
    'field_validated': 'Napatunayan',
    'beta_label': 'Beta',
    'beta_model': 'BETA MODEL',
    'module_suffix': 'module',
    'new_diagnosis': 'Bagong Pagsusuri',
    'view_history': 'Tingnan ang Kasaysayan',
    'dashboard': 'Dashboard',
    'settings': 'Mga Setting',

    // Camera & Gallery
    'capture_image': 'Kumuha ng Larawan',
    'frame_hint': 'Ilagay ang apektadong dahon sa loob ng frame',
    'analyzing_leaf': 'Sinusuri ang dahon',
    'choose_photo': 'Pumili ng Larawan',
    'choose_photo_sub':
        'Mag-upload mula sa iyong device o subukan ang sample na larawan.',
    'upload_from_device': 'Mag-upload',
    'model_ready': 'model handa na',
    'beta_model_ready': 'model (beta) handa na',
    'camera_unavailable': 'Walang camera — pumili ng larawan sa gallery sa ibaba',

    // Results & Details
    'analyzing': 'Sinusuri...',
    'diagnosis_results': 'Resulta ng Pagsusuri',
    'diagnosis_details': 'Detalye ng Pagsusuri',
    'disease': 'Sakit',
    'status': 'Kalagayan',
    'confidence': 'Katiyakan',
    'confidence_level': 'Antas ng Kumpiyansa',
    'severity': 'Kalubhaan',
    'risk': 'Panganib',
    'tab_treatment': 'LUNAS AT PAG-AALAGA',
    'tab_forensic': 'FORENSIKONG PAGSUSURI',
    'recommended_treatment': 'Inirerekomendang Lunas',
    'weather_info': 'Impormasyon sa Panahon',
    'temp': 'Temperatura',
    'humidity': 'Halumigmig',
    'wind': 'Hangin',
    'direction': 'Direksyon',
    'conditions': 'Kondisyon',
    'nearby_sources': 'Kalapit na Pinagmulan (2km)',
    'no_sources':
        'Walang makabuluhang pinagmulan ng kontaminasyon sa loob ng 2km',
    'ai_summary': 'Buod ng AI',
    'ai_field_advice': 'Payo ng AI sa Bukid',
    'forensic_analysis': 'Forensikong Pagsusuri',
    'forensic_causation': 'Pagsusuri ng Sanhi',
    'radar_title': 'Diagram ng Pagkalat',
    'save_to_records': 'I-save sa Talaan',
    'saved_toast': 'Na-save ang pagsusuri sa talaan',
    'saving': 'Sine-save...',
    'fetching_weather': 'Kinukuha ang datos ng panahon...',
    'scanning_area': 'Sinusuri ang malapit na lugar...',
    'generating_summary': 'Ginagawa ang buod ng AI...',
    'generating_forensic': 'Ginagawa ang pagsusuri ng kontaminasyon...',
    'assessing_severity': 'Sinusuri ang kalubhaan...',
    'weather_unavailable': 'Hindi available ang datos ng panahon',
    'ask_agronomist': 'Magtanong sa Agronomist',
    'heatmap': 'AI Attention Heatmap',
    'standard_view': 'Karaniwang Tanaw',

    // History
    'diagnosis_history': 'Kasaysayan ng Pagsusuri',
    'search_hint': 'Maghanap ng pagsusuri, petsa...',
    'filter_label': 'Salain: ',
    'all_crops': 'Lahat ng Pananim',
    'all_diseases': 'Lahat ng Sakit',
    'all_severities': 'Lahat ng Kalubhaan',
    'no_records': 'Wala pang naka-save na pagsusuri',
    'no_matching': 'Walang tugmang pagsusuri',
    'delete_title': 'Burahin ang pagsusuring ito?',
    'delete_body':
        'Permanenteng matatanggal ang talaang ito sa iyong kasaysayan at dashboard.',
    'delete': 'Burahin',
    'cancel': 'Kanselahin',
    'deleted_toast': 'Nabura ang pagsusuri',
    'date': 'Petsa',
    'gps': 'GPS',
    'export_pdf': 'I-export ang PDF Report',
    'weather_syncing': 'Sine-sync ang datos ng panahon...',
    'summary_syncing': 'Sine-sync ang buod ng AI...',

    // Dashboard
    'total_scans': 'Kabuuang Scan',
    'crops_monitored': 'Mga Pananim',
    'diseases_found': 'Mga Sakit na Natagpuan',
    'avg_confidence': 'Avg na Kumpiyansa',
    'avg_severity': 'Avg na Kalubhaan',
    'scans_by_crop': 'Scan Bawat Pananim',
    'disease_frequency': 'Dalas ng Sakit',
    'severity_distribution': 'Distribusyon ng Kalubhaan',
    'alerts': 'Mga Babala',
    'recent_activity': 'Kamakailang Aktibidad',
    'no_records_dashboard': 'Wala pang pagsusuring masusuri',
    'no_records_dashboard_sub': 'Lalabas dito ang mga naka-save na scan.',

    // Settings
    'language': 'Wika',
    'language_desc': 'Piliin ang nais mong wika',
    'default_lang': 'Default na wika',
    'english': 'English',
    'tagalog': 'Tagalog',
    'replay_tutorial': 'Ulitin ang Interactive Tutorial',
    'replay_tutorial_sub': 'I-reset at simulan ang gabay na tour',
    'about': 'Tungkol sa',
    'version': 'CropSight v2.0.0',

    // Disclaimer
    'ai_disclaimer':
        'Maaaring magkamali ang AI. Kumpirmahin ang mahalagang payo sa isang extension technician.',

    // Leaf validation & Crop mismatch
    'scan_check_title': 'Pagsusuri ng Larawan',
    'not_leaf_badge': 'Hindi Dahon ng Pananim',
    'not_leaf_title': 'Walang Nakitang Dahon ng Pananim',
    'uncertain_badge': 'Hindi Malinaw',
    'uncertain_title': 'Hindi Tiyak ang Pagsusuri',
    'reject_skin':
        'Mukhang balat o bahagi ng katawan (tulad ng paa o kamay) ang nakunan sa halip na dahon ng pananim.',
    'reject_no_foliage':
        'Walang nakitang berdeng dahon ng pananim sa larawan. Kunan nang malapitan ang totoong dahon.',
    'reject_lighting':
        'Masyadong madilim o maliwanag ang larawan para suriin ang dahon. Kunan muli sa maliwanag na lugar.',
    'reject_blurry':
        'Masyadong malabo o patag ang larawan. Hawakan nang maayos ang telepono 15–25 cm mula sa dahon.',
    'scan_tips_title': 'Mga gabay para sa tamang pag-scan',
    'scan_tips_body':
        '• I-sentro ang isang dahon sa loob ng camera frame.\n• Kunan sa maliwanag na araw.\n• Iwasang mapuno ang frame ng sahig, paa, kamay, o pader.',
    'retake_photo': 'Kunan Muli',
    'crop_mismatch_title': 'Suriin ang Pananim',
    'crop_mismatch_badge': 'Posibleng Maling Pananim',
    'confirm_crop_title': 'Kumpirmahin ang Pananim',
    'confirm_crop_badge': 'Magkalapit na Resulta',
    'stronger_match': 'mas tugma',
    'selected_module': 'napili',
    'auto_detect_title': 'Auto-Detect AI',
    'auto_detect_desc':
        'Itutok sa dahon ng Palay, Mais, Saging, Kamatis, Kamoteng Kahoy, o Mangga — awtomatikong tinitiyak ng CropSight ang pananim at sakit.',
    'unified_8class_badge': '6 pananim · 35 uri',
    'dual_model_badge': '6-Crop AI',
    'camera_auto_pill': 'Auto-Detect: 6 Pananim',
    'unified_model_ready': 'Handa na ang 6-crop AI model',
    'auto_model_ready': 'Handa ang Auto-detect (Palay at Mais)',
  };
}
