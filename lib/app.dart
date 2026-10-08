import 'package:flutter/material.dart';
import 'ui/home_screen.dart';

class CropSightApp extends StatelessWidget {
  const CropSightApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CropSight',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
          brightness: Brightness.light,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
