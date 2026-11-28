import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import '../models/crop_catalog.dart';

class CropProvider extends ChangeNotifier {
  static const String _boxKey = 'app_settings';
  static const String _cropKey = 'selected_crop';

  String _selectedCropId = 'rice';

  String get selectedCropId => _selectedCropId;
  CropModule get selectedCrop => CropCatalog.cropById(_selectedCropId);

  CropProvider() {
    _loadCrop();
  }

  void _loadCrop() {
    if (!Hive.isBoxOpen(_boxKey)) return;
    final box = Hive.box(_boxKey);
    final saved = box.get(_cropKey, defaultValue: 'rice') as String?;
    _selectedCropId = CropCatalog.cropById(saved).id;
  }

  Future<void> setCrop(String cropId) async {
    final validId = CropCatalog.cropById(cropId).id;
    if (_selectedCropId == validId) return;
    _selectedCropId = validId;
    if (Hive.isBoxOpen(_boxKey)) {
      await Hive.box(_boxKey).put(_cropKey, validId);
    }
    notifyListeners();
  }
}
