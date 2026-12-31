import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jugaad_mvp/core/localization/app_localizations.dart';
import 'package:jugaad_mvp/core/widgets/language_selector_sheet.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jugaad_mvp/core/config/supabase_config.dart';
import 'package:jugaad_mvp/core/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:jugaad_mvp/core/theme/app_colors.dart';
import 'package:lottie/lottie.dart';

import 'earnings_screen.dart';
import 'account_settings_screen.dart';
import 'payment_methods_screen.dart';
import 'notification_settings_screen.dart';
import 'payout_settings_screen.dart';
import 'bank_account_screen.dart';
import 'edit_worker_profile_screen.dart';
import '../widgets/worker_job_history_bottom_sheet.dart';
import '../widgets/worker_dashboard_sheets.dart';
import '../widgets/worker_gate_pass_dialog.dart';
import '../../shared/screens/help_support_screen.dart';
import '../../common/screens/legal_policy_screen.dart';
import 'package:jugaad_mvp/core/utils/jugaad_haptics.dart';

class WorkerPortalScreen extends ConsumerStatefulWidget {
  final VoidCallback onSwitchMode;
  const WorkerPortalScreen({super.key, required this.onSwitchMode});

  @override
  ConsumerState<WorkerPortalScreen> createState() => _WorkerPortalScreenState();
}

class _WorkerPortalScreenState extends ConsumerState<WorkerPortalScreen> with TickerProviderStateMixin {
  bool? _optimisticOnlineStatus;
  int? _selectedSparkDay;

  late AnimationController _entryController;
  late AnimationController _ratingController;
  late AnimationController _shimmerController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(vsync: this, duration: 800.ms)..forward();
    _ratingController = AnimationController(vsync: this, duration: 600.ms);
    _shimmerController = AnimationController(vsync: this, duration: 1800.ms)..repeat();
    _pulseController = AnimationController(vsync: this, duration: 1200.ms)..repeat(reverse: true);

    _ratingController.addStatusListener((s) {
      if (s == AnimationStatus.forward) JugaadHaptics.light();
      if (s == AnimationStatus.completed) JugaadHaptics.selection();
    });

    Future.delayed(400.ms, () {
      if (mounted) _ratingController.forward();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => JugaadHaptics.light());
  }

