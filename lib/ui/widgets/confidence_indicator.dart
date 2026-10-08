import 'package:flutter/material.dart';

class ConfidenceIndicator extends StatelessWidget {
  final double confidence;

  const ConfidenceIndicator({Key? key, required this.confidence}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isLowConfidence = confidence < 0.6;
    final Color color = isLowConfidence ? Colors.orange : Colors.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Confidence Level:'),
            Text(
              '${(confidence * 100).toStringAsFixed(1)}%',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: confidence,
          backgroundColor: color.withOpacity(0.2),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
        if (isLowConfidence) ...[
          const SizedBox(height: 8),
          const Text(
            'Low confidence. Consider taking another clear photo.',
            style: TextStyle(color: Colors.orange, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
