import 'dart:typed_data';

class DiagnosisRecord {
  String id;
  DateTime timestamp;
  String imagePath;
  Uint8List? imageBytes;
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

  // v2 fields (backward-compatible with v1 Hive records)
  String? treatmentText;
  bool isBetaModel;

  DiagnosisRecord({
    required this.id,
    required this.timestamp,
    required this.imagePath,
    this.imageBytes,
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
    this.treatmentText,
    this.isBetaModel = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'imagePath': imagePath,
      if (imageBytes != null) 'imageBytes': imageBytes,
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
      'treatmentText': treatmentText,
      'isBetaModel': isBetaModel,
    };
  }

  factory DiagnosisRecord.fromMap(Map<dynamic, dynamic> map) {
    final rawBytes = map['imageBytes'];
    Uint8List? decodedBytes;
    if (rawBytes is Uint8List) {
      decodedBytes = rawBytes;
    } else if (rawBytes is List) {
      decodedBytes = Uint8List.fromList(rawBytes.cast<int>());
    }

    return DiagnosisRecord(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      imagePath: (map['imagePath'] as String?) ?? '',
      imageBytes: decodedBytes,
      cropType: (map['cropType'] as String?) ?? 'rice',
      diseaseClass: map['diseaseClass'] as String,
      confidence: (map['confidence'] as num).toDouble(),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      weatherStatus: map['weatherStatus'] as String? ?? 'pending',
      weatherData: map['weatherData'] != null
          ? Map<String, dynamic>.from(map['weatherData'] as Map)
          : null,
      summaryStatus: map['summaryStatus'] as String? ?? 'pending',
      summaryText: map['summaryText'] as String?,
      severityData: map['severityData'] != null
          ? Map<String, dynamic>.from(map['severityData'] as Map)
          : null,
      nearbySources: map['nearbySources'] != null
          ? (map['nearbySources'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : null,
      forensicNarrative: map['forensicNarrative'] as String?,
      treatmentText: map['treatmentText'] as String?,
      isBetaModel: map['isBetaModel'] as bool? ?? false,
    );
  }
}