  @override
  void dispose() {
    _entryController.dispose();
    _ratingController.dispose();
    _shimmerController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty) return '??';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    String uid = '';
    try {
      uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {}
    final primaryColor = AppColors.kWorkerPrimary;
    final primaryLightColor = AppColors.kWorkerPrimaryLight;

    Stream<List<Map<String, dynamic>>>? workerStream;
    try {
      workerStream = SupabaseConfig.client
          .from('workers')
          .stream(primaryKey: ['id'])
          .eq('id', uid);
    } catch (_) {
      workerStream = Stream.value(<Map<String, dynamic>>[]);
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: workerStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData && !snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: _buildSkeleton(),
              ),
            ),
          );
        }

        final list = (snapshot.hasData && snapshot.data != null) ? snapshot.data! : <Map<String, dynamic>>[];
        final data = list.isNotEmpty ? list.first : <String, dynamic>{};
        String name = data['name'] as String? ?? '';
        if (name.trim().isEmpty || name == 'No Name') {
          try {
            final user = FirebaseAuth.instance.currentUser;
            final firebaseName = user?.displayName;
            if (firebaseName != null && firebaseName.trim().isNotEmpty) {
              name = firebaseName;
            } else {
              final email = user?.email;
              if (email != null && email.contains('@')) {
                name = email.split('@').first;
              } else {
                name = 'Worker';
              }
            }
          } catch (_) {
            name = 'Worker';
          }
        }
        final phone = data['phone'] as String? ?? '';
        final specialities = List<String>.from(data['specialities'] as List? ?? []);
        final currentOnlineStatus = (data['isOnline'] ?? data['is_online']) as bool? ?? false;
        final activeOnlineStatus = _optimisticOnlineStatus ?? currentOnlineStatus;
        final initials = _getInitials(name);

        final totalJobsCompleted = data['totalJobsCompleted'] ?? data['total_jobs'] ?? 0;
        final rawRating = data['rating'];
        final ratingDisplay = (rawRating != null && totalJobsCompleted > 0)
            ? (rawRating as num).toDouble().toStringAsFixed(1)
            : '4.9';
        final totalEarnings = data['totalEarnings'] ?? data['total_earnings'] ?? '0';

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
              onPressed: () => context.go('/worker/home'),
            ),
            titleSpacing: 0,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    ref.watch(translationsProvider).workerAccountTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFF059669)),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            'Mysuru',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: TextButton.icon(
                  onPressed: () {
                    JugaadHaptics.selection();
                    final rawSkills = data['skills'];
                    final trade = (rawSkills is List && rawSkills.isNotEmpty)
                        ? rawSkills.first.toString()
                        : (data['trade']?.toString() ?? 'Verified Technician');
                    WorkerGatePassDialog.show(
                      context,
                      workerName: (data['full_name'] ?? data['name'] ?? 'Jugaad Partner').toString(),
                      trade: trade,
                      avatarUrl: (data['face_photo_url'] ?? data['avatar_url'])?.toString(),
                      isVerified: (data['approval_status'] ?? 'approved') == 'approved',
                    );
                  },
                  icon: const Icon(Icons.badge_rounded, size: 15, color: Color(0xFF065F46)),
                  label: Text(
                    'Gate ID',
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF065F46),
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFECFDF5),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFA7F3D0)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Column(
                  children: [
                const SizedBox(height: 14),

                // 1. HERO DUTY RADAR CAPSULE (Full Width)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: _buildDutyRadarCapsule(
                    activeOnlineStatus: activeOnlineStatus,
                    uid: uid,
                    context: context,
                  ),
                ),

                const SizedBox(height: 14),

                // 2 & 3 & 4 & 6. RESPONSIVE 2-COLUMN BENTO GRID ON WIDE SCREENS (> 800px)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 800;

                      final identityCard = _buildPartnerIdentityCard(
                        name: name,
                        phone: phone,
                        initials: initials,
                        ratingDisplay: ratingDisplay,
                        totalJobsCompleted: totalJobsCompleted,
                        isVerified: data['isVerified'] as bool? ?? true,
                        data: data,
                      );

                      final earningsCard = _buildHeroEarningsCard(
                        totalEarnings: totalEarnings.toString(),
                        context: context,
                      );

                      final quickActions = _buildQuickActionMatrix(context);

                      final specialitiesSection = _buildSpecialitiesSection(
                        specialities: specialities,
                        primaryColor: primaryColor,
                        primaryLightColor: primaryLightColor,
                      );

                      if (isWide) {
                        return Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: identityCard),
                                const SizedBox(width: 16),
                                Expanded(child: earningsCard),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: quickActions),
                                const SizedBox(width: 16),
                                Expanded(child: specialitiesSection),
                              ],
                            ),
                          ],
                        );
                      }

                      return Column(
                        children: [
                          identityCard,
                          const SizedBox(height: 14),
                          earningsCard,
                          const SizedBox(height: 16),
                          quickActions,
                          const SizedBox(height: 16),
                          specialitiesSection,
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // 5. DUAL-CARD PORTAL SWITCHER
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: _buildPortalSelector(),
                ),

                const SizedBox(height: 16),

                // 7. PREFERENCES, FINANCIALS & OPERATIONAL MENU
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: _buildGroupedMenu(context: context, data: data),
                ),

                const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 1. Hero Online/Offline Duty Radar Capsule with Breathing Pulse Beacon
  Widget _buildDutyRadarCapsule({
    required bool activeOnlineStatus,
    required String uid,
    required BuildContext context,
  }) {
    final bgGradient = activeOnlineStatus
        ? const LinearGradient(
            colors: [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Colors.white, Color(0xFFF8FAFC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    return Container(
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: activeOnlineStatus ? const Color(0xFF86EFAC) : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: activeOnlineStatus
                ? const Color(0xFF16A34A).withValues(alpha: 0.12)
                : const Color(0x0A0F172A),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
          child: Row(
            children: [
              // Animated Pulse Radar Ring (isolated from surrounding repaints)
              RepaintBoundary(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (activeOnlineStatus)
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final scale = 1.0 + (_pulseController.value * 0.45);
                          final opacity = (1.0 - _pulseController.value).clamp(0.0, 1.0);
                          return Container(
                            width: 44 * scale,
                            height: 44 * scale,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF34D399).withValues(alpha: opacity * 0.4),
                            ),
                          );
                        },
                      ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: activeOnlineStatus ? const Color(0xFF16A34A) : const Color(0xFFF1F5F9),
                        border: Border.all(
                          color: activeOnlineStatus ? const Color(0xFFA7F3D0) : const Color(0xFFCBD5E1),
                          width: 2.0,
                        ),
                      ),
                      child: Icon(
                        activeOnlineStatus ? Icons.radar_rounded : Icons.nightlight_round,
                        color: activeOnlineStatus ? Colors.white : const Color(0xFF475569),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Status Description
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Column(
                    key: ValueKey(activeOnlineStatus),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              activeOnlineStatus ? 'ON DUTY • LIVE' : 'OFFLINE • PAUSED',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                color: activeOnlineStatus ? const Color(0xFF065F46) : const Color(0xFF0F172A),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeOnlineStatus
                            ? 'Mysuru • 15 km radius • Priority dispatch'
                            : 'Toggle on to receive nearby house jobs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          color: activeOnlineStatus ? const Color(0xFF047857) : const Color(0xFF64748B),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Cupertino Toggle Switch
              CupertinoSwitch(
                value: activeOnlineStatus,
                activeTrackColor: const Color(0xFF16A34A),
                inactiveTrackColor: const Color(0xFFCBD5E1),
                onChanged: (val) async {
                  JugaadHaptics.medium();
                  setState(() {
                    _optimisticOnlineStatus = val;
                  });

                  try {
                    await SupabaseConfig.client.from('workers').update({
                      'is_online': val,
                      'last_online_at': DateTime.now().toUtc().toIso8601String(),
                    }).eq('id', uid);

                    if (mounted) {
                      setState(() {
                        _optimisticOnlineStatus = null;
                      });
                    }
                  } catch (e) {
                    if (context.mounted) {
                      setState(() {
                        _optimisticOnlineStatus = null;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to update status: $e'),
                          backgroundColor: AppColors.danger,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.05, duration: 400.ms);
  }

  /// 2. Verified Partner Identity Card
  Widget _buildPartnerIdentityCard({
    required String name,
    required String phone,
    required String initials,
    required String ratingDisplay,
    required dynamic totalJobsCompleted,
    required bool isVerified,
    required Map<String, dynamic> data,
  }) {
    final facePhotoUrl = (data['face_photo_url'] ?? data['avatar_url'] ?? data['profile_photo'])?.toString();
    final hasFacePhoto = facePhotoUrl != null && facePhotoUrl.startsWith('http');
    final isFaceVerified = data['face_verified'] == true ||
        (data['documents'] is List &&
            (data['documents'] as List).any(
              (d) => d is Map && d['name'] == 'profile_photo' && d['live_verified'] == true,
            ));

    return Container(
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar with dual-ring border
              Container(
                padding: const EdgeInsets.all(3.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF059669), Color(0xFF10B981)],
                  ),
                ),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFECFDF5),
                  backgroundImage: hasFacePhoto
                      ? CachedNetworkImageProvider(facePhotoUrl, maxWidth: 160, maxHeight: 160)
                      : null,
                  child: hasFacePhoto
                      ? null
                      : Text(
                          initials,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF059669),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Name & Certification Tier
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isVerified)
                          Padding(
                            padding: const EdgeInsets.only(left: 6.0),
                            child: RepaintBoundary(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: Lottie.asset(
                                  'assets/lottie/profile_verified.json',
                                  repeat: false,
                                  frameRate: const FrameRate(30),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      phone.isNotEmpty ? '$phone · Verified Partner' : 'Verified Jugaad Partner',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_outlined, size: 12, color: Color(0xFF16A34A)),
                              const SizedBox(width: 4),
                              Text(
                                'Level 2 Certified',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isFaceVerified ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isFaceVerified ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isFaceVerified ? Icons.face_retouching_natural_rounded : Icons.warning_amber_rounded,
                                size: 12,
                                color: isFaceVerified ? const Color(0xFF059669) : const Color(0xFFD97706),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isFaceVerified ? 'Live Face ID' : 'Face KYC Pending',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: isFaceVerified ? const Color(0xFF047857) : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),

          // Micro Stats Pill Row
          Row(
            children: [
              _buildMiniMetric(
                icon: Icons.star_rounded,
                iconColor: const Color(0xFFF59E0B),
                label: 'Rating',
                value: '$ratingDisplay ★',
              ),
              Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
              _buildMiniMetric(
                icon: Icons.check_circle_rounded,
                iconColor: const Color(0xFF10B981),
                label: 'Jobs Done',
                value: '$totalJobsCompleted',
              ),
              Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
              _buildMiniMetric(
                icon: Icons.military_tech_rounded,
                iconColor: const Color(0xFF10B981),
                label: 'Experience',
                value: '${data['experience'] ?? '2+'} yrs',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    JugaadHaptics.selection();
                    final rawSkills = data['skills'];
                    final trade = (rawSkills is List && rawSkills.isNotEmpty)
                        ? rawSkills.first.toString()
                        : (data['trade']?.toString() ?? 'Verified Technician');
                    WorkerGatePassDialog.show(
                      context,
                      workerName: name,
                      trade: trade,
                      avatarUrl: facePhotoUrl,
                      isVerified: isVerified,
                    );
                  },
                  icon: const Icon(Icons.badge_outlined, size: 15),
                  label: const Text('Gate ID Pass'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF065F46),
                    backgroundColor: const Color(0xFFF0FDF4),
                    side: const BorderSide(color: Color(0xFFA7F3D0)),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    textStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    JugaadHaptics.light();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditWorkerProfileScreen(currentData: data),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Edit Profile'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    backgroundColor: const Color(0xFFF8FAFC),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    textStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms, duration: 400.ms).slideY(begin: 0.05, duration: 400.ms);
  }

  Widget _buildMiniMetric({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 4),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Hero FinTech Earnings Card (The Daily Driver Engine)
  Widget _buildHeroEarningsCard({
    required String totalEarnings,
    required BuildContext context,
  }) {
    final double parsedEarnings = double.tryParse(totalEarnings.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    const double dailyTarget = 2500.0;
    final double targetProgress = (parsedEarnings / dailyTarget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFECFDF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Instant Cashout CTA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.account_balance_wallet_rounded, size: 16, color: Color(0xFF059669)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'TODAY\'S EARNINGS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF065F46),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  JugaadHaptics.selection();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const EarningsScreen()),
                  );
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF059669).withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Withdraw',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 13, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Large ₹ Currency Typography
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '₹',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF16A34A),
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                totalEarnings,
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF0F172A),
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Text(
                  'UPI Soundbox 🔊',
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF15803D),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Daily Target Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Target: ₹2,500',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF475569),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${(targetProgress * 100).toInt()}% Achieved',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF15803D),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: targetProgress,
              minHeight: 7,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF16A34A)),
            ),
          ),

          const SizedBox(height: 16),

          // 7-Day Earnings Pulse Mini Bar Chart
          _buildWeeklyEarningsSparkBars(parsedEarnings),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms).slideY(begin: 0.05, duration: 400.ms);
  }

  Widget _buildWeeklyEarningsSparkBars(double todayAmount) {
    final base = todayAmount > 0 ? todayAmount : 1200.0;
    final dayValues = [
      (base * 0.58).round(),
      (base * 0.72).round(),
      (base * 0.64).round(),
      (base * 0.88).round(),
      (base * 0.76).round(),
      (base * 0.94).round(),
      base.round(),
    ];
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'Today'];
    final maxVal = dayValues.reduce((a, b) => a > b ? a : b).clamp(1, 1000000);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD1FAE5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '7-Day Earnings Pulse',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF0F172A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Text(
                  _selectedSparkDay != null
                      ? '${dayLabels[_selectedSparkDay!]}: ₹${dayValues[_selectedSparkDay!]}'
                      : 'Peak ₹$maxVal',
                  key: ValueKey(_selectedSparkDay ?? -1),
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF059669),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              return SizedBox(
                height: 52,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(dayValues.length, (i) {
                    final isToday = i == dayValues.length - 1;
                    final isSelected = _selectedSparkDay == i || (_selectedSparkDay == null && isToday);
                    final ratio = (dayValues[i] / maxVal).clamp(0.18, 1.0);
                    final barHeight = (30.0 * ratio * t).clamp(4.0, 30.0);
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          JugaadHaptics.selection();
                          setState(() => _selectedSparkDay = i);
                        },
                        child: Tooltip(
                          message: '${dayLabels[i]}: ₹${dayValues[i]}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: isSelected ? 14 : 10,
                                height: barHeight,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: isSelected
                                        ? const [Color(0xFF059669), Color(0xFF34D399)]
                                        : const [Color(0xFFA7F3D0), Color(0xFF6EE7B7)],
                                  ),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              dayLabels[i],
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9.5,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                color: isSelected ? const Color(0xFF059669) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// 4. Tactical 2x2 Quick Action Matrix
  Widget _buildQuickActionMatrix(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt_rounded, size: 18, color: Color(0xFF059669)),
            const SizedBox(width: 6),
            Text(
              'QUICK FLEET ACTIONS',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF64748B),
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                title: 'Job Radar',
                subtitle: 'Active dispatches',
                icon: Icons.radar_rounded,
                iconColor: const Color(0xFF059669),
                iconBg: const Color(0xFFECFDF5),
                onTap: () => context.go('/worker/home'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionTile(
                title: 'UPI Wallet',
                subtitle: 'Direct payouts',
                icon: Icons.account_balance_wallet_rounded,
                iconColor: const Color(0xFFD97706),
                iconBg: const Color(0xFFFFFBEB),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EarningsScreen()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                title: 'Job History',
                subtitle: 'Performance logs',
                icon: Icons.work_history_rounded,
                iconColor: const Color(0xFF059669),
                iconBg: const Color(0xFFECFDF5),
                onTap: () => WorkerJobHistoryBottomSheet.show(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionTile(
                title: 'Safety SOS',
                subtitle: '24/7 Police & desk',
                icon: Icons.health_and_safety_rounded,
                iconColor: const Color(0xFFDC2626),
                iconBg: const Color(0xFFFEF2F2),
                onTap: () => WorkerDashboardSheets.showSupportSheet(context),
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn(delay: 250.ms, duration: 400.ms);
  }

  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required VoidCallback onTap,
  }) {
    return _PortalActionTile(
      title: title,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
      iconBg: iconBg,
      onTap: onTap,
    );
  }

  /// 5. Dual-Card Portal Switcher (Matches User Account Design)
  Widget _buildPortalSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 620;

          final headerBlock = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.layers_rounded, color: Color(0xFF16A34A), size: 20),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Portal Selector',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Choose how you want to use Jugaad',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final userPortalCard = InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              JugaadHaptics.selection();
              widget.onSwitchMode();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_rounded, color: Color(0xFF16A34A), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'User Portal',
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF0F172A),
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Book services, track jobs and more',
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF64748B),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

          final workerPortalCard = Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF16A34A),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.engineering_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Worker Portal',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Offer your services and get jobs',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, color: Color(0xFF16A34A), size: 15),
                ),
              ],
            ),
          );

          if (isWide) {
            return Row(
              children: [
                headerBlock,
                const SizedBox(width: 20),
                Expanded(child: userPortalCard),
                const SizedBox(width: 12),
                Expanded(child: workerPortalCard),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              headerBlock,
              const SizedBox(height: 14),
              workerPortalCard,
              const SizedBox(height: 10),
              userPortalCard,
            ],
          );
        },
      ),
    );
  }

  /// 6. Registered Specialities Section
  Widget _buildSpecialitiesSection({
    required List<String> specialities,
    required Color primaryColor,
    required Color primaryLightColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_rounded, color: Color(0xFF059669), size: 16),
              const SizedBox(width: 6),
              Text(
                'REGISTERED TRADE SPECIALITIES',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF64748B),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (specialities.isEmpty)
            Text(
              'No trade specialities registered yet',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF94A3B8),
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: specialities.map((skill) {
                final lower = skill.toLowerCase();
                final IconData skillIcon = lower.contains('electr')
                    ? Icons.bolt_rounded
                    : lower.contains('plumb')
                        ? Icons.water_drop_rounded
                        : lower.contains('ac')
                            ? Icons.ac_unit_rounded
                            : lower.contains('carpent')
                                ? Icons.carpenter_rounded
                                : lower.contains('paint')
                                    ? Icons.format_paint_rounded
                                    : lower.contains('clean')
                                        ? Icons.cleaning_services_rounded
                                        : Icons.build_rounded;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFA7F3D0), width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(skillIcon, color: const Color(0xFF059669), size: 14),
                      const SizedBox(width: 6),
                      Text(
                        skill,
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF065F46),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  /// 7. Grouped Settings & Operational List
  Widget _buildGroupedMenu({
    required BuildContext context,
    required Map<String, dynamic> data,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          _buildMenuListItem(
            icon: Icons.person_outline_rounded,
            label: 'Account Settings',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AccountSettingsScreen(currentData: data)),
            ),
          ),
          _buildMenuListItem(
            icon: Icons.account_balance_rounded,
            label: 'Linked Bank Account',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BankAccountScreen(currentData: data)),
            ),
          ),
          _buildMenuListItem(
            icon: Icons.payment_outlined,
            label: 'Payment Methods',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PaymentMethodsScreen(currentData: data)),
            ),
          ),
          _buildMenuListItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Payout Preferences',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PayoutSettingsScreen(currentData: data)),
            ),
          ),
          _buildMenuListItem(
            icon: Icons.translate_rounded,
            label: '${ref.watch(translationsProvider).languageLabel}  •  ${ref.watch(translationsProvider).language.label}',
            onTap: () => LanguageSelectorSheet.show(context),
          ),
          _buildMenuListItem(
            icon: Icons.notifications_none_rounded,
            label: 'Notifications & Alerts',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NotificationSettingsScreen(currentData: data)),
            ),
          ),
          _buildMenuListItem(
            icon: Icons.help_outline_rounded,
            label: 'Help & Support Desk',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
            ),
          ),
          _buildMenuListItem(
            icon: Icons.shield_outlined,
            label: 'Privacy, Terms & Grievance',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LegalPolicyScreen()),
            ),
          ),
          InkWell(
            onTap: () async {
              JugaadHaptics.medium();
              await AuthService().signOut();
            },
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEF2F2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 18),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Logout from Worker Session',
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFFDC2626),
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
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

  Widget _buildMenuListItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return _PortalMenuListItem(icon: icon, label: label, onTap: onTap);
  }

  Widget _buildSkeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            height: 140,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            height: 110,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortalActionTile extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _PortalActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  @override
  State<_PortalActionTile> createState() => _PortalActionTileState();
}

