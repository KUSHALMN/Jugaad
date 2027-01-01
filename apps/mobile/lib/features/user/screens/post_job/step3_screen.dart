import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:dio/dio.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';

import '../../../../core/theme/user_app_theme.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/services/device_context_service.dart';
import '../../../../core/services/video_diagnosis_session.dart';
import '../../../../core/config/services_list.dart';
import '../../../../core/providers/services_provider.dart';
import '../../../../core/widgets/jugaad_step_header.dart';
import '../../../shared/widgets/celebration_overlay.dart';
import 'booking_summary_card.dart';
import 'post_job_state.dart';

class PostJobStep3Screen extends ConsumerStatefulWidget {
  const PostJobStep3Screen({super.key});

  @override
  ConsumerState<PostJobStep3Screen> createState() => _PostJobStep3ScreenState();
}

class _PostJobStep3ScreenState extends ConsumerState<PostJobStep3Screen> {
  bool _isPosting = false;
  String? _selectedArrivalNote;
  bool _showSearchOverlay = false;

  String _formatScheduledAt(DateTime? dt) {
    if (dt == null) return '—';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]}, $hour:$min $period';
  }

  Future<void> _postJob() async {
    final jobState = ref.read(postJobProvider);

    if (jobState.lat == 0.0 && jobState.lng == 0.0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.location_off, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Location is required. Please enable GPS and go back to refresh.',
                    style: UserAppTheme.body(color: Colors.white, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: UserAppTheme.urgentRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
      return;
    }

    if (jobState.description.trim().length < 10) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Issue description must be at least 10 characters.',
                    style: UserAppTheme.body(color: Colors.white, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: UserAppTheme.urgentRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
      return;
    }

    // Show the searching animation overlay IMMEDIATELY
    setState(() {
      _isPosting = true;
      _showSearchOverlay = true;
    });
    debugPrint('[POST_JOB] Posting job to API...');

    try {
      final cleanSkill = jobState.skill.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
      final normalizedSkill = (cleanSkill == 'home_repairs') ? 'home_repair' : cleanSkill;

      final combinedDescription = _selectedArrivalNote != null
          ? '${jobState.description.trim()} [Arrival Note: $_selectedArrivalNote]'
          : jobState.description;

      final videoSession = VideoDiagnosisSession.instance;
      final res = await ApiService().createJob({
        'skill': normalizedSkill,
        'description': combinedDescription,
        'lat': jobState.lat,
        'lng': jobState.lng,
        'urgency': jobState.urgency,
        'scheduled_at': jobState.scheduledAt?.toIso8601String(),
        'job_type': jobState.jobType,
        'service_fee_type': jobState.serviceFeeType,
        'surcharge_amount': jobState.surchargeAmount,
        'is_emergency': jobState.jobType == 'emergency',
        'emergency_surcharge': jobState.jobType == 'emergency' ? (jobState.surchargeAmount > 0 ? jobState.surchargeAmount : 150.0) : 0.0,
        if (videoSession.hasClip) 'diagnosis_video_url': videoSession.activeVideoUrl,
      });
      final jobId = res['job_id'] ?? res['id'];
      if (jobId == null || jobId.toString().isEmpty) {
        throw Exception('Backend did not return job_id');
      }

      debugPrint('[POST_JOB] Job created: job_id=$jobId');
      DeviceContextService.instance.recordBookedSkill(normalizedSkill);
      DeviceContextService.instance.clearOfflineBookingDraft();
      videoSession.clear();
      ref.read(postJobProvider.notifier).reset();

      if (mounted) {
        await CelebrationOverlay.show(
          context,
          title: 'Booking Confirmed! 🚀',
          subtitle: 'Connecting with verified Mysuru & Bengaluru technicians...',
          autoDismissDuration: const Duration(milliseconds: 1800),
        );
        if (mounted) {
          context.go('/user/matching?job_id=$jobId');
        }
      }
    } catch (e) {
      if (DeviceContextService.instance.isOffline ||
          (e is DioException &&
              (e.type == DioExceptionType.connectionError ||
                  e.type == DioExceptionType.connectionTimeout))) {
        await DeviceContextService.instance.saveOfflineBookingDraft({
          'skill': jobState.skill,
          'description': jobState.description,
          'urgency': jobState.urgency,
          'job_type': jobState.jobType,
        });
      }
      if (e is DioException) {
        final respData = e.response?.data;
        final errMsg = respData is Map && respData.containsKey('detail') 
            ? respData['detail'] 
            : e.message;
        debugPrint('[POST_JOB] DioError during job post: Type=${e.type} | Message=$errMsg | Data=$respData');
      } else {
        debugPrint('[POST_JOB] Exception during job post: $e');
      }
      
      if (mounted) {
        setState(() {
          _isPosting = false;
          _showSearchOverlay = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _parseApiError(e),
                    style: UserAppTheme.body(color: Colors.white, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: UserAppTheme.urgentRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  String _parseApiError(dynamic error) {
    try {
      if (error is DioException && error.response?.data != null) {
        final data = error.response!.data;
        if (data is Map && data.containsKey('detail')) {
          final detail = data['detail'];
          if (detail is String) return detail;
          if (detail is List) {
            return detail.map((e) {
              if (e is Map && e.containsKey('msg')) {
                return e['msg'].toString().replaceFirst('Value error, ', '');
              }
              return e.toString();
            }).join('\n');
          }
        }
      }
    } catch (_) {
      // Fall through to default
    }
    return "Couldn't post job. Please try again.";
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(translationsProvider);
    final jobState = ref.watch(postJobProvider);
    final isScheduled = jobState.urgency == 'scheduled';
    final servicesAsync = ref.watch(servicesProvider);
    final service = servicesAsync.maybeWhen(
      data: (list) => list.firstWhere(
        (s) => s.title.toLowerCase() == jobState.skill.toLowerCase() || s.id == jobState.skill.toLowerCase().replaceAll(' ', '_'),
        orElse: () => kAllServices.firstWhere(
          (s) => s.title.toLowerCase() == jobState.skill.toLowerCase(),
          orElse: () => kAllServices.first,
        ),
      ),
      orElse: () => kAllServices.firstWhere(
        (s) => s.title.toLowerCase() == jobState.skill.toLowerCase(),
        orElse: () => kAllServices.first,
      ),
    );
    final priceMinStr = service.priceMin.toStringAsFixed(0);
    final priceMaxStr = service.priceMax.toStringAsFixed(0);

    final bool isLocationEmpty = jobState.lat == 0.0 && jobState.lng == 0.0;
    final isEmergency = jobState.jobType == 'emergency';
    final btnText = isScheduled
        ? 'Schedule Booking'
        : (isEmergency ? '🚨 Broadcast Flash Radar SOS' : tr.findWorkersNow);

    final bool isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          Column(
        children: [
          JugaadStepHeader(
            title: tr.confirmYourJob,
            currentStep: 4,
            totalSteps: 4,
            onBack: () => context.pop(),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                  // 🚨 60-Second Flash Radar Broadcast for Home Emergencies Toggle Card
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isEmergency ? null : Colors.white,
                      gradient: isEmergency
                          ? const LinearGradient(
                              colors: [Color(0xFFFEF2F2), Color(0xFFFFF1F2)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isEmergency ? const Color(0xFFEF4444) : UserAppTheme.divider,
                        width: isEmergency ? 1.5 : 1.0,
                      ),
                      boxShadow: [
                        if (isEmergency)
                          BoxShadow(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ...UserAppTheme.cardShadow,
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isEmergency ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.emergency_rounded,
                                color: isEmergency ? const Color(0xFFDC2626) : const Color(0xFF64748B),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Emergency SOS Dispatch',
                                        style: UserAppTheme.heading(
                                          size: 14,
                                          weight: FontWeight.bold,
                                          color: isEmergency ? const Color(0xFF991B1B) : UserAppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isEmergency ? const Color(0xFFDC2626) : const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '15-MIN',
                                          style: UserAppTheme.label(
                                            size: 9,
                                            weight: FontWeight.w800,
                                            color: isEmergency ? Colors.white : const Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Burst pipes, main fuse sparks, lockouts',
                                    style: UserAppTheme.body(size: 11, color: UserAppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: isEmergency,
                              activeTrackColor: const Color(0xFFDC2626),
                              onChanged: (val) {
                                HapticFeedback.mediumImpact();
                                ref.read(postJobProvider.notifier).setEmergency(val);
                              },
                            ),
                          ],
                        ),
                        if (isEmergency) ...[
                          const SizedBox(height: 12),
                          const Divider(color: Color(0xFFFECACA), height: 1),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(Icons.radar_rounded, size: 14, color: Color(0xFFDC2626)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Triggers 5 km geo-fenced siren broadcast to all online certified pros (+₹150 hazard allowance included).',
                                  style: UserAppTheme.body(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: const Color(0xFFB91C1C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              '💥 Burst Pipe Flooding',
                              '⚡ Main Fuse Sparking',
                              '🔒 Night Door Lockout',
                              '♨️ Gas Leak / Geyser',
                            ].map((tag) {
                              return InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  ref.read(postJobProvider.notifier).setDescription('Urgent Emergency: $tag. Requires immediate assistance.');
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFFCA5A5)),
                                  ),
                                  child: Text(
                                    tag,
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ).animate().fadeIn(duration: 300.ms),

                  // --- ORDER SUMMARY CARD Title
                  Row(
                    children: [
                      const Icon(Icons.receipt_long_rounded, color: UserAppTheme.primaryColor, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Order Summary',
                        style: UserAppTheme.body(
                          size: 16,
                          weight: FontWeight.bold,
                          color: UserAppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ).animate().fadeIn(duration: 350.ms),
                  const SizedBox(height: 12),

                  // --- ORDER SUMMARY CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: UserAppTheme.cardShadow,
                      border: Border.all(color: UserAppTheme.divider, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        _buildSummaryRow(
                          icon: Icons.build_circle_outlined,
                          iconColor: UserAppTheme.primaryColor,
                          label: tr.serviceRequired,
                          valueWidget: Text(
                            tr.translateCategory(jobState.skill),
                            style: UserAppTheme.body(
                              size: 15,
                              weight: FontWeight.bold,
                              color: UserAppTheme.textPrimary,
                            ),
                          ),
                        ),
                        _buildSummaryRow(
                          icon: isScheduled ? Icons.calendar_today_outlined : Icons.flash_on_rounded,
                          iconColor: UserAppTheme.skyAccent,
                          label: 'Timing Mode',
                          valueWidget: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isScheduled ? 'Scheduled Session' : 'Instant Match (Now)',
                                style: UserAppTheme.body(
                                  size: 15,
                                  weight: FontWeight.bold,
                                  color: UserAppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isScheduled ? _formatScheduledAt(jobState.scheduledAt) : 'Finds closest worker immediately',
                                style: UserAppTheme.body(
                                  size: 12,
                                  color: UserAppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildSummaryRow(
                          icon: Icons.location_on_outlined,
                          iconColor: UserAppTheme.primaryColor,
                          label: 'Location',
                          valueWidget: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isLocationEmpty) ...[
                                const SizedBox(height: 4),
                                // --- LOCATION ERROR STATE
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: UserAppTheme.urgentRed.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: UserAppTheme.urgentRed.withValues(alpha: 0.15)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warning_amber_rounded, color: UserAppTheme.urgentRed, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Location required",
                                              style: UserAppTheme.body(
                                                color: UserAppTheme.urgentRed,
                                                weight: FontWeight.bold,
                                                size: 13,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              "Enable GPS to continue",
                                              style: UserAppTheme.label(
                                                color: UserAppTheme.textSecondary,
                                                size: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => context.pop(), // Goes back to Step 2
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          "Enable GPS",
                                          style: UserAppTheme.body(
                                            color: UserAppTheme.primaryColor,
                                            size: 12,
                                            weight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        formatReadableLocality(jobState.address),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF0F172A),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        onTap: () => context.pop(),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            'Change',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        _buildSummaryRow(
                          icon: Icons.currency_rupee_rounded,
                          iconColor: UserAppTheme.successGreen,
                          label: tr.estimatedCost,
                          valueWidget: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₹$priceMinStr – ₹$priceMaxStr',
                                style: UserAppTheme.body(
                                  size: 15,
                                  weight: FontWeight.bold,
                                  color: UserAppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pay after service is completed',
                                style: UserAppTheme.body(
                                  size: 12,
                                  color: UserAppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          showDivider: isEmergency,
                        ),
                        if (isEmergency)
                          _buildSummaryRow(
                            icon: Icons.emergency_rounded,
                            iconColor: const Color(0xFFDC2626),
                            label: 'Emergency Hazard Allowance',
                            valueWidget: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '+₹150',
                                  style: UserAppTheme.body(
                                    size: 15,
                                    weight: FontWeight.bold,
                                    color: const Color(0xFFDC2626),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Guaranteed 15-min emergency pro arrival',
                                  style: UserAppTheme.body(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: const Color(0xFFB91C1C),
                                  ),
                                ),
                              ],
                            ),
                            showDivider: false,
                          ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 100.ms, duration: 400.ms).slideY(begin: 0.05),
                  const SizedBox(height: 24),

                  // --- ISSUE DETAILS CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: UserAppTheme.cardShadow,
                      border: Border.all(color: UserAppTheme.divider, width: 1.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Issue Details",
                          style: UserAppTheme.body(
                            size: 16,
                            weight: FontWeight.bold,
                            color: UserAppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          jobState.description.trim().isNotEmpty
                              ? jobState.description
                              : "No description added",
                          style: UserAppTheme.body(
                            size: 14,
                            color: jobState.description.trim().isNotEmpty
                                ? UserAppTheme.textPrimary
                                : UserAppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 150.ms, duration: 400.ms).slideY(begin: 0.05),
                  const SizedBox(height: 20),

                  // Scheduled note / disclaimer
                  if (isScheduled)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: UserAppTheme.primaryColor.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: UserAppTheme.primaryColor.withValues(alpha: 0.1)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: UserAppTheme.primaryColor, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'We will assign and notify you of the worker details exactly 2 hours before your scheduled time slot.',
                              style: UserAppTheme.body(
                                size: 11,
                                color: UserAppTheme.textPrimary,
                                weight: FontWeight.bold,
                              ).copyWith(height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                          ],
                        ),
                      ),
                      if (isWide) ...[
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 2,
                          child: BookingSummaryCard(
                            skill: jobState.skill,
                            address: jobState.address,
                            priceMin: service.priceMin,
                            priceMax: service.priceMax,
                            isEmergency: isEmergency,
                            onChangeLocation: () => context.pop(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // --- Pinned Bottom Action Button
          Container(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1-Tap Arrival Instructions + Free-Cancel Guarantee
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...['Call on arrival', 'Check at gate', 'Ring bell'].map((note) {
                          final active = _selectedArrivalNote == note;
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedArrivalNote = active ? null : note);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: active ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: active ? const Color(0xFF059669) : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Text(
                                  active ? '✓ $note' : note,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: active ? const Color(0xFF047857) : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.verified_user_rounded, size: 13, color: Color(0xFF059669)),
                            SizedBox(width: 4),
                            Text(
                              'Free cancellation before technician arrives',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF059669),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isEmergency ? 'Estimate (+₹150 SOS)' : tr.estimatedCost,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              '₹${service.priceMin.toInt() + (isEmergency ? 150 : 0)} – ₹${service.priceMax.toInt() + (isEmergency ? 150 : 0)}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: ConfirmScaleButton(
                            onPressed: isLocationEmpty ? null : _postJob,
                            text: btnText,
                            disabled: isLocationEmpty,
                            loading: _isPosting,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ).animate().fadeIn(delay: 250.ms),
        ],
      ),

          // ─── FULL-SCREEN SEARCHING ANIMATION OVERLAY ───
          if (_showSearchOverlay)
            Positioned.fill(
              child: _SearchingOverlay(
                serviceType: jobState.skill,
                isEmergency: isEmergency,
                onCancel: () {
                  setState(() {
                    _showSearchOverlay = false;
                    _isPosting = false;
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required Widget valueWidget,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: UserAppTheme.label(
                      size: 12,
                      color: UserAppTheme.textSecondary,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  valueWidget,
                ],
              ),
            ),
          ],
        ),
        if (showDivider) ...[
          const SizedBox(height: 12),
          const Divider(height: 1, color: UserAppTheme.divider, thickness: 1),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

// --- HELPER WIDGETS
class ConfirmScaleButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String text;
  final bool disabled;
  final bool loading;

  const ConfirmScaleButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.disabled = false,
    this.loading = false,
  });

  @override
  State<ConfirmScaleButton> createState() => _ConfirmScaleButtonState();
}

class _ConfirmScaleButtonState extends State<ConfirmScaleButton> with SingleTickerProviderStateMixin {
  double _scale = 1.0;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isReallyDisabled = widget.disabled || widget.onPressed == null || widget.loading;
    return MouseRegion(
      cursor: isReallyDisabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
      onTapDown: isReallyDisabled ? null : (_) => setState(() => _scale = 0.97),
      onTapUp: isReallyDisabled ? null : (_) => setState(() => _scale = 1.0),
      onTapCancel: isReallyDisabled ? null : () => setState(() => _scale = 1.0),
      onTap: isReallyDisabled ? null : () {
        HapticFeedback.mediumImpact();
        widget.onPressed!();
      },
      child: Tooltip(
        message: widget.disabled ? "Enable GPS first" : "",
        child: AnimatedScale(
          scale: _scale,
          duration: const Duration(milliseconds: 100),
          child: Container(
            height: UserAppTheme.buttonHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isReallyDisabled ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A),
              borderRadius: UserAppTheme.buttonBorderRadius,
              boxShadow: isReallyDisabled
                  ? []
                  : const [
                      BoxShadow(
                        color: Color(0x260F172A),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      )
                    ],
            ),
            alignment: Alignment.center,
            child: widget.loading
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Finding workers...",
                        style: UserAppTheme.body(
                          color: Colors.white,
                          weight: FontWeight.bold,
                          size: 16,
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.text,
                        style: UserAppTheme.body(
                          color: isReallyDisabled ? UserAppTheme.textSecondary : Colors.white,
                          weight: FontWeight.bold,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 1.0 + _pulseController.value * 0.15,
                            child: Icon(
                              Icons.bolt_rounded,
                              color: isReallyDisabled ? UserAppTheme.textSecondary : Colors.white,
                              size: 18,
                            ),
                          );
                        },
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

// ─── FULL-SCREEN SEARCHING ANIMATION OVERLAY ────────────────────────
class _SearchingOverlay extends StatefulWidget {
  final String serviceType;
  final bool isEmergency;
  final VoidCallback onCancel;

  const _SearchingOverlay({
    required this.serviceType,
    this.isEmergency = false,
    required this.onCancel,
  });

  @override
  State<_SearchingOverlay> createState() => _SearchingOverlayState();
}

class _SearchingOverlayState extends State<_SearchingOverlay>
    with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _fadeInController;
  late AnimationController _iconPulseController;
  late AnimationController _glowController;

  // Typewriter
  late List<String> _statuses;
  int _currentIndex = 0;
  String _displayText = '';
  Timer? _cycleTimer;
  Timer? _typewriterTimer;
  int _dotCount = 0;
  Timer? _dotTimer;
  int _countdownSeconds = 60;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();

    _radarController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.isEmergency ? 1200 : 2000),
    )..repeat();

    _fadeInController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _iconPulseController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.isEmergency ? 600 : 1200),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.isEmergency ? 1000 : 2000),
    )..repeat(reverse: true);

    if (widget.isEmergency) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          if (_countdownSeconds > 1) {
            _countdownSeconds--;
          }
        });
      });
    }

    _initStatuses();
    _startCycle();
    _startDotAnimation();
  }

  void _initStatuses() {
    final displayService = widget.serviceType
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) =>
            word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1)}' : '')
        .join(' ');

    if (widget.isEmergency) {
      _statuses = [
        '🚨 Flash Radar: Siren broadcast to pros within 5 km',
        '⚡ ₹150 Emergency Hazard Allowance attached',
        '🛰️ Geo-fenced high-priority siren active',
        '⏱️ Routing nearest pro via Google Maps (15-min arrival)',
      ];
    } else {
      _statuses = [
        'Scanning nearby coordinates',
        'Locating active ${displayService}s',
        'Checking live availability',
        'Optimizing nearest routes',
        'Matching best worker for you',
      ];
    }
  }

  void _startDotAnimation() {
    _dotTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) {
        setState(() => _dotCount = (_dotCount + 1) % 4);
      }
    });
  }

  void _startCycle() {
    _typewriterEffect();
    _cycleTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        setState(() {
          _currentIndex = (_currentIndex + 1) % _statuses.length;
        });
        _typewriterEffect();
      }
    });
  }

  void _typewriterEffect() {
    _typewriterTimer?.cancel();
    final fullText = _statuses[_currentIndex];
    int charIndex = 0;
    _displayText = '';
    _typewriterTimer =
        Timer.periodic(const Duration(milliseconds: 25), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (charIndex < fullText.length) {
        setState(() {
          _displayText += fullText[charIndex];
        });
        charIndex++;
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _radarController.dispose();
    _fadeInController.dispose();
    _iconPulseController.dispose();
    _glowController.dispose();
    _cycleTimer?.cancel();
    _typewriterTimer?.cancel();
    _dotTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  IconData _getServiceIcon(String service) {
    final s = service.toLowerCase().replaceAll('_', ' ');
    if (s.contains('electrician') || s.contains('power') || s.contains('circuit')) {
      return Icons.bolt_rounded;
    } else if (s.contains('plumb') || s.contains('water') || s.contains('leak') || s.contains('drain') || s.contains('toilet')) {
      return Icons.plumbing_rounded;
    } else if (s.contains('laptop')) {
      return Icons.laptop_chromebook_rounded;
    } else if (s.contains('phone')) {
      return Icons.phone_android_rounded;
    } else if (s.contains('carpenter')) {
      return Icons.handyman_rounded;
    } else if (s.contains('painter')) {
      return Icons.format_paint_rounded;
    } else if (s.contains('ac') || s.contains('air conditioning')) {
      return Icons.ac_unit_rounded;
    } else if (s.contains('cleaning')) {
      return Icons.cleaning_services_rounded;
    } else if (s.contains('lock') || s.contains('key')) {
      return Icons.vpn_key_rounded;
    } else {
      return Icons.person_search_rounded;
    }
  }

  Widget _buildRadarRing(double delayFraction) {
    return AnimatedBuilder(
      animation: _radarController,
      builder: (context, child) {
        double t = (_radarController.value - delayFraction) % 1.0;
        double scale = 1.0 + (t * 1.8);
        double opacity = (1.0 - t) * 0.5;

        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.isEmergency ? const Color(0xFFEF4444) : UserAppTheme.skyAccent,
                  width: 2.0,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dots = '.' * _dotCount;
    final paddedDots = dots.padRight(3);

    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _fadeInController,
        curve: Curves.easeOut,
      ),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.1),
            colors: widget.isEmergency
                ? const [
                    Color(0xFF7F1D1D), // Crimson emergency center
                    Color(0xFF0F172A), // Dark slate edge
                  ]
                : const [
                    Color(0xFF1E3A8A), // Deep blue center
                    Color(0xFF0F172A), // Dark slate edge
                  ],
            radius: 1.5,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // Top bar
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.isEmergency
                                          ? '🚨 60s Flash Radar SOS (${_countdownSeconds}s)'
                                          : '🔍 Finding Helpers...',
                                      style: UserAppTheme.heading(
                                        size: 18,
                                        weight: FontWeight.bold,
                                        color: widget.isEmergency ? const Color(0xFFFCA5A5) : Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.isEmergency
                                          ? 'Broadcasting 5 km siren to certified pros'
                                          : 'Connecting to nearby experts',
                                      style: UserAppTheme.body(
                                        size: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: widget.onCancel,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: widget.isEmergency ? const Color(0xFFFCA5A5) : Colors.white30,
                                    width: 1.0,
                                  ),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'Cancel',
                                  style: UserAppTheme.label(
                                    size: 12,
                                    color: Colors.white,
                                    weight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(flex: 2),

                        // Pulsing Radar
                        SizedBox(
                          width: 280,
                          height: 280,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Outer glow
                              AnimatedBuilder(
                                animation: _glowController,
                                builder: (context, _) {
                                  return Container(
                                    width: 180,
                                    height: 180,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: (widget.isEmergency ? const Color(0xFFEF4444) : UserAppTheme.skyAccent)
                                              .withValues(alpha: 0.12 + _glowController.value * 0.1),
                                          blurRadius: 60,
                                          spreadRadius: 30,
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              // Radar rings
                              _buildRadarRing(0),
                              _buildRadarRing(0.25),
                              _buildRadarRing(0.50),
                              _buildRadarRing(0.75),
                              // Center icon
                              AnimatedBuilder(
                                animation: _iconPulseController,
                                builder: (context, _) {
                                  final scale =
                                      1.0 + _iconPulseController.value * 0.12;
                                  return Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: widget.isEmergency
                                              ? const [
                                                  Color(0xFFDC2626),
                                                  Color(0xFFEF4444),
                                                ]
                                              : const [
                                                  UserAppTheme.primaryColor,
                                                  UserAppTheme.skyAccent,
                                                ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: (widget.isEmergency
                                                    ? const Color(0xFFDC2626)
                                                    : UserAppTheme.primaryColor)
                                                .withValues(alpha: 0.5),
                                            blurRadius: 24,
                                            spreadRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        widget.isEmergency
                                            ? Icons.emergency_rounded
                                            : _getServiceIcon(widget.serviceType),
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Typewriter status text
                        Container(
                          height: 28,
                          alignment: Alignment.center,
                          child: Text(
                            '$_displayText$paddedDots',
                            style: UserAppTheme.body(
                              size: 16,
                              color: Colors.white,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Subtle shimmer bar
                        Container(
                          width: 200,
                          height: 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                          child: AnimatedBuilder(
                            animation: _radarController,
                            builder: (context, _) {
                              return FractionallySizedBox(
                                widthFactor: 0.4,
                                alignment: Alignment(
                                  -1.0 + _radarController.value * 2.0,
                                  0,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(2),
                                    gradient: LinearGradient(
                                      colors: widget.isEmergency
                                          ? const [
                                              Colors.transparent,
                                              Color(0xFFEF4444),
                                              Colors.transparent,
                                            ]
                                          : [
                                              Colors.transparent,
                                              UserAppTheme.skyAccent.withValues(alpha: 0.8),
                                              Colors.transparent,
                                            ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        const Spacer(flex: 3),

                        // Bottom text
                        Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: Text(
                            widget.isEmergency
                                ? 'Guaranteed 15-minute arrival • Siren broadcast to nearby certified pros'
                                : 'This may take a few seconds',
                            style: UserAppTheme.body(
                              size: 12,
                              color: widget.isEmergency ? const Color(0xFFFCA5A5) : Colors.white38,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
