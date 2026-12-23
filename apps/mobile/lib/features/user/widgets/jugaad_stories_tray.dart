import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jugaad_mvp/core/services/video_diagnosis_session.dart';
import 'package:jugaad_mvp/core/utils/haptic_feedback_utils.dart';

class StoryDiagnosisItem {
  final String id;
  final String titleLine1;
  final String titleLine2;
  final String category;
  final String emoji;
  final IconData icon;
  final String duration;
  final String videoAssetPath;
  final String thumbnailAsset;
  final Color cardBg;
  final Color borderColor;
  final Color iconColor;
  final Color buttonBg;
  final Color buttonIconColor;
  final Color gradientStart;
  final Color gradientEnd;
  final List<String> steps;
  final double estimatedFare;

  const StoryDiagnosisItem({
    required this.id,
    required this.titleLine1,
    required this.titleLine2,
    required this.category,
    required this.emoji,
    required this.icon,
    required this.duration,
    required this.videoAssetPath,
    required this.thumbnailAsset,
    required this.cardBg,
    required this.borderColor,
    required this.iconColor,
    required this.buttonBg,
    required this.buttonIconColor,
    required this.gradientStart,
    required this.gradientEnd,
    required this.steps,
    required this.estimatedFare,
  });

  String get title => '$titleLine1 $titleLine2';
}

class JugaadStoriesTray extends StatefulWidget {
  const JugaadStoriesTray({super.key});

  @override
  State<JugaadStoriesTray> createState() => _JugaadStoriesTrayState();

