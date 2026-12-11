import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/device_context_service.dart';
import '../screens/post_job/post_job_state.dart';
import 'rate_card_calculator_sheet.dart';

class CategoryGridItem {
  final String id;
  final String title;
  final String? vernacularTitle;
  final String? badge;
  final String imageUrl;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String serviceSkill;
  final bool isEmergency;

  const CategoryGridItem({
    required this.id,
    required this.title,
    this.vernacularTitle,
    this.badge,
    required this.imageUrl,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.serviceSkill,
    this.isEmergency = false,
  });
}

class HomeCategoriesGrid extends ConsumerStatefulWidget {
  const HomeCategoriesGrid({super.key});

  /// The EXACT 7 services specified:
  /// Plumber, Electrician, Phone Repair, Laptop Repair, AC Service, Carpenter, Stove Repair
  static const List<CategoryGridItem> categories = [
    CategoryGridItem(
      id: 'electrician',
      title: 'Electrician',
      vernacularTitle: 'इलेक्ट्रीशियन',
      badge: '⚡ 15-Min',
      imageUrl: 'assets/images/service_electrician.jpg',
      icon: Icons.electrical_services_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFECFDF5),
      serviceSkill: 'Electrician',
      isEmergency: true,
    ),
    CategoryGridItem(
      id: 'plumber',
      title: 'Plumber',
      vernacularTitle: 'प्लंबर',
      badge: '⚡ 15-Min',
      imageUrl: 'assets/images/service_plumber.jpg',
      icon: Icons.plumbing_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFECFDF5),
      serviceSkill: 'Plumber',
      isEmergency: true,
    ),
    CategoryGridItem(
      id: 'phone_repair',
      title: 'Phone Repair',
      vernacularTitle: 'मोबाइल रिपेयर',
      badge: 'Doorstep',
      imageUrl: 'assets/images/banner_tech_apple.jpg',
      icon: Icons.phone_android_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFF8FAFC),
      serviceSkill: 'Phone Repair',
    ),
    CategoryGridItem(
      id: 'laptop_repair',
      title: 'Laptop Repair',
      vernacularTitle: 'लैपटॉप सर्विस',
      badge: 'Top Rated',
      imageUrl: 'assets/images/service_laptop.jpg',
      icon: Icons.laptop_mac_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFF8FAFC),
      serviceSkill: 'Laptop Repair',
    ),
    CategoryGridItem(
      id: 'ac_service',
      title: 'AC Service',
      vernacularTitle: 'एसी सर्विस',
      badge: '⚡ 15-Min',
      imageUrl: 'assets/images/banner_ac_apple.jpg',
      icon: Icons.ac_unit_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFECFDF5),
      serviceSkill: 'AC Service',
    ),
    CategoryGridItem(
      id: 'carpenter',
      title: 'Carpenter',
      vernacularTitle: 'बढ़ई / कारपेंटर',
      badge: 'Custom',
      imageUrl: 'assets/images/banner_tools_apple.jpg',
      icon: Icons.carpenter_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFF8FAFC),
      serviceSkill: 'Carpenter',
    ),
    CategoryGridItem(
      id: 'stove_repair',
      title: 'Stove Repair',
      vernacularTitle: 'गैस चूल्हा रिपेयर',
      badge: '⚡ 15-Min',
      imageUrl: 'assets/images/banner_stove_apple.jpg',
      icon: Icons.local_fire_department_rounded,
      iconColor: Color(0xFF065F46),
      bgColor: Color(0xFFECFDF5),
      serviceSkill: 'Stove Repair',
      isEmergency: true,
    ),
  ];

  @override
  ConsumerState<HomeCategoriesGrid> createState() => _HomeCategoriesGridState();
}

