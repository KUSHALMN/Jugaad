import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jugaad_mvp/core/theme/app_colors.dart';
import 'package:jugaad_mvp/core/theme/app_text_styles.dart';
import 'package:jugaad_mvp/core/utils/jugaad_haptics.dart';
import 'package:jugaad_mvp/features/shared/widgets/celebration_overlay.dart';

class RatingScreen extends StatefulWidget {
  final String workerName;
  const RatingScreen({super.key, this.workerName = 'Provider'});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> with TickerProviderStateMixin {
  // PHASE 1 — Setup Controllers
  late AnimationController _submitController;     // 500ms, forward on submit
  late AnimationController _celebrationController; // 1000ms, forward after submit
  late AnimationController _ratingLottieController;

  int _selectedRating = 0;
  bool _isSubmitted = false;
  bool _isFavoritePro = false;
  final Set<String> _selectedCompliments = {};
  int? _selectedTip;

  @override
  void initState() {
    super.initState();
    _submitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _ratingLottieController = AnimationController(
      vsync: this,
    );
  }

  @override
  void dispose() {
    _submitController.dispose();
    _celebrationController.dispose();
    _ratingLottieController.dispose();
    super.dispose();
  }

  void _onStarTapped(int rating) {
    if (_isSubmitted) return;
    
    setState(() {
      _selectedRating = rating;
    });

    // Haptic per star tap
    JugaadHaptics.selection();

    // PHASE 2 — LOTTIE Star Rating Update progress
    if (MediaQuery.of(context).disableAnimations) {
      _ratingLottieController.value = _selectedRating / 5.0;
    } else {
      _ratingLottieController.animateTo(
        _selectedRating / 5.0,
        duration: 300.ms,
      );
    }
  }

  void _submitRating() async {
    if (_selectedRating == 0) return;

    setState(() {
      _isSubmitted = true;
    });

    // Haptic on submit
    JugaadHaptics.success();

    if (_isFavoritePro) {
      SharedPreferences.getInstance().then((prefs) {
        final list = prefs.getStringList('favorite_trusted_pros') ?? <String>[];
        if (!list.contains(widget.workerName)) {
          prefs.setStringList('favorite_trusted_pros', [...list, widget.workerName]);
        }
      }).catchError((_) {});
    }

    if (MediaQuery.of(context).disableAnimations) {
      _submitController.value = 1.0;
      _celebrationController.value = 1.0;
    } else {
      _submitController.forward();
      await Future.delayed(300.ms);
      if (mounted) _celebrationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rate Your Experience'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A0F172A),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'How was your job with ${widget.workerName}?',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heading2(color: const Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 28),

                      // PHASE 2 — LOTTIE Star Rating 
                      SizedBox(
                        width: 200,
                        height: 50,
                        child: Lottie.asset(
                          'assets/lottie/stars_rating.json',
                          controller: _ratingLottieController,
                          repeat: false,
                          frameRate: FrameRate(60),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Interactive Star Selection with Elastic Spring Physics
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final isFilled = index < _selectedRating;
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () => _onStarTapped(index + 1),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                                child: AnimatedScale(
                                  scale: isFilled ? 1.16 : 1.0,
                                  duration: Duration(milliseconds: 260 + (index * 35)),
                                  curve: Curves.elasticOut,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: isFilled
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                                                blurRadius: 14,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : const [],
                                    ),
                                    child: AnimatedScale(
                                      scale: isFilled ? 1.12 : 1.0,
                                      duration: const Duration(milliseconds: 280),
                                      curve: Curves.elasticOut,
                                      child: Icon(
                                        isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                        size: 46,
                                        color: isFilled
                                            ? const Color(0xFFF59E0B)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),

                      if (_selectedRating > 0) ...[
                        const SizedBox(height: 8),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Text(
                            _selectedRating == 5
                                ? 'Outstanding Service! ✨'
                                : _selectedRating >= 4
                                    ? 'Great Experience 👍'
                                    : 'Thanks for the honest feedback',
                            key: ValueKey(_selectedRating == 5 ? '5' : (_selectedRating >= 4 ? '4' : 'low')),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: ['On Time', 'Clean Work', 'Fair Pricing', 'Polite Pro']
                            .asMap()
                            .entries
                            .map((entry) {
                              final idx = entry.key;
                              final tag = entry.value;
                              final isSelected = _selectedCompliments.contains(tag);
                              return MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: _isSubmitted
                                      ? null
                                      : () {
                                          JugaadHaptics.selection();
                                          setState(() {
                                            if (isSelected) {
                                              _selectedCompliments.remove(tag);
                                            } else {
                                              _selectedCompliments.add(tag);
                                            }
                                          });
                                        },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFF0F172A)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFF0F172A)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Text(
                                      tag,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                )
                                    .animate(delay: (idx * 50).ms)
                                    .fadeIn(duration: 240.ms)
                                    .slideY(begin: 0.12, end: 0),
                              );
                            })
                            .toList(),
                      ),

                      const SizedBox(height: 18),
                      // Optional Appreciation Tip Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [20, 50, 100].map((amt) {
                          final isSelected = _selectedTip == amt;
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: _isSubmitted
                                  ? null
                                  : () {
                                      JugaadHaptics.selection();
                                      setState(() => _selectedTip = isSelected ? null : amt);
                                    },
                              child: AnimatedScale(
                                scale: isSelected ? 1.06 : 1.0,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutBack,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFECFDF5)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF059669)
                                          : const Color(0xFFE2E8F0),
                                      width: isSelected ? 1.4 : 1.0,
                                    ),
                                  ),
                                  child: Text(
                                    '+ ₹$amt Tip',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? const Color(0xFF059669)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      if (_selectedRating == 5) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFEF3C7), Color(0xFFFFEDD5)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.45)),
                          ),
                          child: const Text(
                            '✨ Awesome! 5-Star Jugaad Service',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ).animate().scale(begin: const Offset(0.85, 0.85), duration: 240.ms).fadeIn(),
                      ],

                      const SizedBox(height: 14),
                      // 1-Tap Save as Trusted Pro Toggle
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: _isSubmitted
                              ? null
                              : () {
                                  JugaadHaptics.selection();
                                  setState(() => _isFavoritePro = !_isFavoritePro);
                                },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: _isFavoritePro ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _isFavoritePro ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                                width: _isFavoritePro ? 1.4 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isFavoritePro ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  size: 16,
                                  color: _isFavoritePro ? const Color(0xFF059669) : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _isFavoritePro
                                        ? '${widget.workerName} saved to Trusted Pros'
                                        : 'Save ${widget.workerName} as Trusted Pro',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _isFavoritePro ? const Color(0xFF047857) : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      AnimatedSwitcher(
                        duration: 400.ms,
                        transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                        child: _isSubmitted
                            ? Container(
                                key: const ValueKey('done'),
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF059669),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF059669).withValues(alpha: 0.35),
                                      blurRadius: 18,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.star_rounded, color: Colors.white, size: 18),
                                    SizedBox(width: 8),
                                    Text(
                                      'Rating Submitted!',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : SizedBox(
                                key: const ValueKey('submit'),
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _selectedRating > 0
                                      ? () {
                                          JugaadHaptics.medium();
                                          _submitRating();
                                        }
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    backgroundColor: const Color(0xFF0F172A),
                                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Submit Review',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Celebration Confetti & Checkmark Overlay
          if (_isSubmitted)
            Positioned.fill(
              child: CelebrationOverlay(
                title: 'Review Submitted! ⭐',
                subtitle: 'Thank you for helping keep our community rated and trusted.',
                autoDismissDuration: const Duration(milliseconds: 2500),
                onDismiss: () {
                  if (mounted && Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}
