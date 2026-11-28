import 'package:flutter/material.dart';
import 'ui/home_screen.dart';
import 'ui/theme/cropsight_theme.dart';

class CropSightApp extends StatelessWidget {
  const CropSightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CropSight',
      debugShowCheckedModeBanner: false,
      theme: CropSightTheme.buildTheme(),
      home: const HomeScreen(),
    );
  }
}
