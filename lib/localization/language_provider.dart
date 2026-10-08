import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';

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
    final box = Hive.box(_boxKey);
    _language = box.get(_langKey, defaultValue: 'en') as String;
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    final box = Hive.box(_boxKey);
    await box.put(_langKey, lang);
    notifyListeners();
  }

  /// Get a localized string by key
  String t(String key) {
    final strings = _language == 'tl' ? _tagalog : _english;
    return strings[key] ?? _english[key] ?? key;
  }

  /// Get localized disease name with local farmer term
  String diseaseName(String rawClass) {
    if (_language == 'tl') {
      switch (rawClass) {
        case 'Bacterialblight':
          return 'Kuping / Hawang Bakterya (Bacterial Blight)';
        case 'Brownspot':
          return 'Batik Kayumanggi (Brown Spot)';
        case 'Leafsmut':
          return 'Paltak / Ulikba (Leaf Smut)';
        default:
          return rawClass;
      }
    }
    switch (rawClass) {
      case 'Bacterialblight':
        return 'Bacterial Leaf Blight';
      case 'Brownspot':
        return 'Brown Spot';
      case 'Leafsmut':
        return 'Leaf Smut';
      default:
        return rawClass;
    }
  }

  static const Map<String, String> _english = {
    // Home
    'app_title': 'CropSight',
    'new_diagnosis': 'New Diagnosis',
    'view_history': 'View History',
    'dashboard': 'Dashboard',
    'settings': 'Settings',

    // Results
    'analyzing': 'Analyzing...',
    'diagnosis_results': 'Diagnosis Results',
    'disease': 'Disease',
    'confidence_level': 'Confidence Level',
    'severity': 'Severity',
    'risk': 'Risk',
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
    'forensic_analysis': 'Forensic Analysis',
    'save_to_records': 'Save to Records',
    'saving': 'Saving...',
    'fetching_weather': 'Fetching weather data...',
    'scanning_area': 'Scanning nearby area...',
    'generating_summary': 'Generating AI summary...',
    'generating_forensic': 'Generating forensic analysis...',
    'assessing_severity': 'Assessing severity...',
    'weather_unavailable': 'Weather data unavailable',

    // History
    'diagnosis_history': 'Diagnosis History',
    'no_records': 'No records found.',
    'diagnosis_details': 'Diagnosis Details',
    'date': 'Date',
    'gps': 'GPS',
    'export_pdf': 'Export PDF Report',
    'weather_syncing': 'Weather data syncing...',
    'summary_syncing': 'AI summary syncing...',

    // Dashboard
    'total_scans': 'Total Scans',
    'diseases_found': 'Diseases Found',
    'avg_confidence': 'Avg Confidence',
    'avg_severity': 'Avg Severity',
    'disease_frequency': 'Disease Frequency',
    'severity_distribution': 'Severity Distribution',
    'alerts': 'Alerts',
    'recent_activity': 'Recent Activity',
    'no_records_dashboard': 'No diagnosis records yet.\nStart scanning crops to build your dashboard.',

    // Settings
    'language': 'Language',
    'language_desc': 'Choose your preferred language',
    'english': 'English',
    'tagalog': 'Tagalog',
    'about': 'About',
    'version': 'Version 1.0',

    // Disclaimer
    'ai_disclaimer': 'AI can make mistakes. Verify important agricultural advice with an extension technician.',
  };

  static const Map<String, String> _tagalog = {
    // Home
    'app_title': 'CropSight',
    'new_diagnosis': 'Bagong Pagsusuri',
    'view_history': 'Tingnan ang Kasaysayan',
    'dashboard': 'Dashboard',
    'settings': 'Mga Setting',

    // Results
    'analyzing': 'Sinusuri...',
    'diagnosis_results': 'Resulta ng Pagsusuri',
    'disease': 'Sakit',
    'confidence_level': 'Antas ng Kumpiyansa',
    'severity': 'Kalubhaan',
    'risk': 'Panganib',
    'recommended_treatment': 'Inirerekomendang Lunas',
    'weather_info': 'Impormasyon ng Panahon',
    'temp': 'Temperatura',
    'humidity': 'Halumigmig',
    'wind': 'Hangin',
    'direction': 'Direksyon',
    'conditions': 'Kondisyon',
    'nearby_sources': 'Mga Malapit na Pinagmulan (2km)',
    'no_sources': 'Walang makabuluhang pinagmulan ng kontaminasyon sa loob ng 2km',
    'ai_summary': 'Buod ng AI',
    'forensic_analysis': 'Pagsusuri ng Kontaminasyon',
    'save_to_records': 'I-save sa mga Rekord',
    'saving': 'Sine-save...',
    'fetching_weather': 'Kinukuha ang datos ng panahon...',
    'scanning_area': 'Sinusuri ang malapit na lugar...',
    'generating_summary': 'Ginagawa ang buod ng AI...',
    'generating_forensic': 'Ginagawa ang pagsusuri ng kontaminasyon...',
    'assessing_severity': 'Sinusuri ang kalubhaan...',
    'weather_unavailable': 'Hindi available ang datos ng panahon',

    // History
    'diagnosis_history': 'Kasaysayan ng Pagsusuri',
    'no_records': 'Walang rekord.',
    'diagnosis_details': 'Detalye ng Pagsusuri',
    'date': 'Petsa',
    'gps': 'GPS',
    'export_pdf': 'I-export ang PDF Report',
    'weather_syncing': 'Sine-sync ang datos ng panahon...',
    'summary_syncing': 'Sine-sync ang buod ng AI...',

    // Dashboard
    'total_scans': 'Kabuuang Scan',
    'diseases_found': 'Mga Sakit na Natagpuan',
    'avg_confidence': 'Avg na Kumpiyansa',
    'avg_severity': 'Avg na Kalubhaan',
    'disease_frequency': 'Dalas ng Sakit',
    'severity_distribution': 'Distribusyon ng Kalubhaan',
    'alerts': 'Mga Babala',
    'recent_activity': 'Kamakailang Aktibidad',
    'no_records_dashboard': 'Wala pang rekord ng pagsusuri.\nMag-scan ng mga pananim para bumuo ng iyong dashboard.',

    // Settings
    'language': 'Wika',
    'language_desc': 'Piliin ang iyong gustong wika',
    'english': 'English',
    'tagalog': 'Tagalog',
    'about': 'Tungkol sa',
    'version': 'Bersyon 1.0',

    // Disclaimer
    'ai_disclaimer': 'Maaaring magkamali ang AI. I-verify ang mahalagang impormasyon sa lokal na technician.',
  };
}