class _HomeCategoriesGridState extends ConsumerState<HomeCategoriesGrid>
    with SingleTickerProviderStateMixin {
  late final ScrollController _scrollController;
  late final AnimationController _pulseController;
  Timer? _autoScrollTimer;
  bool _isHovered = false;
  int? _hoveredIndex;
  bool _isUserDragging = false;
  double _stepExtent = 180.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _startAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (!mounted || _isHovered || _isUserDragging) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      _scrollByStep(1);
    });
  }

  void _scrollByStep(int direction) {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent <= 0) return;

    final current = pos.pixels;
    double target;
    if (direction > 0) {
      target = current + _stepExtent;
      if (current >= pos.maxScrollExtent - 4) {
        target = 0.0;
      } else if (target > pos.maxScrollExtent) {
        target = pos.maxScrollExtent;
      }
    } else {
      target = current - _stepExtent;
      if (current <= 4) {
        target = pos.maxScrollExtent;
      } else if (target < 0) {
        target = 0.0;
      }
    }

    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _pulseController.isAnimating) {
      _pulseController.stop();
    } else if (!reduceMotion && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }

    return LayoutBuilder(
      builder: (context, rootConstraints) {
        final double screenWidth = rootConstraints.maxWidth;
        if (screenWidth <= 0) {
          return const SizedBox.shrink();
        }
        final bool isSmallMobile = screenWidth < 360;
        final bool isTablet = screenWidth >= 600 && screenWidth < 900;
        final bool isDesktop = screenWidth >= 900;

        final double horizontalMargin = isDesktop
            ? 24.0
            : (isSmallMobile ? 12.0 : 16.0);

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Headline: "Home services at your doorstep"
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Home services at your doorstep',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isDesktop ? 20 : 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                                letterSpacing: -0.3,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Verified Bangalore & Mysuru technicians • 15–30 min arrival',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isDesktop ? 13 : (isSmallMobile ? 11 : 12),
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              RateCardCalculatorSheet.show(context);
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallMobile ? 8 : 12,
                                vertical: isSmallMobile ? 6 : 8,
                              ),
                              backgroundColor: const Color(0xFFF0FDF4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: const BorderSide(color: Color(0xFFA7F3D0)),
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calculate_outlined,
                                  color: Color(0xFF059669),
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Rate Card',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: const Color(0xFF059669),
                                    fontSize: isSmallMobile ? 11 : 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          TextButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.push('/user/book');
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallMobile ? 10 : 14,
                                vertical: isSmallMobile ? 6 : 8,
                              ),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View All',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: const Color(0xFF059669),
                                    fontSize: isSmallMobile ? 11.5 : 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Color(0xFF059669),
                                  size: 13,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isSmallMobile ? 12 : 16),

                // Spotlight-style auto-advancing horizontal card rail with < > arrows
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _isHovered = true),
                    onExit: (_) => setState(() => _isHovered = false),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        vertical: isDesktop ? 18 : (isSmallMobile ? 12 : 14),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(isDesktop ? 24 : 20),
                        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x060F172A),
                            blurRadius: 20,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: LayoutBuilder(
                        builder: (context, cardConstraints) {
                          final double availableWidth = cardConstraints.maxWidth;
                          if (availableWidth <= 50) {
                            return const SizedBox.shrink();
                          }

                          final double spacing = isDesktop ? 14.0 : (isSmallMobile ? 10.0 : 12.0);
                          // Show ~5.3 cards on desktop, ~4.2 on tablet, ~3.2 on mobile so it glides smoothly
                          final double visibleCards = isDesktop
                              ? 5.35
                              : (isTablet ? 4.25 : (isSmallMobile ? 2.85 : 3.25));
                          final double innerPad = isDesktop ? 22.0 : (isSmallMobile ? 12.0 : 16.0);
                          final double itemWidth = ((availableWidth - innerPad * 2) / visibleCards)
                              .clamp(86.0, 185.0);
                          _stepExtent = itemWidth + spacing;

                          final double cardHeight = isDesktop
                              ? (itemWidth * 0.72).clamp(96.0, 122.0)
                              : (itemWidth * 0.86).clamp(76.0, 102.0);
                          final double titleFontSize = isDesktop
                              ? 13.0
                              : (isSmallMobile ? 11.0 : 12.0);
                          final double railHeight = cardHeight + (isSmallMobile ? 62.0 : 72.0);

                          return ListenableBuilder(
                            listenable: DeviceContextService.instance,
                            builder: (context, _) {
                              final ctx = DeviceContextService.instance;
                              final ranked = List<CategoryGridItem>.from(HomeCategoriesGrid.categories)
                                ..sort((a, b) => ctx.scoreSkill(b.id).compareTo(ctx.scoreSkill(a.id)));

                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    height: railHeight,
                                    child: NotificationListener<ScrollNotification>(
                                      onNotification: (notification) {
                                        if (notification is ScrollStartNotification &&
                                            notification.dragDetails != null) {
                                          _isUserDragging = true;
                                        } else if (notification is ScrollEndNotification) {
                                          _isUserDragging = false;
                                        }
                                        return false;
                                      },
                                      child: ListView.separated(
                                        controller: _scrollController,
                                        scrollDirection: Axis.horizontal,
                                        clipBehavior: Clip.none,
                                        physics: const BouncingScrollPhysics(),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: innerPad,
                                          vertical: 10,
                                        ),
                                        itemCount: ranked.length,
                                        separatorBuilder: (_, _) => SizedBox(width: spacing),
                                        itemBuilder: (context, index) {
                                          final cat = ranked[index];
                                          final isDimmed = _hoveredIndex != null && _hoveredIndex != index;
                                          return SizedBox(
                                            width: itemWidth,
                                            child: _CategoryTile(
                                              category: cat,
                                              index: index,
                                              cardHeight: cardHeight,
                                              titleFontSize: titleFontSize,
                                              isDesktop: isDesktop || isTablet,
                                              pulseAnimation: _pulseController,
                                              reduceMotion: reduceMotion,
                                              isDimmed: isDimmed,
                                              onHoverChanged: (hovered) {
                                                if (!mounted) return;
                                                setState(() {
                                                  if (hovered) {
                                                    _hoveredIndex = index;
                                                  } else if (_hoveredIndex == index) {
                                                    _hoveredIndex = null;
                                                  }
                                                });
                                              },
                                              onTap: () {
                                                HapticFeedback.mediumImpact();
                                                DeviceContextService.instance.recordActivity(
                                                  'category_tap',
                                                  'Selected ${cat.title}',
                                                );
                                                ref.read(postJobProvider.notifier).reset();
                                                ref.read(postJobProvider.notifier).setSkill(cat.serviceSkill);
                                                ref.read(postJobProvider.notifier).setUrgency('now');
                                                ref.read(postJobProvider.notifier).setScheduledAt(null);
                                                if (cat.isEmergency) {
                                                  ref.read(postJobProvider.notifier).setEmergency(true);
                                                }
                                                context.push('/user/post-job/step2');
                                              },
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),

                                  // Left floating < button (mirrors reference video)
                                  if (availableWidth >= 420)
                                    Positioned(
                                      left: 6,
                                      top: (cardHeight / 2) - 14,
                                      child: _RailArrowButton(
                                        icon: Icons.chevron_left_rounded,
                                        onTap: () => _scrollByStep(-1),
                                      ),
                                    ),

                                  // Right floating > button (mirrors reference video)
                                  if (availableWidth >= 420)
                                    Positioned(
                                      right: 6,
                                      top: (cardHeight / 2) - 14,
                                      child: _RailArrowButton(
                                        icon: Icons.chevron_right_rounded,
                                        onTap: () => _scrollByStep(1),
                                      ),
                                    ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),

                SizedBox(height: isSmallMobile ? 12 : 16),

                // Proof Bar: 4.85 ★ Service Rating | 250K+ Happy Homes
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallMobile ? 12 : 16,
                      vertical: isSmallMobile ? 9 : 11,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                              const SizedBox(width: 4),
                              Text(
                                '4.85',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Service Rating*',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 24),
                          Container(
                            width: 1,
                            height: 14,
                            color: const Color(0xFFCBD5E1),
                          ),
                          const SizedBox(width: 24),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.people_alt_rounded, color: Color(0xFF065F46), size: 16),
                              const SizedBox(width: 5),
                              Text(
                                '250K+',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Happy Homes*',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RailArrowButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RailArrowButton({required this.icon, required this.onTap});

  @override
  State<_RailArrowButton> createState() => _RailArrowButtonState();
}

class _RailArrowButtonState extends State<_RailArrowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _hovered ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 140),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: _hovered ? const Color(0xFF059669) : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _hovered ? 0.14 : 0.08),
                  blurRadius: _hovered ? 12 : 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              widget.icon,
              size: 20,
              color: _hovered ? const Color(0xFF059669) : const Color(0xFF0F172A),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatefulWidget {
  final CategoryGridItem category;
  final int index;
  final double cardHeight;
  final double titleFontSize;
  final bool isDesktop;
  final Animation<double> pulseAnimation;
  final bool reduceMotion;
  final bool isDimmed;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.category,
    required this.index,
    required this.cardHeight,
    required this.titleFontSize,
    required this.isDesktop,
    required this.pulseAnimation,
    required this.reduceMotion,
    required this.isDimmed,
    required this.onHoverChanged,
    required this.onTap,
  });

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final cardHeight = widget.cardHeight;
    final isCompact = cardHeight < 82;

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: widget.reduceMotion ? 1.0 : 0.0, end: 1.0),
        duration: Duration(milliseconds: 360 + ((widget.index % 6) * 65)),
        curve: Curves.easeOutCubic,
        builder: (context, enter, child) => Opacity(
          opacity: enter,
          child: Transform.translate(
            offset: Offset(0, (1.0 - enter) * 14.0),
            child: child,
          ),
        ),
        child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          setState(() => _isHovered = true);
          widget.onHoverChanged(true);
        },
        onExit: (_) {
          setState(() => _isHovered = false);
          widget.onHoverChanged(false);
        },
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) {
            setState(() => _isPressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedOpacity(
            opacity: widget.isDimmed ? 0.45 : 1.0,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            child: ImageFiltered(
              imageFilter: widget.isDimmed
                  ? ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5)
                  : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(
                  0.0,
                  _isPressed ? 1.0 : (_isHovered ? -7.0 : 0.0),
                  0.0,
                ),
                child: AnimatedScale(
                  scale: _isPressed
                      ? 0.95
                      : (_isHovered ? 1.11 : (widget.isDimmed ? 0.94 : 1.0)),
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutBack,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    height: cardHeight,
                    decoration: BoxDecoration(
                      color: cat.bgColor,
                      borderRadius: BorderRadius.circular(isCompact ? 12 : 16),
                      border: Border.all(
                        color: _isHovered
                            ? const Color(0xFF059669)
                            : cat.iconColor.withValues(alpha: 0.20),
                        width: _isHovered ? 1.6 : 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _isHovered
                              ? cat.iconColor.withValues(alpha: 0.24)
                              : cat.iconColor.withValues(alpha: 0.08),
                          blurRadius: _isHovered ? 16 : 8,
                          offset: Offset(0, _isHovered ? 6 : 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Smooth hover zoom on image
                        AnimatedScale(
                          scale: _isHovered && !widget.reduceMotion ? 1.08 : 1.0,
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          child: Image.asset(
                            cat.imageUrl,
                            fit: BoxFit.cover,
                            cacheWidth: isCompact ? 160 : (widget.isDesktop ? 280 : 200),
                            filterQuality: FilterQuality.medium,
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Icon(
                                  cat.icon,
                                  color: cat.iconColor,
                                  size: isCompact ? 22 : (widget.isDesktop ? 30 : 25),
                                ),
                              );
                            },
                          ),
                        ),
                        // Soft gradient overlay
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.04),
                                Colors.black.withValues(alpha: 0.30),
                              ],
                            ),
                          ),
                        ),
                        // Inset Badge on top left with subtle pulse on emergency badges
                        if (cat.badge != null)
                          Positioned(
                            top: isCompact ? 5 : 7,
                            left: isCompact ? 5 : 7,
                            child: AnimatedBuilder(
                              animation: widget.pulseAnimation,
                              builder: (context, child) {
                                final scale = (cat.isEmergency && !widget.reduceMotion)
                                    ? 1.0 + 0.04 * widget.pulseAnimation.value
                                    : 1.0;
                                return Transform.scale(scale: scale, child: child);
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isCompact ? 5 : (widget.isDesktop ? 7 : 6),
                                  vertical: isCompact ? 1.5 : (widget.isDesktop ? 2.5 : 2),
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [cat.iconColor, cat.iconColor.withValues(alpha: 0.90)],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white, width: 1.0),
                                  boxShadow: [
                                    BoxShadow(
                                      color: cat.iconColor.withValues(alpha: 0.35),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  cat.badge!,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: isCompact ? 7.0 : (widget.isDesktop ? 8.5 : 7.5),
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // Bottom right icon badge with hover pop
                        Positioned(
                          bottom: isCompact ? 5 : 7,
                          right: isCompact ? 5 : 7,
                          child: AnimatedScale(
                            scale: _isHovered ? 1.14 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutBack,
                            child: Container(
                              padding: EdgeInsets.all(isCompact ? 3 : (widget.isDesktop ? 5 : 4)),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.16),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                cat.icon,
                                size: isCompact ? 10 : (widget.isDesktop ? 13 : 11.5),
                                color: cat.iconColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: widget.titleFontSize,
                      fontWeight: FontWeight.w700,
                      color: _isHovered ? const Color(0xFF059669) : const Color(0xFF0F172A),
                      letterSpacing: -0.2,
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (cat.vernacularTitle != null && cat.vernacularTitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      cat.vernacularTitle!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.notoSansDevanagari(
                        fontSize: (widget.titleFontSize - 2.0).clamp(8.5, 11.5),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                        height: 1.05,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
          ),
          ),
        ),
      ),
      ),
    );
  }
}
