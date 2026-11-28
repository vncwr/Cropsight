import 'package:flutter/material.dart';

class CropSightTheme {
  static const Color brand = Color(0xFF2E7D32);
  static const Color brandDark = Color(0xFF1B5E20);
  static const Color brandPressed = Color(0xFF27692B);
  static const Color brandMid = Color(0xFF388E3C);
  static const Color brandBarSecondary = Color(0xFF43A047);
  static const Color brandSoft = Color(0xFFE8F5E9);
  static const Color brandBorder = Color(0xFFA5D6A7);
  static const Color brandBorderSoft = Color(0xFFC8E6C9);

  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF5F5F5);
  static const Color cameraFooter = Color(0xFFF3F6F3);
  static const Color dialogSurface = Color(0xFFF7FBF2);

  static const Color border = Color(0xFFE0E0E0);
  static const Color divider = Color(0xFFEEEEEE);

  static const Color textPrimary = Color(0xFF1C1C1C);
  static const Color textBody = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF616161);
  static const Color textMuted = Color(0xFF757575);
  static const Color textHint = Color(0xFF9E9E9E);

  static const Color betaBg = Color(0xFFFFF3E0);
  static const Color betaText = Color(0xFFE65100);

  static const Color danger = Color(0xFFC62828);
  static const Color dangerHover = Color(0xFFFFEBEE);

  static const Color severityCritical = Color(0xFFF44336);
  static const Color severitySevere = Color(0xFFFF9800);
  static const Color severityModerate = Color(0xFFF9A825);
  static const Color severityMild = Color(0xFF4CAF50);
  static const Color severityHealthy = Color(0xFF2E7D32);

  static Color severityColor(String level) {
    switch (level) {
      case 'Critical':
        return severityCritical;
      case 'Severe':
        return severitySevere;
      case 'Moderate':
        return severityModerate;
      case 'Healthy':
        return severityHealthy;
      case 'Mild':
      default:
        return severityMild;
    }
  }

  static ThemeData buildTheme() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.light,
      primary: brand,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.1,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(color: brandDark),
      ),
      dividerColor: border,
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: textPrimary,
          height: 1.27,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 14.5,
          color: textBody,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: textBody,
          height: 1.45,
        ),
      ),
    );
  }
}
