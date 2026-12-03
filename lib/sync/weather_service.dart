import 'package:dio/dio.dart';

class WeatherService {
  final Dio _dio;
  final String _defaultApiKey;

  WeatherService({
    Dio? dio,
    String? defaultApiKey,
  })  : _defaultApiKey =
            defaultApiKey ?? const String.fromEnvironment('OPENWEATHER_API_KEY'),
        _dio = dio ?? Dio();

  /// Fetch weather for a given latitude and longitude.
  /// Tries OpenWeatherMap 2.5 current weather when `OPENWEATHER_API_KEY` is
  /// supplied via `--dart-define`, otherwise falls back to offline climate defaults.
  Future<Map<String, dynamic>> fetchWeather(
    double lat,
    double lon, {
    DateTime? timestamp,
    String? apiKey,
  }) async {
    final key = (apiKey != null && apiKey.isNotEmpty) ? apiKey : _defaultApiKey;

    if (key.isNotEmpty) {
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
        // Offline or invalid key — fall through cleanly to deterministic defaults
      }
    }

    // Honest fallback weather when offline or API key is unset
    return {
      'temp': 29.0,
      'humidity': 78,
      'wind_speed': 3.2,
      'condition': 'Tropical field climate',
      'clouds': 40,
    };
  }
}
