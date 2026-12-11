import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/utils/haptic_feedback_utils.dart';

/// Top Rated Technicians Near You in Urban Company–inspired card layout.
class TrustedTechniciansTray extends ConsumerWidget {
  const TrustedTechniciansTray({super.key});

  static final List<Map<String, dynamic>> _trustedWorkers = [
    {
      'id': 'w_ramesh_plumber',
      'name': 'Ramesh K.',
      'specialty': 'AC & Appliance Expert',
      'rating': '4.9',
      'reviews': '530+',
      'experience': '5+ years',
      'jobs': '620+ jobs',
      'eta': '10 min away',
      'icon': Icons.ac_unit_rounded,
      'startColor': const Color(0xFF0369A1),
      'endColor': const Color(0xFF0284C7),
      'query': 'AC Service',
    },
    {
      'id': 'w_suresh_electrician',
      'name': 'Suresh V.',
      'specialty': 'Fan & Electrical Specialist',
      'rating': '4.8',
      'reviews': '480+',
      'experience': '4+ years',
      'jobs': '480+ jobs',
      'eta': '15 min away',
      'icon': Icons.bolt_rounded,
      'startColor': const Color(0xFFEA580C),
      'endColor': const Color(0xFFD97706),
      'query': 'Electrician',
    },
    {
      'id': 'w_manju_ac',
      'name': 'Manjunath',
      'specialty': 'AC, Geyser & General Repair',
      'rating': '4.8',
      'reviews': '530+',
      'experience': '5+ years',
      'jobs': '530+ jobs',
      'eta': '12 min away',
      'icon': Icons.plumbing_rounded,
      'startColor': const Color(0xFF047857),
      'endColor': const Color(0xFF059669),
      'query': 'Plumber',
    },
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 21,
                  color: Color(0xFF065F46),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Top Rated Technicians Near You',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Verified, experienced and trusted professionals',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3 Technician Cards (3-column Row on desktop, horizontal scroll on mobile)
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 860;
              if (isDesktop) {
                return Row(
                  children: List.generate(_trustedWorkers.length, (index) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == _trustedWorkers.length - 1 ? 0 : 14,
                        ),
                        child: _buildTechnicianCard(context, _trustedWorkers[index]),
                      ),
                    );
                  }),
                );
              }
              return SizedBox(
                height: 222,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _trustedWorkers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: 290,
                    child: _buildTechnicianCard(context, _trustedWorkers[index]),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTechnicianCard(BuildContext context, Map<String, dynamic> worker) {
    bool isHovered = false;
    final startColor = worker['startColor'] as Color;
    final endColor = worker['endColor'] as Color;
    final icon = worker['icon'] as IconData;

    void openBooking() {
      AppHaptics.mediumSnap();
      final query = Uri.encodeComponent(worker['query'] as String);
      context.push('/user/worker-search?service=$query');
    }

    return StatefulBuilder(
      builder: (context, setLocal) => RepaintBoundary(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setLocal(() => isHovered = true),
          onExit: (_) => setLocal(() => isHovered = false),
          child: GestureDetector(
            onTap: openBooking,
            child: AnimatedScale(
              scale: isHovered ? 1.022 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 170),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(0, isHovered ? -4 : 0, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isHovered ? startColor : const Color(0xFFE2E8F0),
                    width: isHovered ? 1.6 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isHovered
                          ? startColor.withValues(alpha: 0.20)
                          : const Color(0x080F172A),
                      blurRadius: isHovered ? 22 : 10,
                      offset: Offset(0, isHovered ? 8 : 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Rounded Visual Stage + Floating White "Book" Pill
                    Container(
                      height: 112,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [startColor, endColor],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned(
                            top: -28,
                            right: -20,
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.10),
                              ),
                            ),
                          ),
                          // Centered Trade Icon Squircle
                          Center(
                            child: AnimatedScale(
                              scale: isHovered ? 1.1 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutBack,
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    width: 1.3,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Icon(icon, color: Colors.white, size: 25),
                              ),
                            ),
                          ),
                          // Top-left: Online + ETA Pill
                          Positioned(
                            top: 9,
                            left: 9,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6.5,
                                    height: 6.5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF16A34A),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    worker['eta'] as String,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Top-right: Rating Pill
                          Positioned(
                            top: 9,
                            right: 9,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${worker['rating']} (${worker['reviews']})',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Bottom-right: Floating White "Book" Pill (Urban Company style)
                          Positioned(
                            bottom: 9,
                            right: 9,
                            child: Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              elevation: 2,
                              shadowColor: const Color(0x240F172A),
                              child: InkWell(
                                onTap: openBooking,
                                borderRadius: BorderRadius.circular(11),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5.5),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Book',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: startColor,
                                          height: 1.1,
                                        ),
                                      ),
                                      Text(
                                        'Available',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF64748B),
                                          height: 1.15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Line 1: Technician Name + Verified Check
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            worker['name'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.verified_rounded,
                          size: 15,
                          color: Color(0xFF059669),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),

                    // Line 2: Specialty
                    Text(
                      worker['specialty'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 3),

                    // Line 3: Experience • Jobs • Trained & Verified
                    Text(
                      '${worker['experience']} • ${worker['jobs']} • Trained & Verified',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
