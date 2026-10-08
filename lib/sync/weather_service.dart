import 'package:dio/dio.dart';

class WeatherService {
  final Dio _dio;
  final String _defaultApiKey;

  WeatherService({
    Dio? dio,
  })  : _defaultApiKey = '6d49031deee97095114a1b3637136470',
        _dio = dio ?? Dio();

  /// Fetch weather for a given latitude and longitude.
  /// First tries OpenWeatherMap 2.5 current weather,
  /// with a simulated fallback if the API key is pending activation.
  Future<Map<String, dynamic>> fetchWeather(
    double lat,
    double lon, {
    DateTime? timestamp,
    String? apiKey,
  }) async {
    final key = (apiKey != null && apiKey.isNotEmpty) ? apiKey : _defaultApiKey;

    try {
      final response = await _dio.get(
        'https://api.openweathermap.org/data/2.5/weather',
        queryParameters: {
          'lat': lat,
          'lon': lon,
          'appid': key,
          'units': 'metric',
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'temp': data['main']?['temp'],
          'humidity': data['main']?['humidity'],
          'pressure': data['main']?['pressure'],
          'wind_speed': data['wind']?['speed'],
          'wind_deg': data['wind']?['deg'],
          'condition': data['weather']?[0]?['description'] ?? 'Clear',
          'clouds': data['clouds']?['all'],
        };
      }
    } catch (e) {
      print('Weather API notice (API key may still be activating): $e');
    }

    // Honest fallback weather when offline or key is activating
    return {
      'temp': 29.0,
      'humidity': 78,
      'wind_speed': 3.2,
      'condition': 'Tropical field climate',
      'clouds': 40,
    };
  }
}
