import 'dart:math';
import 'package:flutter/material.dart';

class VectorRadarMap extends StatelessWidget {
  final double? latitude;
  final double? longitude;
  final double? windDeg;
  final double? windSpeed;
  final List<Map<String, dynamic>>? nearbySources;

  const VectorRadarMap({
    Key? key,
    this.latitude,
    this.longitude,
    this.windDeg,
    this.windSpeed,
    this.nearbySources,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Geospatial Dispersion Diagram',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Text(
                'Scale: 2.0 km',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black54),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAF9), // Clean neutral scientific background
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Stack(
            children: [
              CustomPaint(
                size: const Size(double.infinity, 250),
                painter: _ScientificDiagramPainter(
                  windDeg: windDeg,
                  windSpeed: windSpeed,
                  nearbySources: nearbySources ?? [],
                ),
              ),
              Positioned(
                bottom: 8,
                left: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2E7D32),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text('GPS Field Origin', style: TextStyle(color: Colors.black87, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 2,
                          color: const Color(0xFF1565C0),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Wind Trajectory (${windSpeed ?? 0} m/s)',
                          style: const TextStyle(color: Colors.black87, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 8,
                right: 12,
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFC62828),
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('Nearby Target Site', style: TextStyle(color: Colors.black87, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScientificDiagramPainter extends CustomPainter {
  final double? windDeg;
  final double? windSpeed;
  final List<Map<String, dynamic>> nearbySources;

  _ScientificDiagramPainter({
    required this.windDeg,
    required this.windSpeed,
    required this.nearbySources,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = min(size.width, size.height) * 0.42;

    // Academic grid rings (500m, 1000m, 1500m, 2000m)
    final ringPaint = Paint()
      ..color = Colors.grey.shade300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(center, (maxRadius / 4) * i, ringPaint);
    }

    // Thin coordinate crosshairs
    final axisPaint = Paint()
      ..color = Colors.grey.shade300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.drawLine(Offset(center.dx, center.dy - maxRadius), Offset(center.dx, center.dy + maxRadius), axisPaint);
    canvas.drawLine(Offset(center.dx - maxRadius, center.dy), Offset(center.dx + maxRadius, center.dy), axisPaint);

    // Cardinal Labels
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    void drawLabel(String text, Offset pos) {
      textPainter.text = TextSpan(
        text: text,
        style: TextStyle(color: Colors.grey.shade600, fontSize: 10, fontWeight: FontWeight.bold),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(pos.dx - textPainter.width / 2, pos.dy - textPainter.height / 2));
    }

    drawLabel('N', Offset(center.dx, center.dy - maxRadius - 9));
    drawLabel('S', Offset(center.dx, center.dy + maxRadius + 9));
    drawLabel('E', Offset(center.dx + maxRadius + 10, center.dy));
    drawLabel('W', Offset(center.dx - maxRadius - 10, center.dy));

    // Distance labels on rings
    void drawDistance(String text, double radius) {
      textPainter.text = TextSpan(
        text: text,
        style: TextStyle(color: Colors.grey.shade400, fontSize: 8),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(center.dx + 4, center.dy - radius + 2));
    }

    drawDistance('1.0 km', (maxRadius / 4) * 2);
    drawDistance('2.0 km', maxRadius);

    // Wind Trajectory Vector (Technical deep blue arrow)
    if (windDeg != null) {
      final downstreamRad = ((windDeg! + 180) % 360 - 90) * (pi / 180);
      final arrowLen = maxRadius * 0.78;
      final arrowEnd = Offset(
        center.dx + arrowLen * cos(downstreamRad),
        center.dy + arrowLen * sin(downstreamRad),
      );

      final windPaint = Paint()
        ..color = const Color(0xFF1565C0)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      canvas.drawLine(center, arrowEnd, windPaint);

      // Arrowhead
      final headLength = 9.0;
      final headAngle = 22 * (pi / 180);
      final p1 = Offset(
        arrowEnd.dx - headLength * cos(downstreamRad - headAngle),
        arrowEnd.dy - headLength * sin(downstreamRad - headAngle),
      );
      final p2 = Offset(
        arrowEnd.dx - headLength * cos(downstreamRad + headAngle),
        arrowEnd.dy - headLength * sin(downstreamRad + headAngle),
      );

      final path = Path()
        ..moveTo(arrowEnd.dx, arrowEnd.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();

      final headPaint = Paint()
        ..color = const Color(0xFF1565C0)
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, headPaint);
    }

    // Nearby Sources (Geometric technical markers: red square with border)
    final markerPaint = Paint()
      ..color = const Color(0xFFC62828)
      ..style = PaintingStyle.fill;
    final markerBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var source in nearbySources) {
      final distanceM = (source['distance_m'] as num?)?.toDouble() ?? 1000.0;
      final bearingDeg = (source['bearing_deg'] as num?)?.toDouble() ?? 0.0;

      final r = (distanceM / 2000.0).clamp(0.1, 1.0) * maxRadius;
      final rad = (bearingDeg - 90) * (pi / 180);
      final pinPos = Offset(center.dx + r * cos(rad), center.dy + r * sin(rad));

      // Draw neat square marker
      final rect = Rect.fromCenter(center: pinPos, width: 7, height: 7);
      canvas.drawRect(rect, markerPaint);
      canvas.drawRect(rect, markerBorder);
    }

    // Field Center Target Marker
    final centerCore = Paint()
      ..color = const Color(0xFF2E7D32)
      ..style = PaintingStyle.fill;
    final centerBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(center, 4, centerCore);
    canvas.drawCircle(center, 4, centerBorder);
  }

  @override
  bool shouldRepaint(covariant _ScientificDiagramPainter oldDelegate) {
    return oldDelegate.windDeg != windDeg ||
        oldDelegate.windSpeed != windSpeed ||
        oldDelegate.nearbySources != nearbySources;
  }
}
