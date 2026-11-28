import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../localization/language_provider.dart';
import '../theme/cropsight_theme.dart';

class ConfidenceIndicator extends StatelessWidget {
  final double confidence;

  const ConfidenceIndicator({super.key, required this.confidence});

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final clamped = confidence.clamp(0.0, 1.0);
    final bool isLowConfidence = clamped < 0.6;
    final Color barColor =
        isLowConfidence ? const Color(0xFFFF9800) : CropSightTheme.brand;
    final Color trackColor =
        isLowConfidence ? const Color(0xFFFFE0B2) : CropSightTheme.brandBorderSoft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: LinearProgressIndicator(
                    value: clamped,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${lang.t('confidence')}: ${(clamped * 100).toStringAsFixed(1)}%',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF424242),
              ),
            ),
          ],
        ),
        if (isLowConfidence) ...[
          const SizedBox(height: 6),
          const Text(
            'Low confidence. Consider taking another clear photo.',
            style: TextStyle(color: Color(0xFFE65100), fontSize: 12),
          ),
        ],
      ],
    );
  }
}
