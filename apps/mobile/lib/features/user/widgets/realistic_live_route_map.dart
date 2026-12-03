import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Realistic animated neighborhood route canvas for live technician tracking.
/// Renders a subtle street grid, curved arterial route with animated dash flow,
/// smoothly gliding scooter along the Bezier path, and pulsing home pin.
class RealisticLiveRouteMap extends StatefulWidget {
  final bool isWorking;
  final String statusLabel;

  const RealisticLiveRouteMap({
    super.key,
    required this.isWorking,
    this.statusLabel = '6 mins • 1.2 km away',
  });

  @override
  State<RealisticLiveRouteMap> createState() => _RealisticLiveRouteMapState();
}

class _RealisticLiveRouteMapState extends State<RealisticLiveRouteMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // Smooth ping-pong glide along route when en-route, or parked at home when working
        final progress = widget.isWorking
            ? 0.96
            : (0.18 + 0.68 * (0.5 - 0.5 * math.cos(t * math.pi * 2)));

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _LiveRouteMapPainter(
                  progress: progress,
                  dashPhase: -t * 60.0, // exact multiple of dash+gap (15px) for seamless forward flow
                  pulsePhase: (t * 2) % 1.0,
                  isWorking: widget.isWorking,
                ),
              ),
            ),

            // Top-left Origin Landmark Pill with smooth AnimatedSwitcher morph
            Positioned(
              top: 14,
              left: 14,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.isWorking
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.2),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Row(
                    key: ValueKey('${widget.isWorking}_${widget.statusLabel}'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt_rounded, size: 14, color: Color(0xFF0D7844)),
                      const SizedBox(width: 5),
                      Text(
                        widget.isWorking ? 'Technician On Site' : widget.statusLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Top-right LIVE TRACK Pill
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(
                          alpha: 0.55 + 0.45 * math.sin(t * math.pi * 6).abs(),
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'LIVE TRACK',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFDC2626),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom-left Landmark Cue
            Positioned(
              bottom: 12,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Gokulam Main Rd → Your Home',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LiveRouteMapPainter extends CustomPainter {
  final double progress;
  final double dashPhase;
  final double pulsePhase;
  final bool isWorking;

  _LiveRouteMapPainter({
    required this.progress,
    required this.dashPhase,
    required this.pulsePhase,
    required this.isWorking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft map canvas background
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFF1F5F9), Color(0xFFF8FAFC), Color(0xFFECFDF5)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Subtle neighborhood street blocks & park zones
    final blockPaint = Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.45);
    final parkPaint = Paint()..color = const Color(0xFFD1FAE5).withValues(alpha: 0.55);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.08, h * 0.18, w * 0.18, h * 0.28), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.36, h * 0.14, w * 0.22, h * 0.24), const Radius.circular(8)), parkPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.66, h * 0.22, w * 0.18, h * 0.22), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, h * 0.62, w * 0.24, h * 0.22), const Radius.circular(8)), blockPaint);

    // 3. Arterial street grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, h * 0.48), Offset(w, h * 0.52), gridPaint);
    canvas.drawLine(Offset(w * 0.30, 0), Offset(w * 0.34, h), gridPaint);
    canvas.drawLine(Offset(w * 0.63, 0), Offset(w * 0.59, h), gridPaint);

    // 4. Curved Bezier Route Path (Worker Origin -> Customer Home)
    final start = Offset(w * 0.12, h * 0.54);
    final end = Offset(w * 0.86, h * 0.64);
    final routePath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        w * 0.34,
        h * 0.26,
        w * 0.62,
        h * 0.84,
        end.dx,
        end.dy,
      );

    // Route casing (white border)
    canvas.drawPath(
      routePath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );

    // Remaining route (soft slate)
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    // Completed + animated dashed route along PathMetrics
    final metrics = routePath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final totalLen = metric.length;
    final currentLen = totalLen * progress;

    final completedPath = metric.extractPath(0, currentLen);
    // Soft emerald glow under active completed route
    canvas.drawPath(
      completedPath,
      Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      completedPath,
      Paint()
        ..color = const Color(0xFF0D7844)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    // Flowing animated dashes ahead of scooter
    final remainingPath = metric.extractPath(currentLen, totalLen);
    _drawDashedPath(
      canvas,
      remainingPath,
      Paint()
        ..color = const Color(0xFF2563EB).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
      dashLen: 8,
      gapLen: 7,
      phase: dashPhase,
    );

    // 5. Pulsing Customer Home Destination Marker
    final pulseRadius = 16.0 + 22.0 * pulsePhase;
    canvas.drawCircle(
      end,
      pulseRadius,
      Paint()..color = const Color(0xFF0D7844).withValues(alpha: (1 - pulsePhase) * 0.25),
    );
    canvas.drawCircle(end, 16, Paint()..color = Colors.white);
    canvas.drawCircle(end, 13, Paint()..color = const Color(0xFF0D7844));
    _paintCenteredIcon(canvas, Icons.home_rounded, end, Colors.white, 15);

    // 6. Smoothly Gliding Scooter Pin along Bezier Tangent
    final tangent = metric.getTangentForOffset(currentLen);
    if (tangent != null) {
      final pos = tangent.position;
      // Subtle bounce when riding
      final bounce = isWorking ? 0.0 : math.sin(dashPhase * 0.4) * 1.6;
      final scooterPos = Offset(pos.dx, pos.dy + bounce);

      // Soft aura
      canvas.drawCircle(
        scooterPos,
        22 + 8 * pulsePhase,
        Paint()..color = const Color(0xFF16A34A).withValues(alpha: (1 - pulsePhase) * 0.22),
      );
      // Drop shadow + white ring + emerald badge
      canvas.drawCircle(
        Offset(scooterPos.dx, scooterPos.dy + 2),
        17,
        Paint()..color = Colors.black.withValues(alpha: 0.16),
      );
      canvas.drawCircle(scooterPos, 17, Paint()..color = Colors.white);
      canvas.drawCircle(scooterPos, 14, Paint()..color = const Color(0xFF16A34A));
      _paintCenteredIcon(canvas, Icons.two_wheeler_rounded, scooterPos, Colors.white, 16);
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashLen,
    required double gapLen,
    required double phase,
  }) {
    for (final metric in path.computeMetrics()) {
      double distance = -(phase % (dashLen + gapLen));
      while (distance < metric.length) {
        final start = math.max(0.0, distance);
        final end = math.min(metric.length, distance + dashLen);
        if (end > start) {
          canvas.drawPath(metric.extractPath(start, end), paint);
        }
        distance += dashLen + gapLen;
      }
    }
  }

  void _paintCenteredIcon(
    Canvas canvas,
    IconData icon,
    Offset center,
    Color color,
    double size,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _LiveRouteMapPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.dashPhase != dashPhase ||
      oldDelegate.pulsePhase != pulsePhase ||
      oldDelegate.isWorking != isWorking;
}
