import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/localization/app_localizations.dart';

class SymptomCardData {
  final String id;
  final String title;
  final String titleKannada;
  final String startingPrice;
  final String rating;
  final String etaLabel;
  final IconData icon;
  final Color accentColor;
  final Color bgGradientStart;
  final Color bgGradientEnd;
  final String skillTarget;

  const SymptomCardData({
    required this.id,
    required this.title,
    required this.titleKannada,
    required this.startingPrice,
    this.rating = '4.9',
    this.etaLabel = '15m',
    required this.icon,
    required this.accentColor,
    required this.bgGradientStart,
    required this.bgGradientEnd,
    required this.skillTarget,
  });
}

/// Urban Company-grade Symptom-First Discovery Carousel.
/// Anchors users around specific trade repair problems with crisp editorial cards.
class SymptomDiscoveryCarousel extends ConsumerWidget {
  final Function(SymptomCardData symptom)? onSymptomTap;

  const SymptomDiscoveryCarousel({
    super.key,
    this.onSymptomTap,
  });

  static const List<SymptomCardData> _symptoms = [
    SymptomCardData(
      id: 'fan_noise',
      title: 'Ceiling fan noisy?',
      titleKannada: 'ಫ್ಯಾನ್ ಶಬ್ದ ಮಾಡುತ್ತಿದೆಯೇ?',
      startingPrice: '₹149',
      rating: '4.9',
      etaLabel: '15m',
      icon: Icons.mode_fan_off_rounded,
      accentColor: Color(0xFF0F172A),
      bgGradientStart: Color(0xFFF1F5F9),
      bgGradientEnd: Color(0xFFE2E8F0),
      skillTarget: 'electrician',
    ),
    SymptomCardData(
      id: 'tap_leak',
      title: 'Water tap leaking?',
      titleKannada: 'ನಲ್ಲಿ ಸೋರುತ್ತಿದೆಯೇ?',
      startingPrice: '₹99',
      rating: '4.8',
      etaLabel: '12m',
      icon: Icons.plumbing_rounded,
      accentColor: Color(0xFF0284C7),
      bgGradientStart: Color(0xFFF0F9FF),
      bgGradientEnd: Color(0xFFE0F2FE),
      skillTarget: 'plumber',
    ),
    SymptomCardData(
      id: 'mcb_trip',
      title: 'Main MCB tripped?',
      titleKannada: 'ಎಂಸಿಬಿ ಟ್ರಿಪ್ ಆಗಿದೆಯೇ?',
      startingPrice: '₹199',
      rating: '4.9',
      etaLabel: '10m',
      icon: Icons.electric_bolt_rounded,
      accentColor: Color(0xFFD97706),
      bgGradientStart: Color(0xFFFFFBEB),
      bgGradientEnd: Color(0xFFFEF3C7),
      skillTarget: 'electrician',
    ),
    SymptomCardData(
      id: 'ac_cooling',
      title: 'AC not cooling?',
      titleKannada: 'ಎಸಿ ತಣ್ಣಗಾಗುತ್ತಿಲ್ಲವೇ?',
      startingPrice: '₹249',
      rating: '4.9',
      etaLabel: '20m',
      icon: Icons.ac_unit_rounded,
      accentColor: Color(0xFF0D7844),
      bgGradientStart: Color(0xFFF0FDF4),
      bgGradientEnd: Color(0xFFDCFCE7),
      skillTarget: 'ac_service',
    ),
    SymptomCardData(
      id: 'lap_slow',
      title: 'Laptop overheating?',
      titleKannada: 'ಲ್ಯಾಪ್ಟಾಪ್ ಬಿಸಿಯಾಗುತ್ತಿದೆಯೇ?',
      startingPrice: '₹299',
      rating: '4.8',
      etaLabel: '25m',
      icon: Icons.laptop_mac_rounded,
      accentColor: Color(0xFF4F46E5),
      bgGradientStart: Color(0xFFEEF2FF),
      bgGradientEnd: Color(0xFFE0E7FF),
      skillTarget: 'laptop_repair',
    ),
    SymptomCardData(
      id: 'door_lock',
      title: 'Door lock jammed?',
      titleKannada: 'ಬಾಗಿಲಿನ ಲಾಕ್ ಜಾಮ್ ಆಗಿದೆಯೇ?',
      startingPrice: '₹179',
      rating: '4.8',
      etaLabel: '18m',
      icon: Icons.lock_rounded,
      accentColor: Color(0xFFEA580C),
      bgGradientStart: Color(0xFFFFF7ED),
      bgGradientEnd: Color(0xFFFFEDD5),
      skillTarget: 'carpenter',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(translationsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.whatNeedsFixing,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr.instantDiagnosisPricing,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: Color(0xFF0D7844), size: 13),
                    const SizedBox(width: 4),
                    Text(
                      tr.arrival15Min,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D7844),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            if (isWide) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    for (int i = 0; i < _symptoms.length; i++) ...[
                      Expanded(
                        child: _UrbanSymptomCard(
                          item: _symptoms[i],
                          onTap: () => onSymptomTap?.call(_symptoms[i]),
                        ),
                      ),
                      if (i < _symptoms.length - 1) const SizedBox(width: 12),
                    ],
                  ],
                ),
              );
            }
            return SizedBox(
              height: 152,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                scrollDirection: Axis.horizontal,
                itemCount: _symptoms.length,
                separatorBuilder: (_, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) => SizedBox(
                  width: 182,
                  child: _UrbanSymptomCard(
                    item: _symptoms[index],
                    onTap: () => onSymptomTap?.call(_symptoms[index]),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _UrbanSymptomCard extends StatefulWidget {
  final SymptomCardData item;
  final VoidCallback onTap;

  const _UrbanSymptomCard({required this.item, required this.onTap});

  @override
  State<_UrbanSymptomCard> createState() => _UrbanSymptomCardState();
}

class _UrbanSymptomCardState extends State<_UrbanSymptomCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: 152,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _isHovered ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
              width: _isHovered ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: _isHovered
                    ? const Color(0x140F172A)
                    : const Color(0x080F172A),
                blurRadius: _isHovered ? 18 : 10,
                offset: Offset(0, _isHovered ? 6 : 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top: Crisp Icon Tile + Rating/ETA Pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: item.bgGradientStart,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: item.bgGradientEnd),
                    ),
                    child: Icon(item.icon, color: item.accentColor, size: 19),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 12),
                        const SizedBox(width: 2),
                        Text(
                          '${item.rating} • ${item.etaLabel}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Middle: Problem Title & Kannada Subtitle
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      letterSpacing: -0.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.titleKannada,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: 10.5,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),

              // Bottom: Hairline Divider + Upfront Price & Book Action
              Column(
                children: [
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Starts ',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            TextSpan(
                              text: item.startingPrice,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _isHovered ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Book →',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _isHovered ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
