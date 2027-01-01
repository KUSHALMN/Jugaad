import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/config/services_list.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/providers/services_provider.dart';
import 'post_job/post_job_state.dart';

class ServicesGridScreen extends ConsumerStatefulWidget {
  const ServicesGridScreen({super.key});

  @override
  ConsumerState<ServicesGridScreen> createState() => _ServicesGridScreenState();
}

class _ServicesGridScreenState extends ConsumerState<ServicesGridScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final List<String> _categories = ['All', 'Home', 'Tech'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _getCategoryColor(String id, String title) {
    final lower = '${id.toLowerCase()} ${title.toLowerCase()}';
    if (lower.contains('electric') || lower.contains('power')) {
      return const Color(0xFFEA580C);
    } else if (lower.contains('plumb') || lower.contains('water')) {
      return const Color(0xFF059669);
    } else if (lower.contains('ac') || lower.contains('cool')) {
      return const Color(0xFF0284C7);
    } else if (lower.contains('carpenter')) {
      return const Color(0xFFD97706);
    } else if (lower.contains('stove') || lower.contains('gas')) {
      return const Color(0xFFE11D48);
    } else if (lower.contains('phone')) {
      return const Color(0xFF0D9488);
    } else if (lower.contains('laptop')) {
      return const Color(0xFF4F46E5);
    }
    return AppColors.primary;
  }

  String _getServiceImage(String id) {
    switch (id.toLowerCase()) {
      case 'electrician':
        return 'assets/images/service_electrician.jpg';
      case 'plumber':
        return 'assets/images/service_plumber.jpg';
      case 'laptop_repair':
        return 'assets/images/service_laptop.jpg';
      case 'phone_repair':
        return 'assets/images/banner_tech_apple.jpg';
      case 'ac_service':
        return 'assets/images/banner_ac_apple.jpg';
      case 'stove_repair':
        return 'assets/images/banner_stove_apple.jpg';
      case 'carpenter':
        return 'assets/images/banner_tools_apple.jpg';
      default:
        return 'assets/images/banner_tools_apple.jpg';
    }
  }

  _ServiceEditorialMeta _getServiceMeta(String id) {
    switch (id.toLowerCase()) {
      case 'electrician':
        return const _ServiceEditorialMeta(
          tagline: 'MCB trips, wiring, fans, switches & sockets',
          eta: '15 min',
          badge: 'MOST BOOKED',
        );
      case 'plumber':
        return const _ServiceEditorialMeta(
          tagline: 'Tap leaks, pipe blocks, flush & geyser fittings',
          eta: '18 min',
          badge: 'TOP RATED',
        );
      case 'laptop_repair':
        return const _ServiceEditorialMeta(
          tagline: 'Thermal cleaning, SSD/RAM, hinges & OS fixes',
          eta: '25 min',
          badge: 'DOORSTEP LAB',
        );
      case 'phone_repair':
        return const _ServiceEditorialMeta(
          tagline: 'Screen, battery, charging port & speaker care',
          eta: '25 min',
          badge: 'GENUINE PARTS',
        );
      case 'ac_service':
        return const _ServiceEditorialMeta(
          tagline: 'Foam-jet servicing, gas check & cooling diagnostics',
          eta: '22 min',
          badge: 'SUMMER PICK',
        );
      case 'carpenter':
        return const _ServiceEditorialMeta(
          tagline: 'Door locks, hinges, wardrobe & furniture repair',
          eta: '25 min',
          badge: 'PRECISION FIT',
        );
      case 'stove_repair':
        return const _ServiceEditorialMeta(
          tagline: 'Burner cleaning, auto-ignition & gas leak check',
          eta: '20 min',
          badge: 'SAFETY CHECK',
        );
      default:
        return const _ServiceEditorialMeta(
          tagline: 'Verified local technician with upfront pricing',
          eta: '20 min',
          badge: 'VERIFIED',
        );
    }
  }

  List<ServiceDef> _getCoreServices(AsyncValue<List<ServiceDef>> servicesAsync) {
    final servicesList = servicesAsync.value ?? kAllServices;
    const allowedIds = {
      'electrician',
      'plumber',
      'phone_repair',
      'laptop_repair',
      'ac_service',
      'carpenter',
      'stove_repair',
    };
    final coreServices = servicesList
        .where((s) => allowedIds.contains(s.id.toLowerCase()))
        .toList();
    return coreServices.isNotEmpty ? coreServices : kAllServices;
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(translationsProvider);
    final servicesAsync = ref.watch(servicesProvider);
    final baseList = _getCoreServices(servicesAsync);

    final filteredServices = baseList.where((s) {
      final matchesCategory =
          _selectedCategory == 'All' || s.category == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return matchesCategory;
      final meta = _getServiceMeta(s.id);
      return matchesCategory &&
          (s.title.toLowerCase().contains(q) ||
              s.category.toLowerCase().contains(q) ||
              meta.tagline.toLowerCase().contains(q));
    }).toList();

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWide = screenWidth >= 820;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Editorial Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/user/home');
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      tr.allServices,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF0F172A),
                                        fontSize: isWide ? 24 : 20,
                                        letterSpacing: -0.6,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                            color: const Color(0xFFA7F3D0)),
                                      ),
                                      child: Text(
                                        '${baseList.length} Verified Trades',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF047857),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Background-verified specialists • Transparent rate card • 30-day service warranty',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                    fontSize: 12.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (isWide) ...[
                            const SizedBox(width: 16),
                            _buildTrustPill(
                              Icons.bolt_rounded,
                              '15-min arrival',
                              const Color(0xFFEA580C),
                            ),
                            const SizedBox(width: 8),
                            _buildTrustPill(
                              Icons.verified_user_rounded,
                              '30-day warranty',
                              const Color(0xFF059669),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Search + Category Filter Toolbar
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          // Category Pills with live counts
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: _categories.map((category) {
                              final isSelected = _selectedCategory == category;
                              final count = category == 'All'
                                  ? baseList.length
                                  : baseList
                                      .where((s) => s.category == category)
                                      .length;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      setState(() => _selectedCategory = category);
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 9),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFF0F172A)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFFE2E8F0),
                                        ),
                                        boxShadow: isSelected
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x1F0F172A),
                                                  blurRadius: 8,
                                                  offset: Offset(0, 3),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            tr.translateCategory(category),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected
                                                  ? Colors.white
                                                  : const Color(0xFF334155),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? Colors.white
                                                      .withValues(alpha: 0.16)
                                                  : const Color(0xFFF1F5F9),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '$count',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: isSelected
                                                    ? Colors.white
                                                    : const Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          ),

                          // Search input
                          SizedBox(
                            width: isWide ? 310 : double.infinity,
                            height: 40,
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) =>
                                  setState(() => _searchQuery = val),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search AC, wiring, tap leak, laptop...',
                                hintStyle: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  color: const Color(0xFF94A3B8),
                                  fontWeight: FontWeight.w500,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                  color: Color(0xFF64748B),
                                ),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: Color(0xFF64748B),
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 0),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFF0F172A), width: 1.3),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Grid
                Expanded(
                  child: _buildGrid(filteredServices, screenWidth),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrustPill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<ServiceDef> services, double screenWidth) {
    if (services.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.search_off_rounded,
                  color: Color(0xFF64748B), size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              'No matching services found',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF0F172A),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try clearing your search or switching category',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF64748B),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _selectedCategory = 'All';
                  _searchQuery = '';
                });
              },
              child: Text(
                'Reset filters',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF059669),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final int crossAxisCount;
    final double childAspectRatio;

    if (screenWidth >= 1024) {
      crossAxisCount = 3;
      childAspectRatio = 1.06;
    } else if (screenWidth >= 650) {
      crossAxisCount = 2;
      childAspectRatio = 1.02;
    } else if (screenWidth >= 460) {
      crossAxisCount = 2;
      childAspectRatio = 0.72;
    } else {
      crossAxisCount = 2;
      childAspectRatio = 0.60;
    }

    return GridView.builder(
      key: ValueKey('$_selectedCategory-$_searchQuery'),
      scrollCacheExtent: const ScrollCacheExtent.pixels(600),
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(screenWidth < 460 ? 12 : 20, 4, screenWidth < 460 ? 12 : 20, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: screenWidth < 460 ? 12.0 : 16.0,
        crossAxisSpacing: screenWidth < 460 ? 12.0 : 16.0,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: services.length,
      itemBuilder: (context, index) {
        final service = services[index];
        return RepaintBoundary(
          child: _ServiceCardItem(
            service: service,
            accentColor: _getCategoryColor(service.id, service.title),
            imagePath: _getServiceImage(service.id),
            meta: _getServiceMeta(service.id),
            onTap: () {
              HapticFeedback.mediumImpact();
              ref.read(postJobProvider.notifier).reset();
              ref.read(postJobProvider.notifier).setSkill(service.title);
              ref.read(postJobProvider.notifier).setUrgency('now');
              ref.read(postJobProvider.notifier).setScheduledAt(null);
              context.push('/user/post-job/step2');
            },
          ),
        )
            .animate(delay: Duration(milliseconds: (index.clamp(0, 7) * 32)))
            .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic)
            .scale(
              begin: const Offset(0.96, 0.96),
              end: const Offset(1, 1),
              duration: 240.ms,
              curve: Curves.easeOutCubic,
            );
      },
    );
  }
}

