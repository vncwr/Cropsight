import '../storage/local_storage_service.dart';
import 'weather_service.dart';
import 'llm_service.dart';

class SyncService {
  final LocalStorageService _storage = LocalStorageService();
  final WeatherService _weather = WeatherService();
  final LLMService _llm = LLMService();

  Future<void> syncPendingRecords() async {
    final records = _storage.getRecords();
    
    for (var record in records) {
      if (record.weatherStatus == 'pending' && record.latitude != null && record.longitude != null) {
        try {
          record.weatherData = await _weather.fetchWeather(record.latitude!, record.longitude!);
          record.weatherStatus = 'synced';
          await _storage.updateRecord(record);
        } catch (e) {
          record.weatherStatus = 'failed';
          await _storage.updateRecord(record);
        }
      }

      if (record.summaryStatus == 'pending' && record.diseaseClass.isNotEmpty) {
        try {
          record.summaryText = await _llm.generateSummary(record);
          record.summaryStatus = 'synced';
          await _storage.updateRecord(record);
        } catch (e) {
          record.summaryStatus = 'failed';
          await _storage.updateRecord(record);
        }
      }
    }
  }
}
