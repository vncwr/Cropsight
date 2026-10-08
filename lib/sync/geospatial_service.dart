import 'dart:math';
import 'package:dio/dio.dart';

/// Queries OpenStreetMap Overpass API to find potential contamination sources
/// near a given GPS coordinate. Free, no API key required.
class GeospatialService {
  final Dio _dio;

  GeospatialService({Dio? dio}) : _dio = dio ?? Dio();

  /// Fetch nearby points of interest within [radiusMeters] of the given coordinates.
  /// Returns a list of nearby source maps with type, name, distance, and bearing.
  Future<List<Map<String, dynamic>>> fetchNearbySources(
    double lat,
    double lon, {
    int radiusMeters = 2000,
  }) async {
    try {
      final query = _buildOverpassQuery(lat, lon, radiusMeters);
      final response = await _dio.get(
        'https://overpass-api.de/api/interpreter',
        queryParameters: {'data': query},
        options: Options(
          headers: {
            'User-Agent': 'CropSightResearchApp/1.0 (contact: cropsight@research.edu)',
          },
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200) {
        return _parseOverpassResponse(response.data, lat, lon);
      }
    } catch (e) {
      print('GeospatialService error: $e');
    }
    return [];
  }

  /// Build Overpass QL query for relevant features
  String _buildOverpassQuery(double lat, double lon, int radius) {
    return '''
[out:json][timeout:10];
(
  // Industrial facilities
  node["landuse"="industrial"](around:$radius,$lat,$lon);
  way["landuse"="industrial"](around:$radius,$lat,$lon);
  node["man_made"="works"](around:$radius,$lat,$lon);
  node["industrial"](around:$radius,$lat,$lon);
  
  // Chemical/waste facilities
  node["amenity"="waste_disposal"](around:$radius,$lat,$lon);
  node["landuse"="landfill"](around:$radius,$lat,$lon);
  
  // Water bodies
  way["natural"="water"](around:$radius,$lat,$lon);
  way["waterway"="river"](around:$radius,$lat,$lon);
  way["waterway"="canal"](around:$radius,$lat,$lon);
  way["waterway"="drain"](around:$radius,$lat,$lon);
  
  // Agricultural land nearby
  way["landuse"="farmland"](around:$radius,$lat,$lon);
  
  // Roads (pesticide drift source)
  way["highway"="primary"](around:$radius,$lat,$lon);
  way["highway"="secondary"](around:$radius,$lat,$lon);
);
out center tags 20;
''';
  }

  /// Parse Overpass response into structured nearby source list
  List<Map<String, dynamic>> _parseOverpassResponse(
    dynamic data,
    double fieldLat,
    double fieldLon,
  ) {
    final List<Map<String, dynamic>> sources = [];
    final elements = data['elements'] as List? ?? [];

    for (final element in elements) {
      double? elLat, elLon;

      // Get coordinates (nodes have lat/lon directly, ways have center)
      if (element['type'] == 'node') {
        elLat = (element['lat'] as num?)?.toDouble();
        elLon = (element['lon'] as num?)?.toDouble();
      } else if (element['center'] != null) {
        elLat = (element['center']['lat'] as num?)?.toDouble();
        elLon = (element['center']['lon'] as num?)?.toDouble();
      }

      if (elLat == null || elLon == null) continue;

      final tags = element['tags'] as Map<String, dynamic>? ?? {};
      final sourceType = _classifySource(tags);
      if (sourceType == null) continue;

      final distance = _haversineDistance(fieldLat, fieldLon, elLat, elLon);
      final bearing = _calculateBearing(fieldLat, fieldLon, elLat, elLon);

      sources.add({
        'type': sourceType,
        'name': tags['name'] ?? _generateDefaultName(sourceType, tags),
        'distance_m': distance.round(),
        'bearing_deg': bearing.round(),
        'bearing_label': _degreesToCompass(bearing),
        'tags': _sanitizeTags(tags),
      });
    }

    // Sort by distance, deduplicate by type+distance range, limit to 10
    sources.sort((a, b) => (a['distance_m'] as int).compareTo(b['distance_m'] as int));
    return _deduplicateSources(sources).take(10).toList();
  }

  /// Classify an OSM element into a contamination source type
  String? _classifySource(Map<String, dynamic> tags) {
    if (tags.containsKey('industrial') || tags['landuse'] == 'industrial' || tags['man_made'] == 'works') {
      return 'industrial';
    }
    if (tags['amenity'] == 'waste_disposal' || tags['landuse'] == 'landfill') {
      return 'waste_facility';
    }
    if (tags['natural'] == 'water' || (tags['waterway'] != null && tags['waterway'] != '')) {
      return 'water_body';
    }
    if (tags['landuse'] == 'farmland') {
      return 'agricultural';
    }
    if (tags['highway'] == 'primary' || tags['highway'] == 'secondary') {
      return 'major_road';
    }
    return null;
  }

  /// Generate a readable name when OSM doesn't have one
  String _generateDefaultName(String sourceType, Map<String, dynamic> tags) {
    switch (sourceType) {
      case 'industrial':
        return tags['industrial'] ?? 'Industrial facility';
      case 'waste_facility':
        return 'Waste disposal site';
      case 'water_body':
        final waterway = tags['waterway'];
        if (waterway != null) return '${waterway[0].toUpperCase()}${waterway.substring(1)}';
        return 'Water body';
      case 'agricultural':
        return 'Farmland';
      case 'major_road':
        return tags['name'] ?? 'Major road';
      default:
        return 'Unknown source';
    }
  }

  /// Sanitize tags to keep only relevant ones (reduce storage size)
  Map<String, String> _sanitizeTags(Map<String, dynamic> tags) {
    final relevant = ['name', 'landuse', 'industrial', 'waterway', 'natural', 'highway'];
    final result = <String, String>{};
    for (final key in relevant) {
      if (tags.containsKey(key)) result[key] = tags[key].toString();
    }
    return result;
  }

  /// Remove duplicate sources of the same type within 200m of each other
  List<Map<String, dynamic>> _deduplicateSources(List<Map<String, dynamic>> sources) {
    final result = <Map<String, dynamic>>[];
    for (final source in sources) {
      final isDuplicate = result.any((existing) =>
        existing['type'] == source['type'] &&
        ((existing['distance_m'] as int) - (source['distance_m'] as int)).abs() < 200
      );
      if (!isDuplicate) result.add(source);
    }
    return result;
  }

  /// Haversine distance in meters between two GPS coordinates
  static double _haversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000.0; // Earth radius in meters
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  /// Calculate bearing from point 1 to point 2 in degrees
  static double _calculateBearing(double lat1, double lon1, double lat2, double lon2) {
    final dLon = _toRadians(lon2 - lon1);
    final y = sin(dLon) * cos(_toRadians(lat2));
    final x = cos(_toRadians(lat1)) * sin(_toRadians(lat2)) -
        sin(_toRadians(lat1)) * cos(_toRadians(lat2)) * cos(dLon);
    final bearing = atan2(y, x);
    return (_toDegrees(bearing) + 360) % 360;
  }

  /// Convert degrees to compass direction
  static String _degreesToCompass(double degrees) {
    final dirs = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
                  'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'];
    final index = ((degrees + 11.25) / 22.5).floor() % 16;
    return dirs[index];
  }

  static double _toRadians(double degrees) => degrees * pi / 180;
  static double _toDegrees(double radians) => radians * 180 / pi;
}