class _ServiceEditorialMeta {
  final String tagline;
  final String eta;
  final String badge;

  const _ServiceEditorialMeta({
    required this.tagline,
    required this.eta,
    required this.badge,
  });
}

class _ServiceCardItem extends StatefulWidget {
  final ServiceDef service;
  final Color accentColor;
  final String imagePath;
  final _ServiceEditorialMeta meta;
  final VoidCallback onTap;

  const _ServiceCardItem({
    required this.service,
    required this.accentColor,
    required this.imagePath,
    required this.meta,
    required this.onTap,
  });

  @override
  State<_ServiceCardItem> createState() => _ServiceCardItemState();
}

class _ServiceCardItemState extends State<_ServiceCardItem> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final accentColor = widget.accentColor;
    final meta = widget.meta;

    final double scale = _isPressed ? 0.98 : (_isHovered ? 1.015 : 1.0);

    return RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) {
            setState(() => _isPressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _isHovered
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFE2E8F0),
                  width: _isHovered ? 1.4 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _isHovered
                        ? const Color(0x160F172A)
                        : const Color(0x070F172A),
                    blurRadius: _isHovered ? 20 : 8,
                    offset: Offset(0, _isHovered ? 8 : 3),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Editorial Image Header
                  Expanded(
                    flex: 11,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          widget.imagePath,
                          fit: BoxFit.cover,
                          cacheWidth: 500,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: const Color(0xFFF1F5F9),
                            child: Center(
                              child: Icon(service.icon,
                                  color: accentColor, size: 30),
                            ),
                          ),
                        ),
                        // Top/Bottom Scrim for crisp badge contrast
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.28),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.52),
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                        // Top-Left: Trade Icon Tile (Hero morph to Step 2)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Hero(
                            tag: 'grid_service_badge_${service.id}',
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x1A000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                service.icon,
                                color: accentColor,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                        // Top-Right: Rating + ETA Pill
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xCC0F172A),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded,
                                    color: Color(0xFFFBBF24), size: 12.5),
                                const SizedBox(width: 3),
                                Text(
                                  '${service.rating.toStringAsFixed(1)} • ${meta.eta}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Bottom-Left: Editorial Micro-Tag
                        Positioned(
                          bottom: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              meta.badge,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom Editorial Body
                  Expanded(
                    flex: 10,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  service.title,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                    letterSpacing: -0.35,
                                    height: 1.15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  service.category,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            meta.tagline,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          const Divider(
                            height: 10,
                            thickness: 1,
                            color: Color(0xFFF1F5F9),
                          ),
                          // Footer: Editorial Price + Action Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Starts at',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF94A3B8),
                                        ),
                                      ),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '₹${service.priceMin.toInt()}',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF0F172A),
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            '– ₹${service.priceMax.toInt()}',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF94A3B8),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 7),
                                decoration: BoxDecoration(
                                  color: _isHovered
                                      ? accentColor
                                      : const Color(0xFF065F46),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Book',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