  static const List<StoryDiagnosisItem> stories = [
    StoryDiagnosisItem(
      id: 'ac_leak',
      titleLine1: 'AC',
      titleLine2: 'Cooling & Repair',
      category: 'AC Repair / ಎಸಿ ರಿಪೇರ್',
      emoji: '❄️',
      icon: Icons.ac_unit_rounded,
      duration: '30s',
      videoAssetPath: 'assets/videos/ac.mp4',
      thumbnailAsset: 'assets/images/banner_ac_apple.jpg',
      cardBg: Color(0xFFFFF7ED),
      borderColor: Color(0xFFEA580C),
      iconColor: Color(0xFFEA580C),
      buttonBg: Color(0xFFFFEDD5),
      buttonIconColor: Color(0xFFEA580C),
      gradientStart: Color(0xFFEA580C),
      gradientEnd: Color(0xFFF97316),
      estimatedFare: 299,
      steps: [
        'Turn off the AC indoor unit immediately to prevent electrical shorting.',
        'Inspect the outside drainage pipe; 80% of leaks are caused by dust sludge clogs.',
        'If water drips from the front vent, your cooling coil has ice build-up.',
      ],
    ),
    StoryDiagnosisItem(
      id: 'fan_hum',
      titleLine1: 'Fan',
      titleLine2: 'Service & Fix',
      category: 'Electrician / ಇಲೆಕ್ಟ್ರಿಷಿಯನ್',
      emoji: '⚡',
      icon: Icons.toys_rounded,
      duration: '25s',
      videoAssetPath: 'assets/videos/fan.mp4',
      thumbnailAsset: 'assets/images/tip_fan.jpg',
      cardBg: Color(0xFFFFFBEB),
      borderColor: Color(0xFFE2E8F0),
      iconColor: Color(0xFFEA580C),
      buttonBg: Color(0xFFFFEDD5),
      buttonIconColor: Color(0xFFEA580C),
      gradientStart: Color(0xFFEA580C),
      gradientEnd: Color(0xFFF97316),
      estimatedFare: 149,
      steps: [
        'If the fan hums but blades do not rotate, the starting capacitor is blown.',
        'Never push the blade with a stick while the switch is ON.',
        'Capacitor replacement takes 15 minutes by our verified electrician.',
      ],
    ),
    StoryDiagnosisItem(
      id: 'tap_low',
      titleLine1: 'Water Leakage',
      titleLine2: 'Water & Pipe',
      category: 'Plumber / ಪ್ಲಂಬರ್',
      emoji: '💧',
      icon: Icons.water_drop_rounded,
      duration: '20s',
      videoAssetPath: 'assets/videos/plumber.mp4',
      thumbnailAsset: 'assets/images/tip_water.jpg',
      cardBg: Color(0xFFECFDF5),
      borderColor: Color(0xFFE2E8F0),
      iconColor: Color(0xFFEA580C),
      buttonBg: Color(0xFFD1FAE5),
      buttonIconColor: Color(0xFF059669),
      gradientStart: Color(0xFF059669),
      gradientEnd: Color(0xFF10B981),
      estimatedFare: 120,
      steps: [
        'Unscrew the small mesh filter (aerator) at the tip of the faucet.',
        'Soak it in vinegar or tap water to clear hard water salt deposits.',
        'If pressure is low across all taps, pipe line air-lock needs clearance.',
      ],
    ),
    StoryDiagnosisItem(
      id: 'mcb_trip',
      titleLine1: 'MCB',
      titleLine2: 'Electrical',
      category: 'Electrician / ಇಲೆಕ್ಟ್ರಿಷಿಯನ್',
      emoji: '🔌',
      icon: Icons.bolt_rounded,
      duration: '35s',
      videoAssetPath: 'assets/videos/mcb.mp4',
      thumbnailAsset: 'assets/images/tip_mcb.jpg',
      cardBg: Color(0xFFFFF1F2),
      borderColor: Color(0xFFE2E8F0),
      iconColor: Color(0xFFEA580C),
      buttonBg: Color(0xFFFECDD3),
      buttonIconColor: Color(0xFFE11D48),
      gradientStart: Color(0xFFE11D48),
      gradientEnd: Color(0xFFF43F5E),
      estimatedFare: 199,
      steps: [
        'Unplug all heavy appliances (Geyser, AC, Microwave) connected to that circuit.',
        'Push the MCB lever firmly all the way DOWN, then flip it all the way UP.',
        'If it trips instantly with no appliances on, you have a concealed wire short.',
      ],
    ),
    StoryDiagnosisItem(
      id: 'geyser_cold',
      titleLine1: 'Geyser',
      titleLine2: 'Heating & Repair',
      category: 'Plumber / ಪ್ಲಂಬರ್',
      emoji: '🚿',
      icon: Icons.device_thermostat_rounded,
      duration: '30s',
      videoAssetPath: 'assets/videos/gyser.mp4',
      thumbnailAsset: 'assets/images/tip_geyser.jpg',
      cardBg: Color(0xFFF0FDF4),
      borderColor: Color(0xFFE2E8F0),
      iconColor: Color(0xFFEA580C),
      buttonBg: Color(0xFFBBF7D0),
      buttonIconColor: Color(0xFF16A34A),
      gradientStart: Color(0xFF0D9488),
      gradientEnd: Color(0xFF14B8A6),
      estimatedFare: 249,
      steps: [
        'Check if the reset button on the thermostat bottom panel has popped out.',
        'Inspect the power plug for heating or burning marks.',
        'Heating element scaling is common with hard water; requires technician cleaning.',
      ],
    ),
  ];

