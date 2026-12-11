import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/user_app_theme.dart';

/// Desktop split-hero quick service selector card styled with clean
/// rounded icon tiles, floating status pills, and a secondary care row.
class DesktopQuickPickerCard extends StatelessWidget {
  const DesktopQuickPickerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: UserAppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Core Home & Trade Services
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.ac_unit_rounded,
                  iconColor: Color(0xFF0284C7),
                  iconLightColor: Color(0xFF38BDF8),
                  label: 'AC & Cooling',
                  query: 'AC Service',
                  badgeText: '20 mins',
                  badgeBg: Color(0xFFFFFFFF),
                  badgeBorder: Color(0xFFD1FAE5),
                  badgeTextColor: Color(0xFF047857),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.bolt_rounded,
                  iconColor: Color(0xFFD97706),
                  iconLightColor: Color(0xFFFBBF24),
                  label: 'Electrician',
                  query: 'Electrician',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.plumbing_rounded,
                  iconColor: Color(0xFF059669),
                  iconLightColor: Color(0xFF34D399),
                  label: 'Plumber',
                  query: 'Plumber',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.carpenter_rounded,
                  iconColor: Color(0xFFB45309),
                  iconLightColor: Color(0xFFF59E0B),
                  label: 'Carpenter',
                  query: 'Carpenter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Row 2: Tech, Kitchen & All Services
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.smartphone_rounded,
                  iconColor: Color(0xFF4F46E5),
                  iconLightColor: Color(0xFF818CF8),
                  label: 'Phone Repair',
                  query: 'Phone Repair',
                  badgeText: 'New',
                  badgeBg: Color(0xFF881337),
                  badgeBorder: Color(0xFF881337),
                  badgeTextColor: Color(0xFFFFFFFF),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.laptop_mac_rounded,
                  iconColor: Color(0xFF1E293B),
                  iconLightColor: Color(0xFF64748B),
                  label: 'Laptop Repair',
                  query: 'Laptop Repair',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: Color(0xFFEA580C),
                  iconLightColor: Color(0xFFFB923C),
                  label: 'Stove Repair',
                  query: 'Stove Repair',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.apps_rounded,
                  iconColor: Color(0xFF0F172A),
                  iconLightColor: Color(0xFF334155),
                  label: 'All services',
                  query: '',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Secondary Section Header
          Text(
            'Instant Care & Diagnostics',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF09090B),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),

          // Row 3: 3-column specialty row (matching reference 3+1 alignment)
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.water_drop_rounded,
                  iconColor: Color(0xFF0284C7),
                  iconLightColor: Color(0xFF22D3EE),
                  label: 'Geyser & Water',
                  query: 'Plumber',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.kitchen_rounded,
                  iconColor: Color(0xFF334155),
                  iconLightColor: Color(0xFF64748B),
                  label: 'Appliance Care',
                  query: 'AC Service',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceGridTile(
                  icon: Icons.videocam_rounded,
                  iconColor: Color(0xFF047857),
                  iconLightColor: Color(0xFF10B981),
                  label: '30s Video Check',
                  query: 'Electrician',
                ),
              ),
              SizedBox(width: 10),
              Expanded(child: SizedBox.shrink()),
            ],
          ),
        ],
      ),
    );
  }
}

class _ServiceGridTile extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconLightColor;
  final String label;
  final String query;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeBorder;
  final Color? badgeTextColor;

  const _ServiceGridTile({
    required this.icon,
    required this.iconColor,
    required this.iconLightColor,
    required this.label,
    required this.query,
    this.badgeText,
    this.badgeBg,
    this.badgeBorder,
    this.badgeTextColor,
  });

  @override
  State<_ServiceGridTile> createState() => _ServiceGridTileState();
}

class _ServiceGridTileState extends State<_ServiceGridTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          if (widget.query.isEmpty) {
            context.push('/user/worker-search');
          } else {
            context.push('/user/worker-search?service=${Uri.encodeComponent(widget.query)}');
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  height: 54,
                  width: double.infinity,
                  transform: Matrix4.translationValues(0, _isHovered ? -2.0 : 0, 0),
                  decoration: BoxDecoration(
                    color: _isHovered ? const Color(0xFFEEF2F6) : const Color(0xFFF5F6F8),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _isHovered ? widget.iconColor.withValues(alpha: 0.35) : const Color(0xFFF1F5F9),
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: AnimatedScale(
                    scale: _isHovered ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [widget.iconLightColor, widget.iconColor],
                        ),
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: [
                          BoxShadow(
                            color: widget.iconColor.withValues(alpha: 0.30),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        widget.icon,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                if (widget.badgeText != null)
                  Positioned(
                    bottom: -7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: widget.badgeBg ?? Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: widget.badgeBorder ?? const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0D0F172A),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        widget.badgeText!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: widget.badgeTextColor ?? const Color(0xFF047857),
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: widget.badgeText != null ? 11 : 7),
            Text(
              widget.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                height: 1.25,
                fontWeight: _isHovered ? FontWeight.w800 : FontWeight.w700,
                color: const Color(0xFF09090B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