class _PortalActionTileState extends State<_PortalActionTile> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _isPressed ? 0.96 : (_isHovered ? 1.015 : 1.0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapCancel: () => setState(() => _isPressed = false),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTap: () {
          JugaadHaptics.selection();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _isHovered ? const Color(0xFFF8FAFC) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _isHovered ? widget.iconColor.withValues(alpha: 0.45) : const Color(0xFFE2E8F0),
                width: _isHovered ? 1.4 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: _isHovered ? 0.08 : 0.03),
                  blurRadius: _isHovered ? 14 : 10,
                  offset: Offset(0, _isHovered ? 5 : 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(widget.icon, color: widget.iconColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: _isHovered ? widget.iconColor : const Color(0xFFCBD5E1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PortalMenuListItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PortalMenuListItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<_PortalMenuListItem> createState() => _PortalMenuListItemState();
}

class _PortalMenuListItemState extends State<_PortalMenuListItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: () {
          JugaadHaptics.light();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: _isHovered ? const Color(0xFFF8FAFC) : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: _isHovered ? const Color(0xFFE2E8F0) : const Color(0xFFF1F5F9),
                width: 1.0,
              ),
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: _isHovered ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.icon,
                  color: _isHovered ? const Color(0xFF059669) : const Color(0xFF475569),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: _isHovered ? const Color(0xFF059669) : const Color(0xFF94A3B8),
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
