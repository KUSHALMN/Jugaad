import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class JugaadStepHeader extends StatelessWidget {
  final String title;
  final int currentStep; // 1-based index (e.g. 1, 2, 3, 4)
  final int totalSteps; // Default 4
  final VoidCallback? onBack;

  const JugaadStepHeader({
    super.key,
    required this.title,
    required this.currentStep,
    this.totalSteps = 4,
    this.onBack,
  });

  static const Color _obsidian = Color(0xFF0F172A);
  static const Color _emerald = Color(0xFF059669);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (onBack != null)
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: onBack,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x080F172A),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: _obsidian,
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 40),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Text(
                        'Step $currentStep of $totalSteps',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: _emerald,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _obsidian,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: List.generate(4, (index) {
                    final active = index < currentStep;
                    final isCurrent = index == currentStep - 1;
                    final isLast = index == 3;
                    final labelText = [
                      'Choose service',
                      'Details',
                      'Urgency',
                      'Confirm',
                    ][index];

                    return Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            margin: EdgeInsets.only(right: isLast ? 0 : 8),
                            height: 5,
                            decoration: BoxDecoration(
                              color: active
                                  ? (isCurrent ? _obsidian : _emerald)
                                  : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(2.5),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: EdgeInsets.only(right: isLast ? 0 : 8),
                            child: Text(
                              labelText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: active ? _obsidian : const Color(0xFF64748B),
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
