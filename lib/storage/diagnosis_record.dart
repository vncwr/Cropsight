class DiagnosisRecord {
  String id;
  DateTime timestamp;
  String imagePath;
  String cropType;
  String diseaseClass;
  double confidence;
  double? latitude;
  double? longitude;
  String weatherStatus;
  Map<String, dynamic>? weatherData;
  String summaryStatus;
  String? summaryText;

  // Tier 1: Forensic fields
  Map<String, dynamic>? severityData;
  List<Map<String, dynamic>>? nearbySources;
  String? forensicNarrative;

  DiagnosisRecord({
    required this.id,
    required this.timestamp,
    required this.imagePath,
    required this.cropType,
    required this.diseaseClass,
    required this.confidence,
    this.latitude,
    this.longitude,
    this.weatherStatus = 'pending',
    this.weatherData,
    this.summaryStatus = 'pending',
    this.summaryText,
    this.severityData,
    this.nearbySources,
    this.forensicNarrative,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'imagePath': imagePath,
      'cropType': cropType,
      'diseaseClass': diseaseClass,
      'confidence': confidence,
      'latitude': latitude,
      'longitude': longitude,
      'weatherStatus': weatherStatus,
      'weatherData': weatherData,
      'summaryStatus': summaryStatus,
      'summaryText': summaryText,
      'severityData': severityData,
      'nearbySources': nearbySources,
      'forensicNarrative': forensicNarrative,
    };
  }

  factory DiagnosisRecord.fromMap(Map<dynamic, dynamic> map) {
    return DiagnosisRecord(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      imagePath: map['imagePath'] as String,
      cropType: map['cropType'] as String,
      diseaseClass: map['diseaseClass'] as String,
      confidence: map['confidence'] as double,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      weatherStatus: map['weatherStatus'] as String? ?? 'pending',
      weatherData: map['weatherData'] != null ? Map<String, dynamic>.from(map['weatherData'] as Map) : null,
      summaryStatus: map['summaryStatus'] as String? ?? 'pending',
      summaryText: map['summaryText'] as String?,
      severityData: map['severityData'] != null ? Map<String, dynamic>.from(map['severityData'] as Map) : null,
      nearbySources: map['nearbySources'] != null
          ? (map['nearbySources'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : null,
      forensicNarrative: map['forensicNarrative'] as String?,
    );
  }
}
