import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../diagnosis/severity_service.dart';

class VectorRadarMap extends StatelessWidget {
  final double? latitude;
  final double? longitude;
  final double? windDeg;
  final double? windSpeed;
  final List<Map<String, dynamic>>? nearbySources;
  final bool showHeader;

  const VectorRadarMap({
    super.key,
    this.latitude,
    this.longitude,
    this.windDeg,
    this.windSpeed,
    this.nearbySources,
    this.showHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final speedLabel = (windSpeed ?? 0).toStringAsFixed(1);
    final dirLabel =
        windDeg != null ? SeverityService.windDegToDirection(windDeg) : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader) ...[
          Text(
            'Geospatial Dispersion Diagram',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
        ],
        Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAF9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFD6D6D6)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Main radar canvas
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 42,
                child: CustomPaint(
                  painter: _DispersionRadarPainter(
                    windDeg: windDeg,
                    windSpeed: windSpeed,
                    windDirLabel: dirLabel,
                    nearbySources: nearbySources ?? const [],
                  ),
                ),
              ),

              // Scale badge top-right
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Scale: 2.0 km',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF616161),
                    ),
                  ),
                ),
              ),

              // Bottom centered legend bar
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.78),
                    border: const Border(
                      top: BorderSide(color: Color(0xFFE6E9E6)),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _legendItem(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2E7D32),
                            shape: BoxShape.circle,
                          ),
                        ),
                        label: 'GPS Field Origin',
                      ),
                      _legendItem(
                        child: Container(
                          width: 12,
                          height: 2,
                          color: const Color(0xFF1E88E5),
                        ),
                        label: 'Wind Trajectory ($speedLabel m/s)',
                      ),
                      _legendItem(
                        child: Container(
                          width: 8,
                          height: 8,
                          color: const Color(0xFFE53935),
                        ),
                        label: 'Nearby Target Site',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendItem({required Widget child, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF424242)),
        ),
      ],
    );
  }
}

class _DispersionRadarPainter extends CustomPainter {
  final double? windDeg;
  final double? windSpeed;
  final String windDirLabel;
  final List<Map<String, dynamic>> nearbySources;

  _DispersionRadarPainter({
    required this.windDeg,
    required this.windSpeed,
    required this.windDirLabel,
    required this.nearbySources,
  });

  Offset _pointAt(Offset center, double bearingDeg, double radius) {
    final rad = bearingDeg * math.pi / 180.0;
    return Offset(
      center.dx + radius * math.sin(rad),
      center.dy - radius * math.cos(rad),
    );
  }