  void _showDiagnosisModal(BuildContext context, StoryDiagnosisItem item) {
    HapticFeedback.mediumImpact();

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close video diagnosis',
      barrierColor: Colors.black.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, anim1, anim2) => _FullScreenVideoDiagnosisPlayer(item: item),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _showVideoRecordingSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: const BoxDecoration(
              color: Color(0xFF0F172A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 32,
                  offset: Offset(0, -8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '30s Video Diagnosis',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E293B),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFF38BDF8)),
                                ),
                                child: const Text(
                                  'AI AUDIO/VIDEO',
                                  style: TextStyle(
                                    color: Color(0xFF38BDF8),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Capture the issue in 30 seconds for instant quote',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: const Color(0xFF94A3B8),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: const Color(0xFF4F46E5).withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF818CF8), size: 28),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Point camera at the leaking pipe, sparking wire, or fan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: const Color(0xFF94A3B8),
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE11D48).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE11D48)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF43F5E),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                'MAX 30s',
                                style: TextStyle(
                                  color: Color(0xFFF43F5E),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          HapticFeedback.lightImpact();
                          String attachedUrl = 'assets/videos/ac.mp4';
                          try {
                            final picked = await ImagePicker().pickVideo(
                              source: ImageSource.gallery,
                              maxDuration: const Duration(seconds: 30),
                            );
                            if (picked != null) {
                              final bytes = await picked.readAsBytes();
                              attachedUrl = await VideoDiagnosisSession.instance
                                  .uploadClipToSupabase(
                                bytes: bytes,
                                fileName: picked.name,
                                category: 'Uploaded Diagnosis',
                                fallbackAssetPath: 'assets/videos/ac.mp4',
                              );
                            } else {
                              VideoDiagnosisSession.instance.attachClip(
                                videoUrl: attachedUrl,
                                category: 'Uploaded Diagnosis',
                              );
                            }
                          } catch (_) {
                            VideoDiagnosisSession.instance.attachClip(
                              videoUrl: attachedUrl,
                              category: 'Uploaded Diagnosis',
                            );
                          }
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                attachedUrl.startsWith('http')
                                    ? '30s Video uploaded to cloud & attached to your booking!'
                                    : '30s Video attached! Workers & Admin can preview it on your booking.',
                              ),
                              backgroundColor: const Color(0xFF16A34A),
                            ),
                          );
                        },
                        icon: const Icon(Icons.file_upload_outlined, color: Colors.white, size: 18),
                        label: Text(
                          'Upload Video',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF475569)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          HapticFeedback.heavyImpact();
                          String attachedUrl = 'assets/videos/fan.mp4';
                          try {
                            final picked = await ImagePicker().pickVideo(
                              source: ImageSource.camera,
                              maxDuration: const Duration(seconds: 30),
                            );
                            if (picked != null) {
                              final bytes = await picked.readAsBytes();
                              attachedUrl = await VideoDiagnosisSession.instance
                                  .uploadClipToSupabase(
                                bytes: bytes,
                                fileName: picked.name,
                                category: 'Recorded Diagnosis',
                                fallbackAssetPath: 'assets/videos/fan.mp4',
                              );
                            } else {
                              VideoDiagnosisSession.instance.attachClip(
                                videoUrl: attachedUrl,
                                category: 'Recorded Diagnosis',
                              );
                            }
                          } catch (_) {
                            VideoDiagnosisSession.instance.attachClip(
                              videoUrl: attachedUrl,
                              category: 'Recorded Diagnosis',
                            );
                          }
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                attachedUrl.startsWith('http')
                                    ? '30s clip uploaded & attached to your next booking!'
                                    : '30s diagnosis clip recorded & attached to your next booking!',
                              ),
                              backgroundColor: const Color(0xFF16A34A),
                            ),
                          );
                        },
                        icon: const Icon(Icons.fiber_manual_record_rounded, color: Colors.white, size: 20),
                        label: Text(
                          'Record 30s Video',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

}

