import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'diagnosis_record.dart';

class LocalStorageService extends ChangeNotifier {
  static const String boxName = 'diagnosis_records';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(boxName);
  }

  Future<void> saveRecord(DiagnosisRecord record) async {
    final box = Hive.box<Map>(boxName);
    await box.put(record.id, record.toMap());
    notifyListeners();
  }

  Future<void> updateRecord(DiagnosisRecord record) async {
    final box = Hive.box<Map>(boxName);
    await box.put(record.id, record.toMap());
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    final box = Hive.box<Map>(boxName);
    await box.delete(id);
    notifyListeners();
  }

  List<DiagnosisRecord> getRecords() {
    if (!Hive.isBoxOpen(boxName)) return [];
    final box = Hive.box<Map>(boxName);
    final records = box.values.map((e) => DiagnosisRecord.fromMap(e)).toList();
    records.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return records;
  }

  DiagnosisRecord? getRecord(String id) {
    if (!Hive.isBoxOpen(boxName)) return null;
    final box = Hive.box<Map>(boxName);
    final data = box.get(id);
    if (data != null) {
      return DiagnosisRecord.fromMap(data);
    }
    return null;
  }
}
