import '../models/crop_catalog.dart';

/// Severity Assessment Engine
/// Maps disease type + confidence + weather conditions into a severity classification.
class SeverityService {
  /// Severity profiles for all unified TFLite (6 crops, 35 classes) and beta classes.
  static const Map<String, Map<String, dynamic>> _diseaseProfiles = {
    // ── Rice ──
    'Bacterialblight': {
      'baseRisk': 75,
      'spreadRate': 'high',
      'humidityFactor': 1.3,
      'tempOptimal': [25, 35],
      'vectors': ['wind', 'water', 'contact'],
      'spreadNote':
          'High water-borne and rain-splash dispersal risk through shared irrigation channels.',
    },
    'RiceBlast': {
      'baseRisk': 76,
      'spreadRate': 'high',
      'humidityFactor': 1.32,
      'tempOptimal': [20, 28],
      'vectors': ['wind', 'dew', 'spores'],
      'spreadNote':
          'High airborne conidia dispersal during cool, humid nights and heavy morning dew.',
    },
    'Brownspot': {
      'baseRisk': 55,
      'spreadRate': 'moderate',
      'humidityFactor': 1.2,
      'tempOptimal': [20, 30],
      'vectors': ['wind', 'soil', 'seeds'],
      'spreadNote':
          'Moderate wind-driven dispersal risk via infected crop debris and humid air.',
    },
    'RiceTungro': {
      'baseRisk': 78,
      'spreadRate': 'high',
      'humidityFactor': 1.12,
      'tempOptimal': [25, 34],
      'vectors': ['green leafhoppers', 'stubble'],
      'spreadNote':
          'High vector-borne spread by green leafhoppers between adjacent staggered rice plots.',
    },
    'Leafsmut': {
      'baseRisk': 40,
      'spreadRate': 'low',
      'humidityFactor': 1.1,
      'tempOptimal': [22, 32],
      'vectors': ['wind', 'spores'],
      'spreadNote':
          'Low dispersal risk; localized airborne spores usually stay near infected leaves.',
    },
    // ── Corn ──
    'Blight': {
      'baseRisk': 66,
      'spreadRate': 'high',
      'humidityFactor': 1.25,
      'tempOptimal': [18, 29],
      'vectors': ['wind', 'dew', 'residue'],
      'spreadNote':
          'High airborne spore dispersal during humid nights and heavy morning dew.',
    },
    'Common_Rust': {
      'baseRisk': 38,
      'spreadRate': 'low',
      'humidityFactor': 1.12,
      'tempOptimal': [16, 25],
      'vectors': ['wind', 'spores'],
      'spreadNote':
          'Low-to-moderate wind dispersal; rust pustules typically start on lower leaves.',
    },
    'Gray_Leaf_Spot': {
      'baseRisk': 62,
      'spreadRate': 'moderate',
      'humidityFactor': 1.28,
      'tempOptimal': [22, 30],
      'vectors': ['wind', 'rain splash', 'residue'],
      'spreadNote':
          'Elevated spread risk during prolonged warm humidity and persistent corn stubble residue.',
    },
    // ── Banana ──
    'BlackSigatoka': {
      'baseRisk': 66,
      'spreadRate': 'high',
      'humidityFactor': 1.28,
      'tempOptimal': [24, 32],
      'vectors': ['wind', 'rain splash'],
      'spreadNote':
          'High wind and rain-splash spore dispersal between adjacent banana mats in humid weather.',
    },
    'BananaCordana': {
      'baseRisk': 46,
      'spreadRate': 'moderate',
      'humidityFactor': 1.2,
      'tempOptimal': [23, 31],
      'vectors': ['wind', 'rain splash', 'debris'],
      'spreadNote':
          'Moderate spread across lower banana fronds from spores on fallen leaf debris.',
    },
    'BananaPestalotiopsis': {
      'baseRisk': 48,
      'spreadRate': 'moderate',
      'humidityFactor': 1.22,
      'tempOptimal': [24, 32],
      'vectors': ['rain splash', 'wounds', 'tools'],
      'spreadNote':
          'Moderate dispersal via rain splash and mechanical wounds during deleafing.',
    },
    // ── Cassava ──
    'CassavaBacterialBlight': {
      'baseRisk': 72,
      'spreadRate': 'high',
      'humidityFactor': 1.28,
      'tempOptimal': [24, 32],
      'vectors': ['rain splash', 'cuttings', 'tools'],
      'spreadNote':
          'High dispersal through heavy rain splash, infected planting stakes, and contaminated knives.',
    },
    'CassavaBrownStreak': {
      'baseRisk': 74,
      'spreadRate': 'high',
      'humidityFactor': 1.1,
      'tempOptimal': [25, 34],
      'vectors': ['whiteflies', 'cuttings'],
      'spreadNote':
          'High risk of yield loss and root necrosis; spreads via infected cuttings and whiteflies.',
    },
    'CassavaGreenMottle': {
      'baseRisk': 54,
      'spreadRate': 'moderate',
      'humidityFactor': 1.08,
      'tempOptimal': [24, 33],
      'vectors': ['cuttings', 'insects'],
      'spreadNote':
          'Moderate spread primarily through propagating infected stem cuttings.',
    },
    'CassavaMosaic': {
      'baseRisk': 68,
      'spreadRate': 'high',
      'humidityFactor': 1.1,
      'tempOptimal': [26, 35],
      'vectors': ['whiteflies', 'cuttings'],
      'spreadNote':
          'High vector transmission via whiteflies and movement of infected stem cuttings.',
    },
    // ── Mango ──
    'Anthracnose': {
      'baseRisk': 56,
      'spreadRate': 'moderate',
      'humidityFactor': 1.26,
      'tempOptimal': [24, 32],
      'vectors': ['rain splash', 'wind'],
      'spreadNote':
          'Moderate spread via rain splash, rising sharply when rain coincides with flush or flowering.',
    },
    'MangoBacterialCanker': {
      'baseRisk': 64,
      'spreadRate': 'moderate',
      'humidityFactor': 1.25,
      'tempOptimal': [25, 34],
      'vectors': ['wind-driven rain', 'tools', 'wounds'],
      'spreadNote':
          'Elevated dispersal during wind-driven rain and through pruning wounds.',
    },
    'MangoCuttingWeevil': {
      'baseRisk': 48,
      'spreadRate': 'moderate',
      'humidityFactor': 1.08,
      'tempOptimal': [25, 34],
      'vectors': ['adult weevils', 'soil pupae'],
      'spreadNote':
          'Localized flush defoliation risk; adults fly between nearby tender mango shoots.',
    },
    'MangoDieBack': {
      'baseRisk': 68,
      'spreadRate': 'moderate',
      'humidityFactor': 1.18,
      'tempOptimal': [25, 35],
      'vectors': ['wind', 'rain splash', 'pruning wounds'],
      'spreadNote':
          'Progressive branch decline spreading through wounds and stressed bark.',
    },
    'MangoGallMidge': {
      'baseRisk': 42,
      'spreadRate': 'moderate',
      'humidityFactor': 1.1,
      'tempOptimal': [24, 32],
      'vectors': ['adult midges', 'fallen leaves'],
      'spreadNote':
          'Moderate orchard spread during soft leaf-flush periods.',
    },
    'MangoPowderyMildew': {
      'baseRisk': 58,
      'spreadRate': 'high',
      'humidityFactor': 1.15,
      'tempOptimal': [18, 28],
      'vectors': ['wind', 'spores'],
      'spreadNote':
          'High windborne spore spread during cool, humid mornings and flowering.',
    },
    'MangoSootyMould': {
      'baseRisk': 36,
      'spreadRate': 'low',
      'humidityFactor': 1.12,
      'tempOptimal': [24, 34],
      'vectors': ['mango hoppers', 'scale insects', 'mealybugs'],
      'spreadNote':
          'Follows honeydew-secreting insects; control sap-sucking pests to stop spread.',
    },
    // ── Tomato ──
    'TomatoBacterialSpot': {
      'baseRisk': 64,
      'spreadRate': 'high',
      'humidityFactor': 1.28,
      'tempOptimal': [24, 32],
      'vectors': ['rain splash', 'tools', 'seeds'],
      'spreadNote':
          'Rapid spread via splashing rain, overhead irrigation, and handling wet plants.',
    },
    'EarlyBlight': {
      'baseRisk': 54,
      'spreadRate': 'moderate',
      'humidityFactor': 1.2,
      'tempOptimal': [24, 31],
      'vectors': ['water splash', 'tools', 'wind'],
      'spreadNote':
          'Moderate spread via splashing irrigation water, dew, and contaminated tools.',
    },
    'TomatoLateBlight': {
      'baseRisk': 84,
      'spreadRate': 'high',
      'humidityFactor': 1.35,
      'tempOptimal': [15, 25],
      'vectors': ['wind', 'rain splash', 'spores'],
      'spreadNote':
          'Critical airborne spread risk; can defoliate whole tomato plots within days in wet weather.',
    },
    'TomatoLeafMold': {
      'baseRisk': 52,
      'spreadRate': 'moderate',
      'humidityFactor': 1.3,
      'tempOptimal': [20, 28],
      'vectors': ['wind', 'humidity', 'contact'],
      'spreadNote':
          'Spreads quickly in dense canopies or enclosed tunnels when relative humidity exceeds 85%.',
    },
    'TomatoSeptoriaLeafSpot': {
      'baseRisk': 58,
      'spreadRate': 'moderate',
      'humidityFactor': 1.26,
      'tempOptimal': [20, 28],
      'vectors': ['rain splash', 'soil debris', 'tools'],
      'spreadNote':
          'Moves upward from lower leaves via rain splash and wet foliage contact.',
    },
    'TomatoSpiderMites': {
      'baseRisk': 50,
      'spreadRate': 'moderate',
      'humidityFactor': 0.92,
      'tempOptimal': [27, 36],
      'vectors': ['wind', 'contact', 'hot dry air'],
      'spreadNote':
          'Populations multiply rapidly during hot, dry spells and drift on wind currents.',
    },
    'TomatoTargetSpot': {
      'baseRisk': 56,
      'spreadRate': 'moderate',
      'humidityFactor': 1.25,
      'tempOptimal': [22, 30],
      'vectors': ['wind', 'rain splash', 'debris'],
      'spreadNote':
          'Moderate airborne and rain-splash dispersal in warm, humid canopies.',
    },
    'TomatoMosaicVirus': {
      'baseRisk': 68,
      'spreadRate': 'high',
      'humidityFactor': 1.05,
      'tempOptimal': [22, 32],
      'vectors': ['hands', 'pruning tools', 'seeds'],
      'spreadNote':
          'Extremely contagious via hands, stakes, and pruning tools between adjacent plants.',
    },
    'TomatoYellowLeafCurl': {
      'baseRisk': 74,
      'spreadRate': 'high',
      'humidityFactor': 1.08,
      'tempOptimal': [25, 35],
      'vectors': ['whiteflies', 'infected seedlings'],
      'spreadNote':
          'High vector transmission by silverleaf whiteflies; early infection causes severe yield loss.',
    },
    // ── Sweet Potato (Beta) ──
    'SweetPotatoScab': {
      'baseRisk': 50,
      'spreadRate': 'moderate',
      'humidityFactor': 1.18,
      'tempOptimal': [22, 30],
      'vectors': ['cuttings', 'rain splash'],
      'spreadNote':
          'Spread mainly via infected vine cuttings and rain splash during wet spells.',
    },
  };