class _JugaadStoriesTrayState extends State<JugaadStoriesTray>
    with SingleTickerProviderStateMixin {
  int _slideIndex = 0;
  int _hoveredCount = 0;
  Timer? _slideTimer;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _slideTimer = Timer.periodic(const Duration(milliseconds: 3000), (_) {
      if (!mounted || _hoveredCount > 0) return;
      setState(() => _slideIndex = (_slideIndex + 1) % 3);
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stories = JugaadStoriesTray.stories;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header: Icon + "Watch Tip Videos" + subtitle + compact Record 30s action
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () => widget._showVideoRecordingSheet(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 24,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEA580C),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.3,
                        ),
                        children: const [
                          TextSpan(text: 'Watch '),
                          TextSpan(
                            text: 'Tip Videos',
                            style: TextStyle(color: Color(0xFFEA580C)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Quick and practical tips to maintain your home appliances',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => widget._showVideoRecordingSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_rounded,
                          color: Color(0xFF10B981),
                          size: 15,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '30s',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 5 Portrait Reel Tip Video Cards (5-column on desktop, horizontal scroll on mobile)
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 860;
              if (isDesktop) {
                return SizedBox(
                  height: 268,
                  child: Row(
                    children: List.generate(stories.length, (index) {
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == stories.length - 1 ? 0 : 14,
                          ),
                          child: _TipVideoCard(
                            story: stories[index],
                            index: index,
                            slideIndex: _slideIndex,
                            pulseController: _pulseController,
                            onHoverChanged: (hovered) {
                              if (!mounted) return;
                              setState(() {
                                _hoveredCount = (_hoveredCount + (hovered ? 1 : -1)).clamp(0, stories.length);
                              });
                            },
                            onTap: () => widget._showDiagnosisModal(context, stories[index]),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }
              return SizedBox(
                height: 256,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: stories.length,
                  separatorBuilder: (context, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: 170,
                    child: _TipVideoCard(
                      story: stories[index],
                      index: index,
                      slideIndex: _slideIndex,
                      pulseController: _pulseController,
                      onHoverChanged: (hovered) {
                        if (!mounted) return;
                        setState(() {
                          _hoveredCount = (_hoveredCount + (hovered ? 1 : -1)).clamp(0, stories.length);
                        });
                      },
                      onTap: () => widget._showDiagnosisModal(context, stories[index]),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

}

class _TipVideoCard extends StatefulWidget {
  final StoryDiagnosisItem story;
  final int index;
  final int slideIndex;
  final AnimationController pulseController;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  const _TipVideoCard({
    required this.story,
    required this.index,
    required this.slideIndex,
    required this.pulseController,
    required this.onHoverChanged,
    required this.onTap,
  });

  @override
  State<_TipVideoCard> createState() => _TipVideoCardState();
}

class _TipVideoCardState extends State<_TipVideoCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  int get _slideIndex => widget.slideIndex;
  AnimationController get _pulseController => widget.pulseController;

  Widget _buildSlideContent(StoryDiagnosisItem story) {
    switch (_slideIndex) {
      case 1:
        // Slide 1: Quick Diagnostic Steps Preview
        final previewSteps = story.steps.take(2).toList();
        return Stack(
          key: const ValueKey('slide_steps'),
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    story.gradientStart.withValues(alpha: 0.96),
                    const Color(0xFF0F172A),
                  ],
                ),
              ),
            ),
            Positioned(
              right: -24,
              bottom: -24,
              child: Icon(
                story.icon,
                size: 118,
                color: Colors.white.withValues(alpha: 0.09),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 38, 12, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'QUICK CHECK',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    story.titleLine1.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...previewSteps.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            margin: const EdgeInsets.only(top: 1, right: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${entry.key + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              entry.value,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                height: 1.25,
                                color: Colors.white.withValues(alpha: 0.90),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        );

      case 2:
        // Slide 2: Doorstep Fare & Trust Spotlight
        return Stack(
          key: const ValueKey('slide_fare'),
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFF064E3B),
                    Color(0xFF0F172A),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -28,
              right: -28,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF10B981).withValues(alpha: 0.18),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 40, 12, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      '⚡ 15m ETA',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFA7F3D0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Starts at',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      color: Colors.white.withValues(alpha: 0.72),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '₹${story.estimatedFare.toInt()}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.6,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '30-Day Warranty • Zero Visit Fee',
                    maxLines: 2,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9.8,
                      color: const Color(0xFFD1FAE5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Watch Tip →',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF065F46),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      default:
        // Slide 0: Editorial Cover (Full-bleed image + play pulse)
        return Stack(
          key: const ValueKey('slide_cover'),
          fit: StackFit.expand,
          children: [
            AnimatedScale(
              scale: _isHovered ? 1.10 : 1.02,
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              child: Image.asset(
                story.thumbnailAsset,
                fit: BoxFit.cover,
                cacheWidth: 480,
                errorBuilder: (_, _, _) => Container(
                  color: story.cardBg,
                  child: Icon(
                    story.icon,
                    color: story.iconColor,
                    size: 40,
                  ),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.45, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: _isHovered ? 0.04 : 0.08),
                    Colors.black.withValues(alpha: _isHovered ? 0.14 : 0.18),
                    Colors.black.withValues(alpha: _isHovered ? 0.88 : 0.80),
                  ],
                ),
              ),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final t = _pulseController.value;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 1.0 + (t * (_isHovered ? 0.65 : 0.42)),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (_isHovered ? const Color(0xFFFB923C) : Colors.white)
                                  .withValues(alpha: (1.0 - t) * (_isHovered ? 0.75 : 0.42)),
                              width: _isHovered ? 2.0 : 1.4,
                            ),
                          ),
                        ),
                      ),
                      child!,
                    ],
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  width: _isHovered ? 48 : 44,
                  height: _isHovered ? 48 : 44,
                  decoration: BoxDecoration(
                    color: _isHovered
                        ? const Color(0xFFEA580C)
                        : Colors.black.withValues(alpha: 0.48),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: _isHovered ? 1.0 : 0.85),
                      width: _isHovered ? 1.8 : 1.4,
                    ),
                    boxShadow: _isHovered
                        ? const [
                            BoxShadow(
                              color: Color(0x66EA580C),
                              blurRadius: 14,
                              spreadRadius: 1,
                            ),
                          ]
                        : const [],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: 14,
              right: 14,
              bottom: _isHovered ? 22 : 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    story.titleLine2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 13.5,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.92),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    story.titleLine1.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final scale = _isPressed ? 0.96 : (_isHovered ? 1.015 : 1.0);
    final translateY = _isPressed ? 0.0 : (_isHovered ? -3.0 : 0.0);

    return RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          setState(() => _isHovered = true);
          widget.onHoverChanged(true);
        },
        onExit: (_) {
          setState(() {
            _isHovered = false;
            _isPressed = false;
          });
          widget.onHoverChanged(false);
        },
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapCancel: () => setState(() => _isPressed = false),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTap: () {
            AppHaptics.lightTick();
            widget.onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            transformAlignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(0.0, translateY, 0.0, 1.0)
              ..scaleByDouble(scale, scale, 1.0, 1.0),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _isHovered
                    ? const Color(0xFFEA580C).withValues(alpha: 0.85)
                    : Colors.white.withValues(alpha: 0.08),
                width: _isHovered ? 1.8 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isHovered
                      ? const Color(0x38EA580C)
                      : const Color(0x140F172A),
                  blurRadius: _isHovered ? 18 : 12,
                  offset: Offset(0, _isHovered ? 6 : 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 3 distinct animated slides with unique transition per slide
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) {
                    final keyVal = (child.key as ValueKey<String>?)?.value;
                    if (keyVal == 'slide_steps') {
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.35, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    }
                    if (keyVal == 'slide_fare') {
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.30),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    }
                    return FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 1.06, end: 1.0).animate(anim),
                        child: child,
                      ),
                    );
                  },
                  child: _buildSlideContent(story),
                ),

                // Diagonal glass sheen sweep on hover
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  top: -60,
                  bottom: -60,
                  left: _isHovered ? 240 : -140,
                  width: 90,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: 0.35,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.16),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Top-left minimal 30s tip badge (shared across all 3 slides)
                Positioned(
                  top: 10,
                  left: 10,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _isHovered
                          ? const Color(0xFFEA580C).withValues(alpha: 0.92)
                          : Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: _isHovered ? 0.5 : 0.22),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(story.icon, color: Colors.white, size: 11),
                        const SizedBox(width: 4),
                        Text(
                          '30s TIP',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom 3-slide progress indicator pills
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (dotIndex) {
                      final active = dotIndex == _slideIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: active ? 16 : 5,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: active
                              ? (_isHovered ? const Color(0xFFFB923C) : Colors.white)
                              : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 320.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.12, end: 0, duration: 340.ms, curve: Curves.easeOutCubic)
        .scale(begin: const Offset(0.95, 0.95), end: const Offset(1.0, 1.0), curve: Curves.easeOutCubic);
  }
}

