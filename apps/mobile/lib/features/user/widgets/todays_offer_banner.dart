import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/user_app_theme.dart';

/// Pro multi-slide animated hero banner carousel inspired by editorial
/// service-app promos: auto-advancing horizontal slides, story-style progress
/// pills, kinetic rotating arc labels, rolling counters, and studio lighting.
class TodaysOfferBanner extends StatefulWidget {
  final EdgeInsets margin;
  final bool isStandaloneCard;

  const TodaysOfferBanner({
    super.key,
    required this.margin,
    required this.isStandaloneCard,
  });

  @override
  State<TodaysOfferBanner> createState() => _TodaysOfferBannerState();
}

class _TodaysOfferBannerState extends State<TodaysOfferBanner>
    with TickerProviderStateMixin {
  static const int _slideCount = 3;
  static const Duration _slideDuration = Duration(milliseconds: 4500);

  late final PageController _pageController;
  late final AnimationController _progressController;
  late final AnimationController _ambientController;
  late final AnimationController _sheenController;

  int _currentIndex = 0;
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _progressController = AnimationController(
      vsync: this,
      duration: _slideDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _goToSlide((_currentIndex + 1) % _slideCount);
        }
      });

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();

    _progressController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressController.dispose();
    _ambientController.dispose();
    _sheenController.dispose();
    super.dispose();
  }

  void _goToSlide(int index) {
    if (!mounted) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeInOutCubic,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    _progressController
      ..reset()
      ..forward();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    context.push('/user/book');
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(widget.isStandaloneCard ? 22 : 18);
    final cardHeight = widget.isStandaloneCard ? 224.0 : 184.0;
    final cardScale = _isPressed ? 0.98 : (_isHovered ? 1.008 : 1.0);

    if (reduceMotion && _progressController.isAnimating) {
      _progressController.stop();
    } else if (!reduceMotion && !_isHovered && !_progressController.isAnimating) {
      _progressController.forward();
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() => _isHovered = true);
        _progressController.stop();
      },
      onExit: (_) {
        setState(() {
          _isHovered = false;
          _isPressed = false;
        });
        if (!reduceMotion) _progressController.forward();
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: _handleTap,
        child: AnimatedScale(
          scale: cardScale,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: Container(
            width: double.infinity,
            height: cardHeight,
            margin: widget.margin,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: [
                BoxShadow(
                  color: Color(_isHovered ? 0x22065F46 : 0x12065F46),
                  blurRadius: _isHovered ? 24 : 16,
                  offset: Offset(0, _isHovered ? 10 : 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                PageView(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  children: [
                    _FirstOfferSlide(
                      isStandaloneCard: widget.isStandaloneCard,
                      ambientController: _ambientController,
                      sheenController: _sheenController,
                      isActive: _currentIndex == 0,
                      reduceMotion: reduceMotion,
                    ),
                    _DarkStudioArrivalSlide(
                      isStandaloneCard: widget.isStandaloneCard,
                      ambientController: _ambientController,
                      isActive: _currentIndex == 1,
                      reduceMotion: reduceMotion,
                    ),
                    _VibrantServicesSlide(
                      isStandaloneCard: widget.isStandaloneCard,
                      ambientController: _ambientController,
                      sheenController: _sheenController,
                      isActive: _currentIndex == 2,
                      reduceMotion: reduceMotion,
                    ),
                  ],
                ),

                // Story-style progress pills at bottom-right (like reference video)
                Positioned(
                  right: widget.isStandaloneCard ? 20 : 14,
                  bottom: widget.isStandaloneCard ? 14 : 11,
                  child: _StoryProgressPills(
                    count: _slideCount,
                    currentIndex: _currentIndex,
                    progressAnimation: _progressController,
                    isDarkSlide: _currentIndex != 0,
                    onSelect: _goToSlide,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slide 1: User's signature "First Service Visit Free" card with kinetic
/// rotating service ring, animated ₹199 -> ₹0 reveal, and glass sheen.
class _FirstOfferSlide extends StatelessWidget {
  final bool isStandaloneCard;
  final AnimationController ambientController;
  final AnimationController sheenController;
  final bool isActive;
  final bool reduceMotion;

  const _FirstOfferSlide({
    required this.isStandaloneCard,
    required this.ambientController,
    required this.sheenController,
    required this.isActive,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 360;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            UserAppTheme.surface,
            Color.lerp(UserAppTheme.surface, UserAppTheme.mintWash, 0.42)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: UserAppTheme.mintBorder, width: 1.4),
        borderRadius: BorderRadius.circular(isStandaloneCard ? 22 : 18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Floating ambient mint orbs
          AnimatedBuilder(
            animation: ambientController,
            builder: (context, _) {
              final t = reduceMotion ? 0.0 : ambientController.value * 2 * math.pi;
              return Stack(
                children: [
                  Positioned(
                    top: -38 + math.cos(t) * 6,
                    right: -28 + math.sin(t) * 8,
                    child: Container(
                      width: 122,
                      height: 122,
                      decoration: BoxDecoration(
                        color: UserAppTheme.mintSoft.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -44 + math.sin(t) * 5,
                    left: -24 + math.cos(t) * 10,
                    child: Container(
                      width: 136,
                      height: 82,
                      decoration: BoxDecoration(
                        color: UserAppTheme.mintSoft.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(60),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // Diagonal glass sheen
          if (!reduceMotion)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: sheenController,
                  builder: (context, _) {
                    if (sheenController.value > 0.30) return const SizedBox.shrink();
                    final eased = Curves.easeInOutSine.transform(
                      (sheenController.value / 0.30).clamp(0.0, 1.0),
                    );
                    return FractionalTranslation(
                      translation: Offset(-1.6 + eased * 3.2, 0),
                      child: Transform.rotate(
                        angle: -0.35,
                        child: Container(
                          width: 90,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white.withValues(alpha: 0.45),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          Padding(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 12 : (isStandaloneCard ? 22 : 16),
              isStandaloneCard ? 18 : 14,
              isCompact ? 12 : (isStandaloneCard ? 22 : 16),
              isStandaloneCard ? 22 : 18,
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
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: UserAppTheme.mintSoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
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
                      const SizedBox(height: 9),
                      RichText(
                        text: TextSpan(
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isStandaloneCard ? 24 : 19.5,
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
                                fontSize: isStandaloneCard ? 24 : 19.5,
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
                      const SizedBox(height: 7),
                      _IconBullet(
                        icon: Icons.verified_outlined,
                        label: '₹0 inspection fee on your first booking',
                        fontSize: isStandaloneCard ? 12 : 10.8,
                      ),
                      const SizedBox(height: 3),
                      _IconBullet(
                        icon: Icons.access_time_rounded,
                        label: '20-min arrival',
                        fontSize: isStandaloneCard ? 12 : 10.8,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: isCompact ? 8 : 14),
                Flexible(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Kinetic rotating arc stamp around ₹0 price drop
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            if (!reduceMotion)
                              AnimatedBuilder(
                                animation: ambientController,
                                builder: (context, _) {
                                  return Transform.rotate(
                                    angle: ambientController.value * 2 * math.pi,
                                    child: CustomPaint(
                                      size: Size.square(isStandaloneCard ? 94 : 80),
                                      painter: _CurvedRingTextPainter(
                                        text: 'ZERO VISIT FEE • INSTANT BOOK • ',
                                        color: const Color(0xFF16A34A).withValues(alpha: 0.45),
                                        fontSize: isStandaloneCard ? 7.5 : 6.6,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: UserAppTheme.mintWash,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: const Color(0xFFD1FAE5)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  TweenAnimationBuilder<int>(
                                    key: ValueKey(isActive),
                                    tween: IntTween(begin: isActive ? 199 : 0, end: 0),
                                    duration: Duration(milliseconds: reduceMotion ? 0 : 750),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, val, _) {
                                      return Text(
                                        '₹$val',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: isStandaloneCard ? 30 : 25,
                                          fontWeight: FontWeight.w900,
                                          color: UserAppTheme.forestDeepText,
                                          height: 1.0,
                                          letterSpacing: -1.0,
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '₹199',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: isStandaloneCard ? 13 : 11.5,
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
                          ],
                        ),
                        const SizedBox(height: 6),
                        _CtaPill(
                          label: 'Book Now',
                          ambientController: ambientController,
                          reduceMotion: reduceMotion,
                          isStandaloneCard: isStandaloneCard,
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
    );
  }
}

/// Slide 2: Dark studio-curtain editorial slide inspired by the
/// "Celebrating Native RO in 5,00,000 Indian homes" dark pleated backdrop.
class _DarkStudioArrivalSlide extends StatelessWidget {
  final bool isStandaloneCard;
  final AnimationController ambientController;
  final bool isActive;
  final bool reduceMotion;

  const _DarkStudioArrivalSlide({
    required this.isStandaloneCard,
    required this.ambientController,
    required this.isActive,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A1410),
        borderRadius: BorderRadius.circular(isStandaloneCard ? 22 : 18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Pleated dark studio curtain ribs
          Positioned.fill(
            child: AnimatedBuilder(
              animation: ambientController,
              builder: (context, _) {
                final shift = reduceMotion
                    ? 0.0
                    : math.sin(ambientController.value * 2 * math.pi) * 0.05;
                return CustomPaint(
                  painter: _CurtainBackdropPainter(lightShift: shift),
                );
              },
            ),
          ),

          // Centered studio editorial typography + rolling counter
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isStandaloneCard ? 28 : 18,
                vertical: 16,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Doorstep experts arriving in',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: isStandaloneCard ? 14 : 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFD1FAE5).withValues(alpha: 0.85),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<int>(
                    key: ValueKey(isActive),
                    tween: IntTween(begin: isActive ? 5 : 20, end: 20),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 900),
                    curve: Curves.easeOutExpo,
                    builder: (context, minutes, _) {
                      return ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0xFFFFFFFF),
                            Color(0xFFA7F3D0),
                            Color(0xFF6EE7B7),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ).createShader(bounds),
                        child: Text(
                          '$minutes Minutes',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isStandaloneCard ? 42 : 34,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.05,
                            letterSpacing: -1.2,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Verified technicians • Live GPS tracking',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: isStandaloneCard ? 13 : 11.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 3: Vibrant gradient promo inspired by the "Salon at home" slide
/// with kinetic cycling service tags (PLUMBING / ELECTRICAL / AC REPAIR / GEYSER).
class _VibrantServicesSlide extends StatelessWidget {
  final bool isStandaloneCard;
  final AnimationController ambientController;
  final AnimationController sheenController;
  final bool isActive;
  final bool reduceMotion;

  static const _services = [
    ('PLUMBING', Icons.plumbing_rounded),
    ('ELECTRICAL', Icons.electrical_services_rounded),
    ('AC REPAIR', Icons.ac_unit_rounded),
    ('APPLIANCES', Icons.home_repair_service_rounded),
  ];

  const _VibrantServicesSlide({
    required this.isStandaloneCard,
    required this.ambientController,
    required this.sheenController,
    required this.isActive,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF065F46),
            Color(0xFF059669),
            Color(0xFF0D9488),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(isStandaloneCard ? 22 : 18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Soft radial highlight behind right emblem
          Positioned(
            right: -30,
            bottom: -30,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.fromLTRB(
              isStandaloneCard ? 24 : 16,
              isStandaloneCard ? 20 : 14,
              isStandaloneCard ? 24 : 16,
              isStandaloneCard ? 22 : 18,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Home fixes made easy',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isStandaloneCard ? 13 : 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Zero visit fee on\nyour first booking',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isStandaloneCard ? 23 : 18.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.15,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Book now',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: isStandaloneCard ? 14 : 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          AnimatedBuilder(
                            animation: ambientController,
                            builder: (context, child) {
                              final dx = reduceMotion
                                  ? 0.0
                                  : 3.0 * math.max(0, math.sin(ambientController.value * 4 * math.pi));
                              return Transform.translate(offset: Offset(dx, 0), child: child);
                            },
                            child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 17),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Kinetic cycling service stamp on the right (like THREADING -> FACIAL -> WAXING)
                Expanded(
                  flex: 2,
                  child: AnimatedBuilder(
                    animation: ambientController,
                    builder: (context, _) {
                      final idx = reduceMotion
                          ? 0
                          : ((ambientController.value * _services.length).floor()) %
                              _services.length;
                      final (label, icon) = _services[idx];

                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 350),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.25),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            ),
                            child: Container(
                              key: ValueKey(label),
                              padding: EdgeInsets.all(isStandaloneCard ? 18 : 14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Icon(
                                icon,
                                size: isStandaloneCard ? 38 : 30,
                                color: UserAppTheme.forestGreen,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Text(
                              label,
                              key: ValueKey('label_$label'),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isStandaloneCard ? 12.5 : 11,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryProgressPills extends StatelessWidget {
  final int count;
  final int currentIndex;
  final Animation<double> progressAnimation;
  final bool isDarkSlide;
  final ValueChanged<int> onSelect;

  const _StoryProgressPills({
    required this.count,
    required this.currentIndex,
    required this.progressAnimation,
    required this.isDarkSlide,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = isDarkSlide
        ? Colors.white.withValues(alpha: 0.30)
        : UserAppTheme.forestGreen.withValues(alpha: 0.20);
    final fillColor = isDarkSlide ? Colors.white : UserAppTheme.forestGreen;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final isActive = index == currentIndex;
        final width = isActive ? 28.0 : 14.0;
        return GestureDetector(
          onTap: () => onSelect(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            margin: const EdgeInsets.only(left: 5),
            width: width,
            height: 4,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(4),
            ),
            clipBehavior: Clip.antiAlias,
            child: isActive
                ? AnimatedBuilder(
                    animation: progressAnimation,
                    builder: (context, _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progressAnimation.value.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: fillColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    },
                  )
                : const SizedBox.shrink(),
          ),
        );
      }),
    );
  }
}

class _IconBullet extends StatelessWidget {
  final IconData icon;
  final String label;
  final double fontSize;

  const _IconBullet({
    required this.icon,
    required this.label,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13.5, color: UserAppTheme.forestDeepText),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: UserAppTheme.forestDeepText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _CtaPill extends StatelessWidget {
  final String label;
  final AnimationController ambientController;
  final bool reduceMotion;
  final bool isStandaloneCard;

  const _CtaPill({
    required this.label,
    required this.ambientController,
    required this.reduceMotion,
    required this.isStandaloneCard,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: isStandaloneCard ? 12.5 : 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 4),
          AnimatedBuilder(
            animation: ambientController,
            builder: (context, child) {
              final dx = reduceMotion
                  ? 0.0
                  : 2.5 * math.max(0, math.sin(ambientController.value * 4 * math.pi));
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: const Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Paints rotating circular stamp typography around the offer price badge.
class _CurvedRingTextPainter extends CustomPainter {
  final String text;
  final Color color;
  final double fontSize;

  _CurvedRingTextPainter({
    required this.text,
    required this.color,
    required this.fontSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 - 4;
    final center = Offset(size.width / 2, size.height / 2);
    final angleStep = (2 * math.pi) / text.length;

    for (var i = 0; i < text.length; i++) {
      final angle = i * angleStep - math.pi / 2;
      final charPainter = TextPainter(
        text: TextSpan(
          text: text[i],
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.rotate(angle + math.pi / 2);
      charPainter.paint(
        canvas,
        Offset(-charPainter.width / 2, -charPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CurvedRingTextPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.color != color ||
      oldDelegate.fontSize != fontSize;
}

/// Paints subtle vertical pleated studio curtains for the dark arrival slide.
class _CurtainBackdropPainter extends CustomPainter {
  final double lightShift;

  _CurtainBackdropPainter({required this.lightShift});

  @override
  void paint(Canvas canvas, Size size) {
    const folds = 18;
    final foldWidth = size.width / folds;

    for (var i = 0; i < folds; i++) {
      final x = i * foldWidth;
      final rect = Rect.fromLTWH(x, 0, foldWidth + 1, size.height);
      final isCenter = (i / folds - 0.5).abs() < 0.25;
      final highlightAlpha = isCenter ? 0.14 : 0.08;

      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF060B09),
            Color.lerp(const Color(0xFF0A1410), const Color(0xFF6EE7B7), highlightAlpha + lightShift.abs())!,
            const Color(0xFF050807),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect);

      canvas.drawRect(rect, paint);
    }

    // Soft top-center spotlight vignette
    final vignette = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 0.95,
        colors: [
          const Color(0xFF10B981).withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant _CurtainBackdropPainter oldDelegate) =>
      oldDelegate.lightShift != lightShift;
}
