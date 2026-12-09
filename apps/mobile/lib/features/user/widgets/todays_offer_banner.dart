import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/user_app_theme.dart';

/// Editorial "Today's Offer — First Service Visit Free" card shared across
/// mobile hero and desktop split hero layouts.
class TodaysOfferBanner extends StatelessWidget {
  final EdgeInsets margin;
  final bool isStandaloneCard;

  const TodaysOfferBanner({
    super.key,
    required this.margin,
    required this.isStandaloneCard,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/user/book');
        },
        child: Container(
          width: double.infinity,
          margin: margin,
          decoration: BoxDecoration(
            color: UserAppTheme.surface,
            borderRadius: BorderRadius.circular(isStandaloneCard ? 22 : 18),
            border: Border.all(
              color: UserAppTheme.mintBorder,
              width: 1.4,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F065F46),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                top: -36,
                right: -28,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: UserAppTheme.mintSoft.withValues(alpha: 0.75),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                bottom: -44,
                left: -24,
                child: Container(
                  width: 130,
                  height: 80,
                  decoration: BoxDecoration(
                    color: UserAppTheme.mintSoft.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(60),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: MediaQuery.sizeOf(context).width < 360
                      ? 12.0
                      : (isStandaloneCard ? 22.0 : 16.0),
                  vertical: isStandaloneCard ? 20.0 : 16.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: UserAppTheme.mintSoft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded, color: Color(0xFF16A34A), size: 13),
                                const SizedBox(width: 4),
                                Text(
                                  "TODAY'S OFFER",
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: UserAppTheme.forestDeepText,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          RichText(
                            text: TextSpan(
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isStandaloneCard ? 25 : 20,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: UserAppTheme.forestDeepText,
                                letterSpacing: -0.5,
                              ),
                              children: [
                                const TextSpan(text: 'First Service Visit '),
                                TextSpan(
                                  text: 'Free',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: isStandaloneCard ? 25 : 20,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    color: const Color(0xFF16A34A),
                                    decoration: TextDecoration.underline,
                                    decorationColor: const Color(0xFF22C55E),
                                    decorationThickness: 2.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.verified_outlined, size: 13.5, color: UserAppTheme.forestDeepText),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '₹0 inspection fee on your first booking',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: isStandaloneCard ? 12 : 11,
                                        fontWeight: FontWeight.w600,
                                        color: UserAppTheme.forestDeepText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(Icons.access_time_rounded, size: 13.5, color: UserAppTheme.forestDeepText),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '20-min arrival',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: isStandaloneCard ? 12 : 11,
                                        fontWeight: FontWeight.w600,
                                        color: UserAppTheme.forestDeepText,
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
                    SizedBox(width: MediaQuery.sizeOf(context).width < 360 ? 8 : 14),
                    Flexible(
                      flex: 2,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: UserAppTheme.mintWash,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '₹0',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: isStandaloneCard ? 34 : 28,
                                  fontWeight: FontWeight.w900,
                                  color: UserAppTheme.forestDeepText,
                                  height: 1.0,
                                  letterSpacing: -1.0,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '₹199',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: isStandaloneCard ? 14 : 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: UserAppTheme.textSecondary,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: const Color(0xFFEF4444),
                                  decorationThickness: 2.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [UserAppTheme.forestGreen, UserAppTheme.forestDark],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: UserAppTheme.forestGreen.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            'Book Now →',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: isStandaloneCard ? 12.5 : 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
