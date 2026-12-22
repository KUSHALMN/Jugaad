import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:jugaad_mvp/core/theme/app_colors.dart';
import 'package:jugaad_mvp/core/utils/haptic_feedback_utils.dart';

class ApprovalSubmittedScreen extends StatefulWidget {
  const ApprovalSubmittedScreen({super.key});

  @override
  State<ApprovalSubmittedScreen> createState() => _ApprovalSubmittedScreenState();
}

class _ApprovalSubmittedScreenState extends State<ApprovalSubmittedScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _scaleAnimation = CurvedAnimation(parent: _animController, curve: Curves.elasticOut);
    
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _animController.forward();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.kBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.kSuccess.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle, color: AppColors.kSuccess, size: 56),
                ),
              ),
              const SizedBox(height: 24),
              
              const Text(
                'Registration submitted!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.kTextPrimary),
              ),
              const SizedBox(height: 16),
              const Text(
                "Your registration is under review. You will be notified once approved.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.kTextSecond),
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildTimelineRow(
                      icon: Icons.check_circle_rounded,
                      color: const Color(0xFF10B981),
                      title: 'Application Submitted',
                      subtitle: 'Profile & ID received',
                      delayMs: 120,
                    ),
                    const Divider(height: 20, color: Color(0xFFF1F5F9)),
                    _buildTimelineRow(
                      icon: Icons.face_retouching_natural_rounded,
                      color: const Color(0xFFF59E0B),
                      title: 'Face & Aadhaar Review',
                      subtitle: 'Usually completed within 2 hours',
                      delayMs: 240,
                    ),
                    const Divider(height: 20, color: Color(0xFFF1F5F9)),
                    _buildTimelineRow(
                      icon: Icons.bolt_rounded,
                      color: const Color(0xFF94A3B8),
                      title: 'Go Online & Start Earning',
                      subtitle: 'Receive nearby house jobs instantly',
                      delayMs: 360,
                    ),
                  ],
                ),
              ),
              
              const Spacer(),
              
              ElevatedButton(
                onPressed: () {
                  AppHaptics.mediumSnap();
                  context.go('/worker/home');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.kWorkerPrimary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Go to home', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required int delayMs,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.kTextPrimary),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: AppColors.kTextSecond),
              ),
            ],
          ),
        ),
      ],
    )
        .animate(delay: Duration(milliseconds: delayMs))
        .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
        .slideX(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
  }
}
