import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/services/demand_hotspot_service.dart';

/// Tactical Earnings Radar & Demand Hotspot Card for Worker Dashboard.
///
/// Visualizes live neighborhood booking spikes and active surge bonuses
/// (e.g., "+₹50 Weekend Rain Bonus in Gokulam") with 1-tap scooter navigation.
class DemandHotspotRadarCard extends StatefulWidget {
  final double currentLat;
  final double currentLng;
  final String city;
  final bool isAnimated;

  const DemandHotspotRadarCard({
    super.key,
    required this.currentLat,
    required this.currentLng,
    this.city = 'Mysuru',
    this.isAnimated = true,
  });

  @override
  State<DemandHotspotRadarCard> createState() => _DemandHotspotRadarCardState();
}

class _DemandHotspotRadarCardState extends State<DemandHotspotRadarCard>
    with SingleTickerProviderStateMixin {
  int _selectedZoneIndex = 0;
  late final AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    if (widget.isAnimated) {
      _sweepController.repeat();
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hotspots = DemandHotspotService.instance.getHotspots(city: widget.city);
    if (hotspots.isEmpty) return const SizedBox.shrink();

    final activeZone = hotspots[_selectedZoneIndex.clamp(0, hotspots.length - 1)];
    final distanceText = activeZone.formattedDistance(widget.currentLat, widget.currentLng);
    final driveMinutes = activeZone.estimatedScooterMinutes(widget.currentLat, widget.currentLng);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── RADAR HEADER WITH PULSING LIVE BEACON ──
          Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.isAnimated)
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFEF4444).withValues(alpha: 0.2),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat())
                        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.6, 1.6), duration: 1200.ms)
                        .fadeOut(duration: 1200.ms),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Live Demand Radar',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'High-booking clusters across ${widget.city}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⚡', style: TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(
                      'Surge Active',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── HOTSPOT ZONE TABS / CHIPS ──
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: hotspots.length,
              separatorBuilder: (context, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final zone = hotspots[index];
                final isSelected = index == _selectedZoneIndex;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedZoneIndex = index;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFF97316) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? const Color(0xFFEA580C) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(zone.demandTier.icon, style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 5),
                        Text(
                          zone.name,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // ── 360° SWEEPING DEMAND RADAR SCOPE ──
          Container(
            height: 124,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF1E293B)),
            ),
            clipBehavior: Clip.antiAlias,
            child: AnimatedBuilder(
              animation: _sweepController,
              builder: (context, _) => CustomPaint(
                painter: _RadarScopePainter(
                  sweepAngle: _sweepController.value * math.pi * 2,
                  hotspotsCount: hotspots.length,
                  selectedIndex: _selectedZoneIndex.clamp(0, hotspots.length - 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'TARGET: ${activeZone.name.toUpperCase()}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF34D399),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Text(
                        '$distanceText • ~${driveMinutes}m ride',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ── ACTIVE ZONE DETAIL CARD ──
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF7ED), Color(0xFFFFFBEB)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFED7AA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        activeZone.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (activeZone.surgeBonus > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEA580C),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '+₹${activeZone.surgeBonus} Bonus',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // Demand summary tagline
                Text(
                  activeZone.summaryTagline,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFC2410C),
                  ),
                ),
                const SizedBox(height: 10),

                // Dominant trade + Scooter ETA pill
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.handyman_rounded, color: Color(0xFF475569), size: 12),
                          const SizedBox(width: 4),
                          Text(
                            activeZone.dominantTrade,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.two_wheeler_rounded, color: Color(0xFF15803D), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '$driveMinutes mins ($distanceText)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── 1-TAP TWO-WHEELER NAVIGATION CTA ──
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      DemandHotspotService.instance.navigateToHotspot(activeZone);
                    },
                    icon: const Icon(Icons.navigation_rounded, color: Colors.white, size: 15),
                    label: Text(
                      'Navigate to ${activeZone.name}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF97316),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarScopePainter extends CustomPainter {
  final double sweepAngle;
  final int hotspotsCount;
  final int selectedIndex;

  _RadarScopePainter({
    required this.sweepAngle,
    required this.hotspotsCount,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.44;

    final ringPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in [0.42, 0.72, 1.0]) {
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    canvas.drawLine(
      Offset(center.dx - maxR, center.dy),
      Offset(center.dx + maxR, center.dy),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR),
      Offset(center.dx, center.dy + maxR),
      ringPaint,
    );

    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 0.65,
        colors: [
          const Color(0xFF10B981).withValues(alpha: 0.0),
          const Color(0xFF10B981).withValues(alpha: 0.34),
        ],
        transform: GradientRotation(sweepAngle),
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    canvas.drawCircle(center, maxR, sweepPaint);

    for (int i = 0; i < hotspotsCount; i++) {
      final angle = -math.pi / 3 + (i * (2 * math.pi / math.max(1, hotspotsCount)));
      final dist = maxR * (0.48 + ((i * 29) % 42) / 100.0);
      final pt = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      final isSel = i == selectedIndex;

      if (isSel) {
        canvas.drawLine(
          center,
          pt,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: 0.75)
            ..strokeWidth = 1.5,
        );
        canvas.drawCircle(
          pt,
          9,
          Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.25),
        );
      }

      canvas.drawCircle(
        pt,
        isSel ? 4.5 : 3.2,
        Paint()..color = isSel ? const Color(0xFFF59E0B) : const Color(0xFF34D399),
      );
    }

    canvas.drawCircle(center, 6, Paint()..color = Colors.white);
    canvas.drawCircle(center, 4, Paint()..color = const Color(0xFF059669));
  }

  @override
  bool shouldRepaint(covariant _RadarScopePainter oldDelegate) =>
      oldDelegate.sweepAngle != sweepAngle || oldDelegate.selectedIndex != selectedIndex;
}
