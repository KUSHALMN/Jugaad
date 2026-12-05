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

          // ── HOTSPOT ZONE TABS / CHIPS WITH SURGE BADGES ──
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: hotspots.length,
              separatorBuilder: (context, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final zone = hotspots[index];
                final isSelected = index == _selectedZoneIndex;
                return MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedZoneIndex = index;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? const LinearGradient(
                                colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                              )
                            : null,
                        color: isSelected ? null : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFEA580C) : const Color(0xFFE2E8F0),
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFF97316).withValues(alpha: 0.28),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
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
                              color: isSelected ? Colors.white : const Color(0xFF334155),
                            ),
                          ),
                          if (zone.surgeBonus > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : const Color(0xFFFFEDD5),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '+₹${zone.surgeBonus}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected ? Colors.white : const Color(0xFFC2410C),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // ── 360° TACTICAL DEMAND RADAR HUD ──
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 500;
              final scopeSize = isWide ? 132.0 : 104.0;
              return Container(
                width: double.infinity,
                padding: EdgeInsets.all(isWide ? 14 : 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF090F1D), Color(0xFF0F172A), Color(0xFF111C33)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF1E293B), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Left: Dedicated Radar Scope (no wasted void)
                    SizedBox(
                      width: scopeSize,
                      height: scopeSize,
                      child: AnimatedBuilder(
                        animation: _sweepController,
                        builder: (context, _) => CustomPaint(
                          painter: _RadarScopePainter(
                            sweepAngle: _sweepController.value * math.pi * 2,
                            hotspotsCount: hotspots.length,
                            selectedIndex: _selectedZoneIndex.clamp(0, hotspots.length - 1),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: isWide ? 18 : 12),
                    // Right: Live Telemetry HUD
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF064E3B).withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFF10B981).withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF34D399),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'TARGET LOCKED',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF6EE7B7),
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (activeZone.surgeBonus > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Text(
                                    '⚡ +₹${activeZone.surgeBonus} / job',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFFCD34D),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activeZone.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: isWide ? 16 : 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${activeZone.activeRequestsCount} live requests • ${activeZone.surgeReason}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _buildHudStatPill(
                                icon: Icons.two_wheeler_rounded,
                                label: '$distanceText • ~${driveMinutes}m',
                                color: const Color(0xFF34D399),
                              ),
                              if (isWide)
                                _buildHudStatPill(
                                  icon: Icons.handyman_rounded,
                                  label: activeZone.dominantTrade,
                                  color: const Color(0xFF93C5FD),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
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

  Widget _buildHudStatPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.92),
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
    final maxR = math.min(size.width, size.height) * 0.46;

    // Subtle emerald radar backing glow
    canvas.drawCircle(
      center,
      maxR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF065F46).withValues(alpha: 0.25),
            const Color(0xFF0F172A).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxR)),
    );

    final ringPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in [0.38, 0.68, 1.0]) {
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    // Crosshairs + 45° diagonal tactical axes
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
    final diagPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.1)
      ..strokeWidth = 0.8;
    final diagOffset = maxR * 0.707;
    canvas.drawLine(
      Offset(center.dx - diagOffset, center.dy - diagOffset),
      Offset(center.dx + diagOffset, center.dy + diagOffset),
      diagPaint,
    );
    canvas.drawLine(
      Offset(center.dx + diagOffset, center.dy - diagOffset),
      Offset(center.dx - diagOffset, center.dy + diagOffset),
      diagPaint,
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

    // Glowing leading edge of radar sweep beam
    final beamEndAngle = sweepAngle + math.pi * 0.65;
    canvas.drawLine(
      center,
      Offset(
        center.dx + math.cos(beamEndAngle) * maxR,
        center.dy + math.sin(beamEndAngle) * maxR,
      ),
      Paint()
        ..color = const Color(0xFF34D399).withValues(alpha: 0.75)
        ..strokeWidth = 1.6,
    );

    final pulseProgress = (sweepAngle / (math.pi * 2)) % 1.0;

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
        // Expanding ping ripple around selected target zone
        final rippleRadius = 6.0 + (pulseProgress * 12.0);
        canvas.drawCircle(
          pt,
          rippleRadius,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: (1.0 - pulseProgress) * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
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
