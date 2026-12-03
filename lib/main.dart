import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';
import 'app.dart';
import 'diagnosis/inference_service.dart';
import 'localization/language_provider.dart';
import 'providers/crop_provider.dart';
import 'storage/local_storage_service.dart';
import 'sync/sync_service.dart';

List<CameraDescription> cameras = [];

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final syncService = SyncService();
    await syncService.syncPendingRecords();
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    try {
      cameras = await availableCameras();
    } catch (e) {
      debugPrint('Error initializing cameras: $e');
    }
  }

  await LocalStorageService.init();

  // Open settings box for language, crop module, and tutorial state
  await Hive.openBox('app_settings');

  if (kIsWeb) {
    // Let web UI render immediately while @litertjs/core WASM + 18.14 MB model warm up.
    unawaited(InferenceService.init());
  } else {
    await InferenceService.init();
    try {
      Workmanager().initialize(
        callbackDispatcher,
      );
      Workmanager().registerPeriodicTask(
        '1',
        'backgroundSync',
        frequency: const Duration(minutes: 15),
      );
    } catch (e) {
      debugPrint('Workmanager initialization notice: $e');
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocalStorageService()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => CropProvider()),
      ],
      child: const CropSightApp(),
    ),
  );
}
