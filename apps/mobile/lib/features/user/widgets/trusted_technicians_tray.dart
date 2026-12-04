import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/utils/haptic_feedback_utils.dart';

/// Top Rated Technicians Near You + 4-pillar Verification & Warranty Trust Bar.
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
      'icon': Icons.build_rounded,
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
      'icon': Icons.home_repair_service_rounded,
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
      'icon': Icons.settings_rounded,
      'query': 'Plumber',
    },
  ];

  static const List<Map<String, dynamic>> _trustPillars = [
    {
      'icon': Icons.verified_user_outlined,
      'title': 'Verified Technicians',
      'subtitle': 'Background & skill checked',
    },
    {
      'icon': Icons.schedule_rounded,
      'title': 'On-time Service',
      'subtitle': 'As per your booking',
    },
    {
      'icon': Icons.monetization_on_outlined,
      'title': 'Transparent Pricing',
      'subtitle': 'No hidden charges',
    },
    {
      'icon': Icons.workspace_premium_outlined,
      'title': 'Service Warranty',
      'subtitle': 'On eligible repairs',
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
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 21,
                  color: Color(0xFFEA580C),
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
                height: 176,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _trustedWorkers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: 340,
                    child: _buildTechnicianCard(context, _trustedWorkers[index]),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Bottom 4-Pillar Trust Strip
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 720;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFED7AA).withValues(alpha: 0.7)),
                ),
                child: isWide
                    ? Row(
                        children: List.generate(_trustPillars.length, (index) {
                          final pillar = _trustPillars[index];
                          return Expanded(
                            child: Row(
                              children: [
                                Expanded(child: _buildTrustPillarItem(pillar)),
                                if (index < _trustPillars.length - 1)
                                  Container(
                                    width: 1,
                                    height: 30,
                                    margin: const EdgeInsets.symmetric(horizontal: 10),
                                    color: const Color(0xFFFED7AA),
                                  ),
                              ],
                            ),
                          );
                        }),
                      )
                    : Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        children: _trustPillars
                            .map((p) => SizedBox(
                                  width: (constraints.maxWidth - 48) / 2,
                                  child: _buildTrustPillarItem(p),
                                ))
                            .toList(),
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
    return StatefulBuilder(
      builder: (context, setLocal) => MouseRegion(
        onEnter: (_) => setLocal(() => isHovered = true),
        onExit: (_) => setLocal(() => isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, isHovered ? -2 : 0, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHovered ? const Color(0xFFEA580C) : const Color(0xFFE2E8F0),
              width: isHovered ? 1.4 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: isHovered
                    ? const Color(0xFF0F172A).withValues(alpha: 0.08)
                    : const Color(0x080F172A),
                blurRadius: isHovered ? 16 : 10,
                offset: Offset(0, isHovered ? 6 : 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top row: Icon box + Name & Specialty + Amber Rating Badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      worker['icon'] as IconData,
                      color: const Color(0xFFEA580C),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                worker['name'] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: Color(0xFFEA580C),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          worker['specialty'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 3),
                        Text(
                          '${worker['rating']} (${worker['reviews']})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Middle row: Experience | Jobs | Trained & Verified
              Row(
                children: [
                  _metaChip(Icons.calendar_today_outlined, worker['experience'] as String),
                  const SizedBox(width: 10),
                  _metaChip(Icons.layers_outlined, worker['jobs'] as String),
                  const SizedBox(width: 10),
                  Flexible(
                    child: _metaChip(Icons.verified_user_outlined, 'Trained & Verified'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 10),

              // Bottom row: ETA + Available Now + Book Now CTA
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, size: 13, color: Color(0xFFEA580C)),
                  const SizedBox(width: 3),
                  Text(
                    worker['eta'] as String,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF059669),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Available Now',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    height: 30,
                    child: ElevatedButton(
                      onPressed: () {
                        AppHaptics.mediumSnap();
                        final query = Uri.encodeComponent(worker['query'] as String);
                        context.push('/user/worker-search?service=$query');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEA580C),
                        foregroundColor: Colors.white,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Book Now',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(Icons.arrow_forward_rounded, size: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: const Color(0xFF64748B)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrustPillarItem(Map<String, dynamic> pillar) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFED7AA)),
          ),
          alignment: Alignment.center,
          child: Icon(
            pillar['icon'] as IconData,
            size: 17,
            color: const Color(0xFFEA580C),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pillar['title'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                pillar['subtitle'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
