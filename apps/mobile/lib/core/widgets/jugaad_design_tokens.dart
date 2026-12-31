import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Unified design tokens, contextual loaders, and empty states for Jugaad.
/// Keeps elevation, hairline borders, micro-badges, and tabular numeric hierarchy
/// consistent across both Customer and Worker portals.
class JugaadDesignTokens {
  static const Color surface = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);
  static const Color obsidian = Color(0xFF0F172A);
  static const Color slate = Color(0xFF64748B);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldDark = Color(0xFF047857);
  static const Color mintWash = Color(0xFFECFDF5);
  static const Color mintBorder = Color(0xFFA7F3D0);
  static const Color amber = Color(0xFFD97706);
  static const Color amberWash = Color(0xFFFFFBEB);
  static const Color amberBorder = Color(0xFFFDE68A);

  /// Standard card decoration: 1px hairline border + 18px radius + ultra-soft shadow.
  static BoxDecoration card({
    Color color = surface,
    Color borderColor = border,
    double radius = 18,
    double borderWidth = 1.0,
    bool highlighted = false,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor,
        width: borderWidth,
      ),
      boxShadow: highlighted
          ? [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
    );
  }

  /// Micro-badge label typography (9.5–10.5px, bold, slight tracking).
  static TextStyle microBadge({
    Color color = emeraldDark,
    double size = 10,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
      color: color,
    );
  }

  /// Tabular numeric figure style for prices, ETAs, ratings, and earnings.
  static TextStyle numeric({
    Color color = obsidian,
    double size = 16,
    FontWeight weight = FontWeight.w900,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

/// Sleek 3-dot inline pulse loader replacing bare `CircularProgressIndicator` spinners.
class JugaadPulseLoader extends StatelessWidget {
  final Color color;
  final double dotSize;
  final double spacing;

  const JugaadPulseLoader({
    super.key,
    this.color = JugaadDesignTokens.emerald,
    this.dotSize = 6,
    this.spacing = 4,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (index) {
          return Container(
            width: dotSize,
            height: dotSize,
            margin: EdgeInsets.symmetric(horizontal: spacing / 2),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                begin: const Offset(0.65, 0.65),
                end: const Offset(1.0, 1.0),
                delay: (index * 130).ms,
                duration: 420.ms,
                curve: Curves.easeInOut,
              )
              .fade(
                begin: 0.35,
                end: 1.0,
                delay: (index * 130).ms,
                duration: 420.ms,
              );
        }),
      ),
    );
  }
}

/// Designed empty-state card with mint icon badge, clear copy, and optional primary CTA.
class JugaadEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const JugaadEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: JugaadDesignTokens.mintWash,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: JugaadDesignTokens.mintBorder),
              ),
              child: Icon(
                icon,
                color: JugaadDesignTokens.emerald,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: JugaadDesignTokens.obsidian,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: JugaadDesignTokens.slate,
                  height: 1.4,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  actionLabel!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: JugaadDesignTokens.emerald,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.08, end: 0, duration: 260.ms, curve: Curves.easeOutCubic);
  }
}
