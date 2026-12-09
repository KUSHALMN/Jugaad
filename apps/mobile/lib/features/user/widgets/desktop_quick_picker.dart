import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/user_app_theme.dart';

/// Desktop split-hero quick trade selector card ("What do you need fixed today?").
class DesktopQuickPickerCard extends StatelessWidget {
  const DesktopQuickPickerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: UserAppTheme.surface,
        borderRadius: UserAppTheme.cardBorderRadius,
        border: Border.all(color: UserAppTheme.divider),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'What do you need fixed today?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: UserAppTheme.obsidian,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: UserAppTheme.mintWash,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: UserAppTheme.mintBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, size: 12, color: UserAppTheme.forestGreen),
                    const SizedBox(width: 2),
                    Text(
                      '20m ETA',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: UserAppTheme.forestGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Tap a trade for instant doorstep dispatch',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: UserAppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              _QuickTradeTile(
                icon: Icons.ac_unit_rounded,
                label: 'AC & Cooling',
                priceHint: 'From ₹249',
                query: 'AC Service',
              ),
              SizedBox(width: 10),
              _QuickTradeTile(
                icon: Icons.bolt_rounded,
                label: 'Electrician',
                priceHint: 'From ₹149',
                query: 'Electrician',
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              _QuickTradeTile(
                icon: Icons.plumbing_rounded,
                label: 'Plumber',
                priceHint: 'From ₹99',
                query: 'Plumber',
              ),
              SizedBox(width: 10),
              _QuickTradeTile(
                icon: Icons.cleaning_services_rounded,
                label: 'Deep Clean',
                priceHint: 'From ₹399',
                query: 'Cleaning',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickTradeTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final String priceHint;
  final String query;

  const _QuickTradeTile({
    required this.icon,
    required this.label,
    required this.priceHint,
    required this.query,
  });

  @override
  State<_QuickTradeTile> createState() => _QuickTradeTileState();
}

class _QuickTradeTileState extends State<_QuickTradeTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            context.push('/user/worker-search?service=${Uri.encodeComponent(widget.query)}');
          },
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, _isHovered ? -1.5 : 0, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: _isHovered ? UserAppTheme.mintWash : UserAppTheme.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isHovered ? UserAppTheme.primaryColor : UserAppTheme.divider,
                width: _isHovered ? 1.3 : 1.0,
              ),
              boxShadow: _isHovered
                  ? const [
                      BoxShadow(
                        color: Color(0x0F065F46),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: UserAppTheme.mintWash,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: UserAppTheme.mintBorder),
                  ),
                  alignment: Alignment.center,
                  child: Icon(widget.icon, color: UserAppTheme.forestGreen, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: UserAppTheme.obsidian,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        widget.priceHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: UserAppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: _isHovered ? UserAppTheme.forestGreen : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