  void _drawDashedCircle(Canvas canvas, Offset center, double radius, Paint paint) {
    const dashLen = 3.0;
    const gapLen = 3.0;
    final circumference = 2 * math.pi * radius;
    final stepAngle = (dashLen + gapLen) / radius;
    final dashAngle = dashLen / radius;
    final steps = (circumference / (dashLen + gapLen)).floor();

    for (int i = 0; i < steps; i++) {
      final start = i * stepAngle;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 2);
    final maxRadius = math.min(size.width, size.height) * 0.40;

    // Crosshair axes
    final axisPaint = Paint()
      ..color = const Color(0xFFBDBDBD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;

    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius - 4),
      Offset(center.dx, center.dy + maxRadius + 4),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx - maxRadius - 4, center.dy),
      Offset(center.dx + maxRadius + 4, center.dy),
      axisPaint,
    );

    // 4 dashed concentric scale rings (500m, 1km, 1.5km, 2km)
    for (int i = 1; i <= 4; i++) {
      final ringPaint = Paint()
        ..color = i == 4 ? const Color(0xFF9E9E9E) : const Color(0xFFBDBDBD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      _drawDashedCircle(canvas, center, (maxRadius / 4) * i, ringPaint);
    }

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    void drawText(
      String text,
      Offset pos, {
      required TextStyle style,
      bool centered = true,
      bool alignRight = false,
    }) {
      textPainter.text = TextSpan(text: text, style: style);
      textPainter.layout();
      final dx = centered
          ? pos.dx - textPainter.width / 2
          : (alignRight ? pos.dx - textPainter.width : pos.dx);
      final dy = centered ? pos.dy - textPainter.height / 2 : pos.dy;
      textPainter.paint(canvas, Offset(dx, dy));
    }

    // Ring distance labels
    const distStyle = TextStyle(color: Color(0xFF757575), fontSize: 8);
    drawText(
      '1.0 km',
      Offset(center.dx + 3, center.dy - maxRadius / 2 - 10),
      style: distStyle,
      centered: false,
    );
    drawText(
      '2.0 km',
      Offset(center.dx + 3, center.dy - maxRadius - 10),
      style: distStyle,
      centered: false,
    );

    // Cardinal labels
    const cardinalStyle = TextStyle(
      color: Color(0xFF424242),
      fontSize: 10,
      fontWeight: FontWeight.w700,
    );
    drawText('N', Offset(center.dx, center.dy - maxRadius - 11), style: cardinalStyle);
    drawText('S', Offset(center.dx, center.dy + maxRadius + 11), style: cardinalStyle);
    drawText('E', Offset(center.dx + maxRadius + 12, center.dy), style: cardinalStyle);
    drawText('W', Offset(center.dx - maxRadius - 12, center.dy), style: cardinalStyle);

    // Wind dispersion cone + trajectory arrow
    if (windDeg != null) {
      final deg = windDeg!;
      // Translucent ±18° blue wind fan
      final startRad = (deg - 18 - 90) * math.pi / 180.0;
      final sweepRad = 36 * math.pi / 180.0;
      final conePaint = Paint()
        ..color = const Color(0xFF1E88E5).withValues(alpha: 0.09)
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: maxRadius),
        startRad,
        sweepRad,
        true,
        conePaint,
      );

      final arrowEnd = _pointAt(center, deg, maxRadius * 0.78);
      final h1 = _pointAt(center, deg - 6, maxRadius * 0.62);
      final h2 = _pointAt(center, deg + 6, maxRadius * 0.62);

      final windPaint = Paint()
        ..color = const Color(0xFF1E88E5)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(center, arrowEnd, windPaint);

      final headPath = Path()
        ..moveTo(arrowEnd.dx, arrowEnd.dy)
        ..lineTo(h1.dx, h1.dy)
        ..lineTo(h2.dx, h2.dy)
        ..close();
      canvas.drawPath(
        headPath,
        Paint()
          ..color = const Color(0xFF1E88E5)
          ..style = PaintingStyle.fill,
      );

      if (windDirLabel.isNotEmpty) {
        final onRight = arrowEnd.dx >= center.dx;
        final labelStr = '$windDirLabel ${(windSpeed ?? 0).toStringAsFixed(1)} m/s';
        drawText(
          labelStr,
          Offset(arrowEnd.dx + (onRight ? 6 : -6), arrowEnd.dy - 5),
          style: const TextStyle(
            color: Color(0xFF1565C0),
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
          ),
          centered: false,
          alignRight: !onRight,
        );
      }
    }

    // Nearby Target Sites (red squares with white stroke)
    final markerFill = Paint()
      ..color = const Color(0xFFE53935)
      ..style = PaintingStyle.fill;
    final markerStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final source in nearbySources) {
      final distanceM = (source['distance_m'] as num?)?.toDouble() ?? 1000.0;
      final bearingDeg = (source['bearing_deg'] as num?)?.toDouble() ?? 0.0;
      final r = (distanceM / 2000.0).clamp(0.12, 0.98) * maxRadius;
      final pos = _pointAt(center, bearingDeg, r);
      final rect = Rect.fromCenter(center: pos, width: 7, height: 7);
      canvas.drawRect(rect, markerFill);
      canvas.drawRect(rect, markerStroke);
    }

    // GPS Field Origin halo + crisp green dot
    canvas.drawCircle(
      center,
      9,
      Paint()
        ..color = const Color(0xFF2E7D32).withValues(alpha: 0.15)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      4.2,
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      4.2,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _DispersionRadarPainter oldDelegate) {
    return oldDelegate.windDeg != windDeg ||
        oldDelegate.windSpeed != windSpeed ||
        oldDelegate.windDirLabel != windDirLabel ||
        oldDelegate.nearbySources != nearbySources;
  }
}
