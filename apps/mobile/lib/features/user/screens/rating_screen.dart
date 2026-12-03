import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

                      // Interactive Star Selection Logic
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () => _onStarTapped(index + 1),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                                child: Icon(
                                  index < _selectedRating ? Icons.star_rounded : Icons.star_outline_rounded,
                                  size: 46,
                                  color: index < _selectedRating
                                      ? const Color(0xFFF59E0B)
                                      : const Color(0xFFCBD5E1),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: ['On Time', 'Clean Work', 'Fair Pricing', 'Polite Pro']
                            .map((tag) => Chip(
                                  label: Text(
                                    tag,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  backgroundColor: const Color(0xFFF8FAFC),
                                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ))
                            .toList(),
                      ),

                      const SizedBox(height: 32),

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
                                  onPressed: _selectedRating > 0 ? _submitRating : null,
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