  /// Assess severity based on disease, confidence, and environmental conditions.
  static SeverityResult assess({
    required String diseaseClass,
    required double confidence,
    Map<String, dynamic>? weatherData,
  }) {
    final canonicalId =
        CropCatalog.diseaseById(diseaseClass)?.id ?? diseaseClass;

    // Healthy specimen: zero disease risk.
    if (CropCatalog.isHealthyClass(canonicalId)) {
      return const SeverityResult(
        level: 'Healthy',
        riskScore: 0,
        spreadRate: 'none',
        spreadRisk:
            'No foliar disease symptoms detected. Continue routine weekly scouting.',
        vectors: [],
      );
    }

    final profile =
        _diseaseProfiles[canonicalId] ?? _diseaseProfiles['Brownspot']!;
    double riskScore = (profile['baseRisk'] as int).toDouble();

    riskScore *= (0.5 + confidence.clamp(0.0, 1.0) * 0.5);

    if (weatherData != null && weatherData['humidity'] != null) {
      final humidity = (weatherData['humidity'] as num).toDouble();
      if (humidity > 70) {
        riskScore *= (profile['humidityFactor'] as double);
      }
      if (humidity > 85) {
        riskScore *= 1.1;
      }
    }

    if (weatherData != null && weatherData['temp'] != null) {
      final temp = (weatherData['temp'] as num).toDouble();
      final optRange = profile['tempOptimal'] as List;
      if (temp >= optRange[0] && temp <= optRange[1]) {
        riskScore *= 1.15;
      }
    }

    if (weatherData != null && weatherData['wind_speed'] != null) {
      final windSpeed = (weatherData['wind_speed'] as num).toDouble();
      if (windSpeed > 5.0) {
        riskScore *= 1.1;
      }
    }

    riskScore = riskScore.clamp(0, 100);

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

    final spreadRate = profile['spreadRate'] as String;
    final vectors = List<String>.from(profile['vectors'] as List);
    final customSpreadNote = profile['spreadNote'] as String?;

    final String spreadRisk;
    if (riskScore >= 70 && spreadRate == 'high') {
      spreadRisk = customSpreadNote ??
          'Rapid spread likely within 48-72 hours if untreated.';
    } else if (riskScore >= 50) {
      spreadRisk = customSpreadNote ??
          'Gradual spread expected over 1-2 weeks under current field conditions.';
    } else {
      spreadRisk = customSpreadNote ??
          'Limited spread risk under current environmental conditions.';
    }

    return SeverityResult(
      level: level,
      riskScore: riskScore.roundToDouble(),
      spreadRate: spreadRate,
      spreadRisk: spreadRisk,
      vectors: vectors,
    );
  }

  /// Convert wind degrees to compass direction label.
  static String windDegToDirection(num? degrees) {
    if (degrees == null) return 'N/A';
    const dirs = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW',
    ];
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