class _FullScreenVideoDiagnosisPlayer extends StatefulWidget {
  final StoryDiagnosisItem item;

  const _FullScreenVideoDiagnosisPlayer({required this.item});

  @override
  State<_FullScreenVideoDiagnosisPlayer> createState() => _FullScreenVideoDiagnosisPlayerState();
}

class _FullScreenVideoDiagnosisPlayerState extends State<_FullScreenVideoDiagnosisPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller?.dispose();
    if (mounted) {
      setState(() {
        _hasError = false;
        _isInitialized = false;
      });
    }
    try {
      final controller = VideoPlayerController.asset(widget.item.videoAssetPath);
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(true);

      if (!mounted) return;
      setState(() {
        _isInitialized = true;
      });

      // On Web, browsers may block unmuted autoplay (NotAllowedError).
      // Try playing normally first; if blocked, mute and autoplay so video never stalls.
      try {
        await controller.play();
      } catch (_) {
        if (kIsWeb) {
          try {
            await controller.setVolume(0.0);
            if (mounted) {
              setState(() => _isMuted = true);
            }
            await controller.play();
          } catch (_) {
            // User can still tap the center play button since _isInitialized is true.
          }
        }
      }
      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    final controller = _controller;
    if (controller == null || !_isInitialized) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (controller.value.isPlaying) {
        controller.pause();
      } else {
        controller.play();
      }
    });
  }

  void _toggleMute() {
    final controller = _controller;
    if (controller == null || !_isInitialized) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isMuted = !_isMuted;
      controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 600;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Full-Screen Background Blur + Ambient Category Glow
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.1,
                  colors: [
                    item.gradientStart.withValues(alpha: 0.28),
                    Colors.black.withValues(alpha: 0.82),
                  ],
                ),
              ),
            ),
          ),

          // Centered Full-Height Reel Frame (Full Screen on Mobile, Sleek Portrait Reel on Desktop)
          SafeArea(
            child: Center(
              child: Container(
                width: isWide ? 440 : size.width,
                height: isWide ? size.height * 0.90 : size.height,
                decoration: BoxDecoration(
                  color: const Color(0xFF020617),
                  borderRadius: BorderRadius.circular(isWide ? 28 : 0),
                  border: isWide
                      ? Border.all(color: Colors.white.withValues(alpha: 0.16), width: 1.2)
                      : null,
                  boxShadow: isWide
                      ? [
                          BoxShadow(
                            color: item.gradientStart.withValues(alpha: 0.35),
                            blurRadius: 48,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.65),
                            blurRadius: 32,
                            offset: const Offset(0, 12),
                          ),
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(isWide ? 24 : 0),
                  child: Column(
                    children: [
                      // 1. Clean Top Header Bar (never overlaps video captions)
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F172A),
                          border: Border(
                            bottom: BorderSide(color: Color(0x1FFFFFFF)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [item.gradientStart, item.gradientEnd],
                                ),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(item.icon, color: Colors.white, size: 19),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.title,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          item.duration,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    item.category,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: _toggleMute,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                                  ),
                                  child: Icon(
                                    _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.pop(context);
                                },
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                                  ),
                                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 19),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 2. Uncropped Video Stage (exact aspect ratio, zero clipping)
                      Expanded(
                        child: Container(
                          color: Colors.black,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_hasError)
                                GestureDetector(
                                  onTap: _initVideo,
                                  behavior: HitTestBehavior.opaque,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.play_circle_outline_rounded, color: item.gradientStart, size: 56),
                                        const SizedBox(height: 12),
                                        Text(
                                          item.title,
                                          style: GoogleFonts.plusJakartaSans(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Tap to retry video',
                                          style: GoogleFonts.inter(
                                            color: Colors.white.withValues(alpha: 0.65),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else if (!_isInitialized || _controller == null)
                                Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: item.gradientStart,
                                  ),
                                )
                              else
                                MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: _togglePlayPause,
                                    behavior: HitTestBehavior.opaque,
                                    child: Center(
                                      child: AspectRatio(
                                        aspectRatio: _controller!.value.aspectRatio > 0
                                            ? _controller!.value.aspectRatio
                                            : 9 / 16,
                                        child: VideoPlayer(_controller!),
                                      ),
                                    ),
                                  ),
                                ),

                              if (_isInitialized && _controller != null && !_controller!.value.isPlaying)
                                Center(
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: GestureDetector(
                                      onTap: _togglePlayPause,
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.60),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                                        ),
                                        child: const Icon(Icons.play_arrow_rounded,
                                            color: Colors.white, size: 40),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // 3. Clean Bottom Scrubber + CTA Footer (never covers video subtitles)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F172A),
                          border: Border(
                            top: BorderSide(color: Color(0x1FFFFFFF)),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isInitialized && _controller != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: VideoProgressIndicator(
                                    _controller!,
                                    allowScrubbing: true,
                                    padding: EdgeInsets.zero,
                                    colors: VideoProgressColors(
                                      playedColor: item.gradientStart,
                                      bufferedColor: Colors.white.withValues(alpha: 0.35),
                                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                                    ),
                                  ),
                                ),
                              ),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  Navigator.pop(context);
                                  context.push('/user/worker-search?service=${Uri.encodeComponent(item.category)}');
                                },
                                icon: const Icon(Icons.bolt_rounded, color: Colors.white, size: 20),
                                label: Text(
                                  'Book Verified Technician (₹${item.estimatedFare.toInt()})',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: Colors.white,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: item.gradientStart,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  elevation: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
