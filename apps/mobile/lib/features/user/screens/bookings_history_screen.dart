import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:jugaad_mvp/core/config/supabase_config.dart';
import 'package:shimmer/shimmer.dart';
import 'package:jugaad_mvp/core/theme/app_colors.dart';
import 'package:jugaad_mvp/core/theme/app_text_styles.dart';
import 'package:jugaad_mvp/shared/widgets/jugaad_card.dart';
import 'package:jugaad_mvp/shared/widgets/status_badge.dart';

class BookingsHistoryScreen extends StatelessWidget {
  const BookingsHistoryScreen({super.key});

  // BUG FIX
  Widget _buildSkeleton() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFF1F5F9),
      highlightColor: Colors.white,
      child: Column(
        children: List.generate(
          4,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE2E8F0),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 130,
                          height: 14,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 100,
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 60,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 72,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(14),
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

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    if (timestamp is String) {
      final date = DateTime.tryParse(timestamp)?.toLocal();
      if (date == null) return 'N/A';
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    }
    return 'N/A';
  }

  BadgeStatus _getBadgeStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return BadgeStatus.pending;
      case 'confirmed':
      case 'active':
      case 'searching':
        return BadgeStatus.active;
      case 'in_progress':
        return BadgeStatus.inProgress;
      case 'completed':
        return BadgeStatus.completed;
      case 'cancelled':
        return BadgeStatus.cancelled;
      case 'assigned':
        return BadgeStatus.assigned;
      default:
        return BadgeStatus.pending;
    }
  }

  String _safeUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  Stream<List<Map<String, dynamic>>> _safeJobsStream(String uid) {
    try {
      if (uid.isEmpty) return Stream.value([]);
      return SupabaseConfig.client
          .from('jobs')
          .stream(primaryKey: ['id'])
          .eq('employer_id', uid);
    } catch (_) {
      return Stream.value([]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _safeUid();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go('/user/home');
            }
          },
        ),
        title: Text(
          'Booking History',
          style: AppTextStyles.heading3(color: AppColors.textPrimary),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _safeJobsStream(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading booking history: ${snapshot.error}',
                style: AppTextStyles.bodyMedium(color: AppColors.textPrimary),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            // BUG FIX
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildSkeleton(),
            );
          }

          final docs = snapshot.data ?? [];
          final sortedDocs = List<Map<String, dynamic>>.from(docs)
            ..sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));

          if (sortedDocs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_outline_rounded, color: AppColors.textSecondary.withValues(alpha: 0.3), size: 64),
                  const SizedBox(height: 16),
                  Text(
                    'No bookings found',
                    style: AppTextStyles.bodyLarge(color: AppColors.textSecondary, weight: FontWeight.bold),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            cacheExtent: 600,
            addAutomaticKeepAlives: false,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            itemCount: sortedDocs.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildSpendingDonutCard(sortedDocs)
                    .animate()
                    .fadeIn(duration: 320.ms)
                    .slideY(begin: 0.05, end: 0);
              }
              final b = sortedDocs[index - 1];
              final service = b['skill_required'] as String? ?? 'Service';
              final status = b['status'] as String? ?? 'pending';
              final workerName = (b['worker_name'] as String? ?? '').trim();
              final dateStr = _formatDate(b['scheduled_at']);
              final amount = (b['amount'] as num? ?? 0.0).toDouble();
              final isCompleted = status.toLowerCase() == 'completed';
              final rebookLabel = workerName.isNotEmpty
                  ? 'Rebook ${workerName.split(' ').first} →'
                  : 'Rebook →';

              return Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                child: JugaadCard(
                  borderRadius: 16.0,
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service,
                              style: AppTextStyles.bodyLarge(color: AppColors.textPrimary, weight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Scheduled: $dateStr',
                              style: AppTextStyles.bodySmall(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '₹${amount.toStringAsFixed(0)}',
                              style: AppTextStyles.bodyMedium(color: AppColors.kUserPrimary, weight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusBadge(
                            status: _getBadgeStatus(status),
                          ),
                          if (isCompleted) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFBBF7D0)),
                              ),
                              child: Text(
                                '30d Warranty',
                                style: AppTextStyles.bodySmall(
                                  color: const Color(0xFF047857),
                                  weight: FontWeight.w700,
                                ).copyWith(fontSize: 10),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Tooltip(
                              message: workerName.isNotEmpty
                                  ? 'Priority 1-tap rebook with $workerName (0% extra surge)'
                                  : '1-tap rebook this service',
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: InkWell(
                                  onTap: () {
                                    final workerQuery = workerName.isNotEmpty
                                        ? '&preferredWorker=${Uri.encodeComponent(workerName)}'
                                        : '';
                                    context.push(
                                      '/user/worker-search?service=${Uri.encodeComponent(service)}$workerQuery',
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: const Color(0xFFA7F3D0)),
                                    ),
                                    child: Text(
                                      rebookLabel,
                                      style: AppTextStyles.bodySmall(
                                        color: AppColors.kUserPrimary,
                                        weight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ).animate(delay: ((index - 1).clamp(0, 8) * 45).ms).fadeIn(duration: 280.ms).slideY(begin: 0.08, end: 0);
            },
          );
        },
      ),
    );
  }

  Widget _buildSpendingDonutCard(List<Map<String, dynamic>> bookings) {
    double totalSpend = 0;
    int electricalCount = 0;
    int plumbingCount = 0;
    int acCount = 0;
    int otherCount = 0;

    for (final b in bookings) {
      totalSpend += (b['amount'] as num? ?? 0).toDouble();
      final s = (b['skill_required'] as String? ?? '').toLowerCase();
      if (s.contains('electr') || s.contains('fan') || s.contains('mcb')) {
        electricalCount++;
      } else if (s.contains('plumb') || s.contains('pipe') || s.contains('tap') || s.contains('water')) {
        plumbingCount++;
      } else if (s.contains('ac') || s.contains('geyser') || s.contains('appli')) {
        acCount++;
      } else {
        otherCount++;
      }
    }

    final segments = <_DonutSegment>[
      if (electricalCount > 0) _DonutSegment('Electrical', electricalCount.toDouble(), const Color(0xFF059669)),
      if (plumbingCount > 0) _DonutSegment('Plumbing', plumbingCount.toDouble(), const Color(0xFF2563EB)),
      if (acCount > 0) _DonutSegment('AC / Appliances', acCount.toDouble(), const Color(0xFFF59E0B)),
      if (otherCount > 0) _DonutSegment('General', otherCount.toDouble(), const Color(0xFF8B5CF6)),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Tooltip(
            message: 'Spending breakdown by service category',
            child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => SizedBox(
              width: 78,
              height: 78,
              child: CustomPaint(
                painter: _CategoryDonutPainter(
                  segments: segments,
                  progress: progress,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${bookings.length}',
                        style: AppTextStyles.heading3(color: AppColors.textPrimary),
                      ),
                      Text(
                        'Jobs',
                        style: AppTextStyles.bodySmall(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Spend: ₹${totalSpend.toStringAsFixed(0)}',
                  style: AppTextStyles.bodyLarge(color: AppColors.textPrimary, weight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: segments
                      .map(
                        (seg) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(color: seg.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${seg.label} (${seg.value.toInt()})',
                              style: AppTextStyles.bodySmall(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutSegment {
  final String label;
  final double value;
  final Color color;
  const _DonutSegment(this.label, this.value, this.color);
}

class _CategoryDonutPainter extends CustomPainter {
  final List<_DonutSegment> segments;
  final double progress;

  _CategoryDonutPainter({required this.segments, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (sum, s) => sum + s.value);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0) return;

    double startAngle = -math.pi / 2;
    for (final seg in segments) {
      final sweep = (seg.value / total) * (2 * math.pi) * progress;
      final segPaint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, math.max(0.0, sweep - 0.08), false, segPaint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.segments.length != segments.length;
}
