/// Severity Assessment Engine
/// Maps disease type + confidence + weather conditions into a severity classification.
class SeverityService {
  /// Severity levels with corresponding risk scores
  static const Map<String, Map<String, dynamic>> _diseaseProfiles = {
    'Bacterialblight': {
      'baseRisk': 75,
      'spreadRate': 'high',
      'humidityFactor': 1.3, // worsens significantly in humid conditions
      'tempOptimal': [25, 35], // optimal spread temperature range
      'vectors': ['wind', 'water', 'contact'],
    },
    'Brownspot': {
      'baseRisk': 55,
      'spreadRate': 'moderate',
      'humidityFactor': 1.2,
      'tempOptimal': [20, 30],
      'vectors': ['wind', 'soil', 'seeds'],
    },
    'Leafsmut': {
      'baseRisk': 40,
      'spreadRate': 'low',
      'humidityFactor': 1.1,
      'tempOptimal': [22, 32],
      'vectors': ['wind', 'spores'],
    },
  };

  /// Assess severity based on disease, confidence, and environmental conditions
  static SeverityResult assess({
    required String diseaseClass,
    required double confidence,
    Map<String, dynamic>? weatherData,
  }) {
    final profile = _diseaseProfiles[diseaseClass] ?? _diseaseProfiles['Brownspot']!;
    double riskScore = (profile['baseRisk'] as int).toDouble();

    // Factor 1: Confidence amplifier (higher confidence = more certain = higher effective risk)
    riskScore *= (0.5 + confidence * 0.5);

    // Factor 2: Humidity amplification
    if (weatherData != null && weatherData['humidity'] != null) {
      final humidity = (weatherData['humidity'] as num).toDouble();
      if (humidity > 70) {
        riskScore *= (profile['humidityFactor'] as double);
      }
      if (humidity > 85) {
        riskScore *= 1.1; // additional boost for very high humidity
      }
    }

    // Factor 3: Temperature within optimal spread range
    if (weatherData != null && weatherData['temp'] != null) {
      final temp = (weatherData['temp'] as num).toDouble();
      final optRange = profile['tempOptimal'] as List;
      if (temp >= optRange[0] && temp <= optRange[1]) {
        riskScore *= 1.15; // within optimal disease spread range
      }
    }

    // Factor 4: Wind speed (higher wind = faster airborne spread)
    if (weatherData != null && weatherData['wind_speed'] != null) {
      final windSpeed = (weatherData['wind_speed'] as num).toDouble();
      if (windSpeed > 5.0) {
        riskScore *= 1.1;
      }
    }

    // Clamp to 0-100
    riskScore = riskScore.clamp(0, 100);

    // Classify severity
    final String level;
    if (riskScore >= 80) {
      level = 'Critical';
    } else if (riskScore >= 60) {
      level = 'Severe';
    } else if (riskScore >= 40) {
      level = 'Moderate';
    } else {
      level = 'Mild';
    }

    // Spread risk assessment
    final spreadRate = profile['spreadRate'] as String;
    final vectors = List<String>.from(profile['vectors'] as List);

    final String spreadRisk;
    if (riskScore >= 70 && spreadRate == 'high') {
      spreadRisk = 'Rapid spread likely within 48-72 hours if untreated';
    } else if (riskScore >= 50) {
      spreadRisk = 'Gradual spread expected over 1-2 weeks';
    } else {
      spreadRisk = 'Limited spread risk under current conditions';
    }

    return SeverityResult(
      level: level,
      riskScore: riskScore.roundToDouble(),
      spreadRate: spreadRate,
      spreadRisk: spreadRisk,
      vectors: vectors,
    );
  }

  /// Convert wind degrees to compass direction label
  static String windDegToDirection(num? degrees) {
    if (degrees == null) return 'N/A';
    final dirs = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
                  'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'];
    final index = ((degrees.toDouble() + 11.25) / 22.5).floor() % 16;
    return dirs[index];
  }
}

class SeverityResult {
  final String level;
  final double riskScore;
  final String spreadRate;
  final String spreadRisk;
  final List<String> vectors;

  const SeverityResult({
    required this.level,
    required this.riskScore,
    required this.spreadRate,
    required this.spreadRisk,
    required this.vectors,
  });

  Map<String, dynamic> toMap() => {
    'level': level,
    'riskScore': riskScore,
    'spreadRate': spreadRate,
    'spreadRisk': spreadRisk,
    'vectors': vectors,
  };

  factory SeverityResult.fromMap(Map<String, dynamic> map) => SeverityResult(
    level: map['level'] as String,
    riskScore: (map['riskScore'] as num).toDouble(),
    spreadRate: map['spreadRate'] as String,
    spreadRisk: map['spreadRisk'] as String,
    vectors: List<String>.from(map['vectors'] as List),
  );
}
