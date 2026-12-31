import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart' as pkg_provider;

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/portal_mode.dart';
import '../../../core/widgets/language_selector_sheet.dart';

class RoleSelectScreen extends ConsumerStatefulWidget {
  const RoleSelectScreen({super.key});

  @override
  ConsumerState<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends ConsumerState<RoleSelectScreen> {
  PortalMode? _hoveredMode;
  String _selectedCity = 'Mysuru';
  static const List<String> _cities = ['Mysuru', 'Bengaluru', 'Mandya'];

  void _selectRole(BuildContext context, PortalMode mode) {
    HapticFeedback.lightImpact();
    pkg_provider.Provider.of<PortalModeProvider>(context, listen: false).setMode(mode);
    context.go('/auth/otp?role=${mode.name}');
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider);
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWide = screenWidth >= 960;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit1): () => _selectRole(context, PortalMode.user),
        const SingleActivator(LogicalKeyboardKey.digit2): () => _selectRole(context, PortalMode.worker),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
      backgroundColor: const Color(0xFFFBFBF9), // Serene clean warm canvas
      body: SafeArea(
        child: Stack(
          children: [
            // Soft decorative ambient washes
            Positioned(
              top: -60,
              left: -60,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDCFCE7).withValues(alpha: 0.35),
                ),
              ),
            ),
            Positioned(
              bottom: -60,
              right: -60,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFEDD5).withValues(alpha: 0.35),
                ),
              ),
            ),

            // Main Content
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── 1. Top Navigation & Brand Header ───────────────────
                      SizedBox(
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _buildBackButton(context),
                            ),
                            Center(
                              child: _buildBrandHeader(),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () => LanguageSelectorSheet.show(context),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: const Color(0xFFA7F3D0)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.translate_rounded, color: Color(0xFF059669), size: 14),
                                          const SizedBox(width: 4),
                                          Text(
                                            t.language.label,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF047857),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  _buildLocationPill(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 300.ms),

                      const SizedBox(height: 32.0),

                      // ── 2. Platform Access Pill ────────────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(color: const Color(0xFFD1FAE5), width: 1.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.settings_suggest_rounded, color: Color(0xFF059669), size: 14),
                            const SizedBox(width: 6.0),
                            Text(
                              t.chooseYourRole.toUpperCase(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: const Color(0xFF059669),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 80.ms, duration: 350.ms).slideY(begin: 0.15, end: 0.0),

                      const SizedBox(height: 16.0),

                      // ── 3. Headline: "How will you use Jugaad?" ─────────────
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isWide ? 38.0 : 26.0,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                            color: const Color(0xFF0F172A),
                            height: 1.2,
                          ),
                          children: [
                            const TextSpan(text: 'How will you use '),
                            TextSpan(
                              text: 'Jug',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isWide ? 38.0 : 26.0,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.6,
                                color: const Color(0xFF059669),
                              ),
                            ),
                            TextSpan(
                              text: 'aad?',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isWide ? 38.0 : 26.0,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.6,
                                color: const Color(0xFFEA580C),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 140.ms, duration: 350.ms).slideY(begin: 0.15, end: 0.0),

                      const SizedBox(height: 10.0),

                      Text(
                        'Select your portal to continue. You can switch between booking and earning inside your profile anytime.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isWide ? 14.5 : 13.0,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                          height: 1.45,
                        ),
                      ).animate().fadeIn(delay: 200.ms, duration: 350.ms).slideY(begin: 0.15, end: 0.0),

                      const SizedBox(height: 32.0),

                      // ── 4. The Two Portal Cards (Side-by-Side or Stacked) ──
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildCustomerCard(isWide: true)),
                            const SizedBox(width: 20),
                            Expanded(child: _buildPartnerCard(isWide: true)),
                          ],
                        )
                      else ...[
                        _buildCustomerCard(isWide: false),
                        const SizedBox(height: 20),
                        _buildPartnerCard(isWide: false),
                      ],

                      const SizedBox(height: 36.0),

                      // ── 5. Footer Value Props (One Verified, Switch, Secure) ─
                      _buildFooterValueProps(isWide: isWide),
                      const SizedBox(height: 16.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TOP BRAND & CONTROLS
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildBrandHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Hero(
                  tag: 'jugaad-brand-logo',
                  child: Image.asset(
                    'assets/images/jugaad_app_logo.png',
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9.0),
            RichText(
              text: TextSpan(
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 21.0,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
                children: const [
                  TextSpan(text: 'Jugaad', style: TextStyle(color: Color(0xFF0F172A))),
                  TextSpan(text: '.', style: TextStyle(color: Color(0xFF059669))),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2.0),
        Text(
          'Local Help. Anytime.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildLocationPill() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: PopupMenuButton<String>(
        initialValue: _selectedCity,
        tooltip: 'Switch city',
        onSelected: (city) {
          HapticFeedback.selectionClick();
          setState(() => _selectedCity = city);
        },
        itemBuilder: (context) => _cities
            .map(
              (c) => PopupMenuItem<String>(
                value: c,
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 15,
                      color: c == _selectedCity ? const Color(0xFF059669) : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      c,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: c == _selectedCity ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_rounded, color: Color(0xFF059669), size: 15),
              const SizedBox(width: 4.0),
              Text(
                _selectedCity,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 2.0),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B), size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A), size: 20.0),
        padding: EdgeInsets.zero,
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/auth/onboarding');
          }
        },
        tooltip: 'Back',
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CARD 1: CONSUMER & BUSINESS ("Book a Service")
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCustomerCard({required bool isWide}) {
    final isHovered = _hoveredMode == PortalMode.user;

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredMode = PortalMode.user),
      onExit: (_) => setState(() => _hoveredMode = null),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _selectRole(context, PortalMode.user),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: Matrix4.translationValues(0, isHovered ? -3 : 0, 0),
          padding: const EdgeInsets.all(18.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.0),
            border: Border.all(
              color: isHovered ? const Color(0xFF059669) : const Color(0xFFE2E8F0),
              width: isHovered ? 1.8 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF059669).withValues(alpha: isHovered ? 0.12 : 0.04),
                blurRadius: isHovered ? 24 : 14,
                offset: Offset(0, isHovered ? 8 : 4),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool splitColumns = constraints.maxWidth >= 460;

              return splitColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Visual Showcase with Badge
                        SizedBox(
                          width: 175,
                          height: 240,
                          child: _buildCustomerImageShowcase(),
                        ),
                        const SizedBox(width: 18),

                        // Right Details & Action
                        Expanded(child: _buildCustomerDetails()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 160,
                          child: _buildCustomerImageShowcase(),
                        ),
                        const SizedBox(height: 16),
                        _buildCustomerDetails(),
                      ],
                    );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerImageShowcase() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15.0),
        child: Image.asset(
          'assets/images/customer_showcase_card.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'assets/images/banner_tools_apple.jpg',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tag & Header
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.search_rounded, color: Color(0xFF059669), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CONSUMER',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: const Color(0xFF059669),
                    ),
                  ),
                  Text(
                    'Book a Service',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Text(
                '~15m Arrival',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF047857),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Text(
          'Book verified electricians, plumbers, AC pros & carpenters in $_selectedCity.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: const Color(0xFF64748B),
            height: 1.4,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 14),

        // Category Tag Chips (3 clean minimal pills)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _buildFeatureChip(icon: Icons.bolt_rounded, label: 'Electrical', iconColor: const Color(0xFFD97706)),
            _buildFeatureChip(icon: Icons.water_drop_rounded, label: 'Plumbing', iconColor: const Color(0xFF0284C7)),
            _buildFeatureChip(icon: Icons.ac_unit_rounded, label: 'AC & Appliances', iconColor: const Color(0xFF059669)),
          ],
        ),

        const SizedBox(height: 18),

        // Action CTA
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton(
            onPressed: () => _selectRole(context, PortalMode.user),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Continue as Customer',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CARD 2: SERVICE PROFESSIONALS ("Join as a Partner")
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPartnerCard({required bool isWide}) {
    final isHovered = _hoveredMode == PortalMode.worker;

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredMode = PortalMode.worker),
      onExit: (_) => setState(() => _hoveredMode = null),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _selectRole(context, PortalMode.worker),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: Matrix4.translationValues(0, isHovered ? -3 : 0, 0),
          padding: const EdgeInsets.all(18.0),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDFB),
            borderRadius: BorderRadius.circular(22.0),
            border: Border.all(
              color: isHovered ? const Color(0xFFEA580C) : const Color(0xFFFED7AA),
              width: isHovered ? 1.8 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEA580C).withValues(alpha: isHovered ? 0.12 : 0.04),
                blurRadius: isHovered ? 24 : 14,
                offset: Offset(0, isHovered ? 8 : 4),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool splitColumns = constraints.maxWidth >= 460;

              return splitColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Visual Showcase with Floating Pills & Badge
                        SizedBox(
                          width: 175,
                          height: 240,
                          child: _buildPartnerImageShowcase(),
                        ),
                        const SizedBox(width: 18),

                        // Right Details & Action
                        Expanded(child: _buildPartnerDetails()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 160,
                          child: _buildPartnerImageShowcase(),
                        ),
                        const SizedBox(height: 16),
                        _buildPartnerDetails(),
                      ],
                    );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPartnerImageShowcase() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15.0),
        child: Image.asset(
          'assets/images/partner_showcase_card.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'assets/images/service_electrician.jpg',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Widget _buildPartnerDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tag & Header
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDD5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.handyman_rounded, color: Color(0xFFEA580C), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SERVICE PROFESSIONAL',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: const Color(0xFFEA580C),
                    ),
                  ),
                  Text(
                    'Join as a Partner',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: Text(
                'Daily Payouts',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFC2410C),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Text(
          'Accept nearby jobs in $_selectedCity, manage your shift, and withdraw earnings via UPI.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: const Color(0xFF64748B),
            height: 1.4,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 14),

        // Perk Tag Chips (3 clean minimal pills)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _buildFeatureChip(icon: Icons.access_time_rounded, label: 'Flexible shifts', iconColor: const Color(0xFFEA580C)),
            _buildFeatureChip(icon: Icons.trending_up_rounded, label: 'Surge bonuses', iconColor: const Color(0xFFEA580C)),
            _buildFeatureChip(icon: Icons.verified_user_rounded, label: 'Instant UPI', iconColor: const Color(0xFFEA580C)),
          ],
        ),

        const SizedBox(height: 18),

        // Action CTA
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton(
            onPressed: () => _selectRole(context, PortalMode.worker),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA580C),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Continue as Partner',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // REUSABLE PILL & CHIP HELPERS
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildFeatureChip({
    required IconData icon,
    required String label,
    Color iconColor = const Color(0xFF0F172A),
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }


  // ═══════════════════════════════════════════════════════════════════════════
  // FOOTER VALUE PROPS (3 Columns)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildFooterValueProps({required bool isWide}) {
    final List<Widget> items = [
      _buildValuePropItem(
        icon: Icons.verified_user_rounded,
        title: 'One Verified Account',
        subtitle: 'Access both customer and partner portals',
      ),
      _buildValuePropItem(
        icon: Icons.sync_rounded,
        title: 'Switch Anytime',
        subtitle: 'You can switch between portals from your profile',
      ),
      _buildValuePropItem(
        icon: Icons.lock_outline_rounded,
        title: 'Secure Platform',
        subtitle: 'Protected authentication and payments',
      ),
    ];

    if (isWide) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(child: items[0]),
            Container(width: 1, height: 38, color: const Color(0xFFE2E8F0)),
            Expanded(child: items[1]),
            Container(width: 1, height: 38, color: const Color(0xFFE2E8F0)),
            Expanded(child: items[2]),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            items[0],
            const Divider(height: 20, color: Color(0xFFF1F5F9)),
            items[1],
            const Divider(height: 20, color: Color(0xFFF1F5F9)),
            items[2],
          ],
        ),
      );
    }
  }

  Widget _buildValuePropItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: Color(0xFFDCFCE7),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFF059669), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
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
