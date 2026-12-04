// lib/features/worker/screens/widgets/active_job_map_widgets.dart
// ═══════════════════════════════════════════════════════════════════
// Vector mini-map preview with animated Bezier route, gliding scooter,
// pulsing destination indicator, and launch navigation widget.
// ═══════════════════════════════════════════════════════════════════

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:jugaad_mvp/core/theme/worker_app_theme.dart';

class MockMiniMap extends StatefulWidget {
  final double height;
  final double radius;
  final double? userLat;
  final double? userLng;

  const MockMiniMap({
    super.key,
    this.height = 180.0,
    this.radius = 12.0,
    this.userLat,
    this.userLng,
  });

  @override
  State<MockMiniMap> createState() => _MockMiniMapState();
}

class _MockMiniMapState extends State<MockMiniMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _routeController;

  @override
  void initState() {
    super.initState();
    _routeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _routeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: WorkerAppTheme.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _routeController,
                builder: (context, _) => CustomPaint(
                  painter: MapVectorPainter(t: _routeController.value),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF059669),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'LIVE ROUTE',
                      style: WorkerAppTheme.label(
                        color: const Color(0xFF0F172A),
                        size: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: GestureDetector(
                onTap: () async {
                  if (widget.userLat != null && widget.userLng != null) {
                    final nativeUri = Uri.parse(
                        'google.navigation:q=${widget.userLat},${widget.userLng}&mode=d');
                    final webUri = Uri.parse(
                        'https://www.google.com/maps/dir/?api=1&destination=${widget.userLat},${widget.userLng}&travelmode=driving');
                    if (await canLaunchUrl(nativeUri)) {
                      await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
                    } else if (await canLaunchUrl(webUri)) {
                      await launchUrl(webUri, mode: LaunchMode.externalApplication);
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Customer location not available for navigation')),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x260F172A),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.navigation_rounded,
                        color: Color(0xFF34D399),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Navigate →',
                        style: WorkerAppTheme.label(
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MapPulseRing extends StatefulWidget {
  const MapPulseRing({super.key});

  @override
  State<MapPulseRing> createState() => _MapPulseRingState();
}

class _MapPulseRingState extends State<MapPulseRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          width: 50 * _pulseController.value,
          height: 50 * _pulseController.value,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: WorkerAppTheme.urgentRed.withValues(alpha: 1.0 - _pulseController.value),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

class MapVectorPainter extends CustomPainter {
  final double t;

  MapVectorPainter({this.t = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFF1F5F9), Color(0xFFECFDF5)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    final greenPaint = Paint()
      ..color = const Color(0xFFD1FAE5).withValues(alpha: 0.7)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(16, 18, w * 0.24, h * 0.25), const Radius.circular(8)),
      greenPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.68, h * 0.56, w * 0.22, h * 0.30), const Radius.circular(8)),
      greenPaint,
    );

    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(0, h * 0.32), Offset(w, h * 0.52), roadPaint);
    canvas.drawLine(Offset(w * 0.38, 0), Offset(w * 0.56, h), roadPaint);
    canvas.drawLine(Offset(0, h * 0.78), Offset(w, h * 0.68), roadPaint);

    // Curved Bezier Route
    final start = Offset(w * 0.14, h * 0.68);
    final end = Offset(w * 0.84, h * 0.36);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(w * 0.36, h * 0.24, w * 0.60, h * 0.80, end.dx, end.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final progress = 0.2 + 0.65 * (0.5 - 0.5 * math.cos(t * math.pi * 2));
    final currentLen = metric.length * progress;

    canvas.drawPath(
      metric.extractPath(0, currentLen),
      Paint()
        ..color = const Color(0xFF059669)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    // Pulsing Destination Ring
    final pulse = (t * 2) % 1.0;
    canvas.drawCircle(
      end,
      14 + 16 * pulse,
      Paint()..color = WorkerAppTheme.urgentRed.withValues(alpha: (1 - pulse) * 0.28),
    );
    canvas.drawCircle(end, 11, Paint()..color = Colors.white);
    canvas.drawCircle(end, 8, Paint()..color = WorkerAppTheme.urgentRed);

    // Gliding Scooter Pin
    final tangent = metric.getTangentForOffset(currentLen);
    if (tangent != null) {
      final pos = tangent.position;
      canvas.drawCircle(
        pos,
        16 + 6 * pulse,
        Paint()..color = const Color(0xFF059669).withValues(alpha: (1 - pulse) * 0.25),
      );
      canvas.drawCircle(pos, 12, Paint()..color = Colors.white);
      canvas.drawCircle(pos, 9, Paint()..color = const Color(0xFF059669));
    }
  }

  @override
  bool shouldRepaint(covariant MapVectorPainter oldDelegate) => oldDelegate.t != t;
}
