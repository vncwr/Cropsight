import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';
import 'package:camera/camera.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'app.dart';
import 'storage/local_storage_service.dart';
import 'sync/sync_service.dart';
import 'diagnosis/inference_service.dart';
import 'localization/language_provider.dart';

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
  
  try {
    cameras = await availableCameras();
  } catch (e) {
    print('Error initializing cameras: $e');
  }

  await LocalStorageService.init();

  // Open settings box for language preference
  await Hive.openBox('app_settings');

  await InferenceService.init();

  Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: false,
  );
  Workmanager().registerPeriodicTask(
    "1",
    "backgroundSync",
    frequency: const Duration(minutes: 15),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocalStorageService()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: const CropSightApp(),
    ),
  );
}