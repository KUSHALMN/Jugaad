import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jugaad_mvp/core/localization/app_localizations.dart';
import 'package:jugaad_mvp/core/services/auth_service.dart';
import 'package:jugaad_mvp/core/services/supabase_service.dart';
import 'package:jugaad_mvp/core/services/sound_service.dart';
import '../widgets/celebratory_cashout_dialog.dart';

class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  double _withdrawableBalance = 0;
  double _todayEarnings = 0;
  double _weekEarnings = 0;
  double _monthEarnings = 0;
  double _dailyTarget = 2500;
  int _jobsToday = 4;
  int _trustScore = 95;
  String? _upiId;

  String _selectedFilter = 'Today'; // 'Today', 'This Week', 'This Month', 'Custom'
  DateTimeRange? _customDateRange;
  int _touchedBarIndex = -1;
  int _touchedPieIndex = -1;
  bool _showTrendLine = false;

  final _fs = SupabaseService();

  String getFormattedDate() {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    if (_selectedFilter == 'Custom' && _customDateRange != null) {
      return "${_customDateRange!.start.day} ${months[_customDateRange!.start.month - 1]} - ${_customDateRange!.end.day} ${months[_customDateRange!.end.month - 1]}";
    }
    final now = DateTime.now();
    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return "${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}";
  }

  void _requestPayout() {
    HapticFeedback.lightImpact();
    if (_upiId == null || _upiId!.isEmpty) {
      _showUpiDialog();
    } else {
      _processPayoutRequest(_upiId!);
    }
  }

  void _showUpiDialog() {
    final controller = TextEditingController(text: _upiId ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Add UPI ID for Payouts',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Earnings will be directly settled to your UPI bank account.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                hintText: 'yourname@okhdfcbank',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: const Color(0xFF94A3B8),
                ),
                prefixIcon: const Icon(Icons.qr_code_rounded,
                    color: Color(0xFF059669)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF059669), width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final upi = controller.text.trim();
              if (upi.isNotEmpty) {
                final uid = AuthService().currentUser?.uid;
                if (uid != null) {
                  await _fs.saveWorkerUpi(uid, upi);
                  setState(() => _upiId = upi);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                _processPayoutRequest(upi);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text(
              'Save & Transfer',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayoutRequest(String upiId) async {
    final uid = AuthService().currentUser?.uid;
    if (uid == null) return;

    final double amount = _withdrawableBalance > 0 ? _withdrawableBalance : 200.0;

    try {
      await _fs.requestPayout(
        uid: uid,
        amount: amount,
        upiId: upiId,
      );

      if (mounted) {
        SoundService().playCashoutSuccess();
        CelebratoryCashoutDialog.show(
          context: context,
          payoutAmount: amount,
          upiVpa: upiId,
          onDismiss: () {
            setState(() {
              _withdrawableBalance = 0;
            });
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payout request failed: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  void _showTargetConfigDialog() {
    HapticFeedback.lightImpact();
    final targets = [1500.0, 2000.0, 2500.0, 3000.0, 5000.0];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Set Daily Milestone Target',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Customize your daily target to track dispatch progress',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 18),
            ...targets.map((t) {
              final isSel = t == _dailyTarget;
              return InkWell(
                onTap: () {
                  setState(() => _dailyTarget = t);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Daily target updated to ₹${t.toInt()} 🎯'),
                      backgroundColor: const Color(0xFF059669),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSel ? const Color(0xFF059669) : const Color(0xFFE2E8F0),
                      width: isSel ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₹${t.toInt()} per day',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                          color: isSel ? const Color(0xFF059669) : const Color(0xFF1E293B),
                        ),
                      ),
                      if (isSel)
                        const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 20),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showTrustScoreSheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.verified_user_rounded, color: Color(0xFF059669), size: 22),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Partner Trust Score: 95%',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Excellent partner rating awarded priority dispatch queue',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildTrustMetric('Customer Rating (4.9 / 5.0)', '98%', const Color(0xFF059669)),
            const SizedBox(height: 10),
            _buildTrustMetric('On-Time Arrival Rate', '95%', const Color(0xFF059669)),
            const SizedBox(height: 10),
            _buildTrustMetric('Booking Acceptance Score', '96%', const Color(0xFF059669)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: Text(
                  'Close',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustMetric(String title, String score, Color color) {
    final numeric = double.tryParse(score.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 85.0;
    final double ratio = score.contains('★')
        ? (numeric / 5.0).clamp(0.0, 1.0)
        : (numeric > 1.0 ? (numeric / 100.0).clamp(0.0, 1.0) : numeric.clamp(0.0, 1.0));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
              Text(
                score,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                return LinearProgressIndicator(
                  value: val,
                  minHeight: 5,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showStreakBonusDialog() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF7ED),
                  shape: BoxShape.circle,
                ),
                child: const Text('🔥', style: TextStyle(fontSize: 36)),
              ),
              const SizedBox(height: 16),
              Text(
                '3-Day Active Streak! 🔥',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Complete just 1 more job today to instantly unlock your ₹50 cash bonus added to your settlement wallet.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Streak bonus activated! Finish 1 job to claim ₹50 🎉'),
                        backgroundColor: const Color(0xFFEA580C),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEA580C),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text(
                    'Keep Earning',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth >= 1000;
    final bool isTablet = screenWidth >= 700 && screenWidth < 1000;

    final uid = AuthService().currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: uid != null ? _fs.workerStream(uid) : null,
          builder: (context, workerSnap) {
            if (workerSnap.hasData && workerSnap.data!.isNotEmpty) {
              final data = workerSnap.data!.first;
              _withdrawableBalance =
                  (data['withdrawable_balance'] as num? ?? 0).toDouble();
              _upiId = data['upi_id'] as String?;
              _jobsToday = (data['jobs_today'] as num? ?? 4).toInt();
              _trustScore = (data['trust_score'] as num? ?? 95).toInt();
            }

            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: uid != null
                  ? _fs.workerBookingsStream(uid, statuses: ['completed'])
                  : null,
              builder: (context, bookingsSnap) {
                final completedBookings = bookingsSnap.data ?? [];
                _todayEarnings = SupabaseService.computeTodayEarnings(completedBookings);
                _weekEarnings = _todayEarnings; // fallback or computed
                _monthEarnings = _todayEarnings;

                final displayEarnings = _selectedFilter == 'Today'
                    ? _todayEarnings
                    : (_selectedFilter == 'This Week' ? _weekEarnings : _monthEarnings);

                final double pctAchieved = _dailyTarget > 0
                    ? ((displayEarnings / _dailyTarget) * 100).clamp(0, 100)
                    : 0;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 28 : (isTablet ? 20 : 16),
                    vertical: 20,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      // ═══════════════════════════════════════════════════════
                      // HEADER ROW (My Earnings + Time Filter Pills)
                      // ═══════════════════════════════════════════════════════
                      _buildHeaderWithFilters(screenWidth),

                      const SizedBox(height: 20),

                      // ═══════════════════════════════════════════════════════
                      // ROW 1: TODAY'S EARNINGS GAUGE + TARGET STATS CARDS
                      // ═══════════════════════════════════════════════════════
                      if (screenWidth >= 900)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 65,
                              child: _buildMainEarningsGaugeCard(displayEarnings, isMobile: false),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 35,
                              child: _buildTargetStatsColumn(pctAchieved.toInt(), isMobile: false),
                            ),
                          ],
                        )
                      else ...[
                        _buildMainEarningsGaugeCard(displayEarnings, isMobile: screenWidth < 700),
                        const SizedBox(height: 14),
                        _buildTargetStatsColumn(pctAchieved.toInt(), isMobile: screenWidth < 700),
                      ],

                      const SizedBox(height: 16),

                      // ═══════════════════════════════════════════════════════
                      // ROW 2: TWO MEDIUM METRIC CARDS (Jobs Today | Trust Score)
                      // ═══════════════════════════════════════════════════════
                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricTile(
                              icon: Icons.business_center_rounded,
                              iconBg: const Color(0xFF059669),
                              iconColor: Colors.white,
                              value: '$_jobsToday',
                              title: 'Jobs today',
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildMetricTile(
                              icon: Icons.shield_rounded,
                              iconBg: const Color(0xFF059669),
                              iconColor: Colors.white,
                              value: '$_trustScore%',
                              title: 'Trust score',
                              onTap: _showTrustScoreSheet,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _buildPayoutBreakdownAndShareCard(displayEarnings),

                      const SizedBox(height: 16),

                      // ═══════════════════════════════════════════════════════
                      // ROW 3: STREAK & BONUS BANNER (Peach/Amber)
                      // ═══════════════════════════════════════════════════════
                      _buildStreakBonusBanner(),

                      const SizedBox(height: 18),

                      // ROW 3.5 + 4 + 5: 2-Column Split on Desktop (>= 900px)
                      if (screenWidth >= 900)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 55,
                              child: Column(
                                children: [
                                  _buildWeeklyEarningsChart(),
                                  const SizedBox(height: 16),
                                  _buildEarningsBreakdownDonut(),
                                  const SizedBox(height: 16),
                                  _buildUpiTransferBanner(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 45,
                              child: _buildTodaysJobsSection(completedBookings),
                            ),
                          ],
                        )
                      else ...[
                        _buildWeeklyEarningsChart(),
                        const SizedBox(height: 16),
                        _buildEarningsBreakdownDonut(),
                        const SizedBox(height: 22),
                        _buildTodaysJobsSection(completedBookings),
                        const SizedBox(height: 16),
                        _buildUpiTransferBanner(),
                      ],

                      const SizedBox(height: 36),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildPayoutBreakdownAndShareCard(double grossAmount) {
    final platformFee = grossAmount * 0.10;
    final netTakeHome = grossAmount - platformFee;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded, color: Color(0xFF059669), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Payout Breakdown ($_selectedFilter)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              Tooltip(
                message: 'Copy formatted payout statement',
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      final summary =
                          'Jugaad Partner Statement ($_selectedFilter)\n'
                          'Gross: ₹${grossAmount.toStringAsFixed(0)} | '
                          'Platform Fee (10%): ₹${platformFee.toStringAsFixed(0)} | '
                          'Net Take-Home: ₹${netTakeHome.toStringAsFixed(0)} | '
                          'Jobs: $_jobsToday';
                      Clipboard.setData(ClipboardData(text: summary));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Earnings statement copied to clipboard!'),
                          backgroundColor: Color(0xFF059669),
                          behavior: SnackBarBehavior.floating,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 14, color: Color(0xFF059669)),
                    label: Text(
                      'Copy Statement',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF059669),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFA7F3D0)),
                      backgroundColor: const Color(0xFFECFDF5),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildBreakdownStat('Gross', '₹${grossAmount.toStringAsFixed(0)}', const Color(0xFF334155)),
              const SizedBox(width: 8),
              _buildBreakdownStat('Fee (10%)', '-₹${platformFee.toStringAsFixed(0)}', const Color(0xFFD97706)),
              const SizedBox(width: 8),
              _buildBreakdownStat('Net Take-Home', '₹${netTakeHome.toStringAsFixed(0)}', const Color(0xFF059669)),
            ],
          ),
          const SizedBox(height: 12),
          // Animated proportional 90% Take-Home vs 10% Platform Fee split bar
          Tooltip(
            message: '90% Partner Take-Home / 10% Platform Fee',
            child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              final takeHomeFlex = ((90 * t).round()).clamp(1, 90);
              final feeFlex = ((10 * t).round()).clamp(1, 10);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          Expanded(
                            flex: takeHomeFlex,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Color(0xFF059669), Color(0xFF34D399)],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            flex: feeFlex,
                            child: Container(color: const Color(0xFFF59E0B)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '90% Partner Take-Home',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF059669),
                        ),
                      ),
                      Text(
                        '10% Platform Fee',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          ),
          const SizedBox(height: 12),
          // Repeat Customer Bonus & Pro Loyalty Tier
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.workspace_premium_rounded, color: Color(0xFF059669), size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Repeat Customer Bonus: 95% Take-Home (5% Fee)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF065F46),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '40+ in-app jobs/month unlocks instant next-minute UPI payouts & partner hardware spare-part credit.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF047857),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownStat(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION WIDGETS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Header with Title and Segmented Filter Tabs
  Widget _buildHeaderWithFilters(double screenWidth) {
    final filters = ['Today', 'This Week', 'This Month', 'Custom'];
    final isMobile = screenWidth < 700;

    return isMobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Earnings',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                getFormattedDate(),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildFilterPills(filters),
              ),
            ],
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Earnings',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0F172A),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    getFormattedDate(),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              _buildFilterPills(filters),
            ],
          );
  }

  Widget _buildFilterPills(List<String> filters) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: filters.map((f) {
          final isSel = f == _selectedFilter;
          final isCustom = f == 'Custom';

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: InkWell(
              onTap: () async {
                HapticFeedback.lightImpact();
                if (isCustom) {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2025),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (picked != null) {
                    setState(() {
                      _customDateRange = picked;
                      _selectedFilter = 'Custom';
                    });
                  }
                } else {
                  setState(() => _selectedFilter = f);
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSel ? const Color(0xFF059669) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      f,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                        color: isSel ? Colors.white : const Color(0xFF475569),
                      ),
                    ),
                    if (isCustom) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: isSel ? Colors.white : const Color(0xFF64748B),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Weekly Earnings Analytics Interactive fl_chart (Bars + Trend Sparkline toggle)
  Widget _buildWeeklyEarningsChart() {
    final List<Map<String, dynamic>> weekData = [
      {'day': 'Mon', 'amount': 1850.0, 'jobs': 4},
      {'day': 'Tue', 'amount': 2200.0, 'jobs': 5},
      {'day': 'Wed', 'amount': 1400.0, 'jobs': 3},
      {'day': 'Thu', 'amount': 2650.0, 'jobs': 6},
      {'day': 'Fri', 'amount': 2100.0, 'jobs': 4},
      {'day': 'Sat', 'amount': 3200.0, 'jobs': 7, 'isPeak': true},
      {'day': 'Sun', 'amount': 2800.0, 'jobs': 6},
    ];
    const double maxAmt = 3600.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ref.watch(translationsProvider).weeklyEarningsAnalytics,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹16,200 total earned this week • Hover/tap any day',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => setState(() => _showTrendLine = false),
                          borderRadius: BorderRadius.circular(7),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: !_showTrendLine ? const Color(0xFF0F172A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Icon(
                              Icons.bar_chart_rounded,
                              size: 15,
                              color: !_showTrendLine ? Colors.white : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _showTrendLine = true),
                          borderRadius: BorderRadius.circular(7),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _showTrendLine ? const Color(0xFF0F172A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Icon(
                              Icons.show_chart_rounded,
                              size: 15,
                              color: _showTrendLine ? Colors.white : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.trending_up_rounded, color: Color(0xFF059669), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '+18%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 170,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _showTrendLine
                  ? LineChart(
                      key: const ValueKey('earnings-line'),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      LineChartData(
                        minY: 0,
                        maxY: maxAmt,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 1000,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: const Color(0xFFE2E8F0),
                            strokeWidth: 1,
                            dashArray: [4, 4],
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              interval: 1000,
                              getTitlesWidget: (v, _) => Text(
                                v == 0 ? '₹0' : '₹${(v / 1000).toStringAsFixed(0)}k',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= weekData.length) return const SizedBox.shrink();
                                final isPeak = weekData[idx]['isPeak'] == true;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    weekData[idx]['day'] as String,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: isPeak ? FontWeight.w800 : FontWeight.w600,
                                      color: isPeak ? const Color(0xFF059669) : const Color(0xFF64748B),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipColor: (_) => const Color(0xFF0F172A),
                            getTooltipItems: (spots) => spots.map((s) {
                              final item = weekData[s.x.toInt()];
                              return LineTooltipItem(
                                '${item['day']}: ₹${(item['amount'] as double).toInt()}\n${item['jobs']} jobs',
                                GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            isCurved: true,
                            curveSmoothness: 0.35,
                            color: const Color(0xFF059669),
                            barWidth: 3.5,
                            isStrokeCapRound: true,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, _, _, idx) => FlDotCirclePainter(
                                radius: weekData[idx]['isPeak'] == true ? 5 : 3.5,
                                color: weekData[idx]['isPeak'] == true
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFF059669),
                                strokeWidth: 2,
                                strokeColor: Colors.white,
                              ),
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF059669).withValues(alpha: 0.24),
                                  const Color(0xFF059669).withValues(alpha: 0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                            spots: List.generate(
                              weekData.length,
                              (i) => FlSpot(i.toDouble(), weekData[i]['amount'] as double),
                            ),
                          ),
                        ],
                      ),
                    )
                  : BarChart(
                      key: const ValueKey('earnings-bar'),
                      swapAnimationDuration: const Duration(milliseconds: 650),
                      swapAnimationCurve: Curves.easeOutCubic,
                      BarChartData(
                        maxY: maxAmt,
                        alignment: BarChartAlignment.spaceAround,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 1000,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: const Color(0xFFE2E8F0),
                            strokeWidth: 1,
                            dashArray: [4, 4],
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => const Color(0xFF0F172A),
                            tooltipRoundedRadius: 10,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final item = weekData[group.x];
                              return BarTooltipItem(
                                '${item['day']} • ₹${(item['amount'] as double).toInt()}\n${item['jobs']} completed jobs',
                                GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              );
                            },
                          ),
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response == null ||
                                  response.spot == null) {
                                _touchedBarIndex = -1;
                                return;
                              }
                              _touchedBarIndex = response.spot!.touchedBarGroupIndex;
                            });
                          },
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 38,
                              interval: 1000,
                              getTitlesWidget: (v, _) => Text(
                                v == 0 ? '₹0' : '₹${(v / 1000).toStringAsFixed(0)}k',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= weekData.length) return const SizedBox.shrink();
                                final isHighlighted =
                                    idx == _touchedBarIndex || weekData[idx]['isPeak'] == true;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    weekData[idx]['day'] as String,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w600,
                                      color: isHighlighted
                                          ? const Color(0xFF0F172A)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(weekData.length, (i) {
                          final d = weekData[i];
                          final amt = d['amount'] as double;
                          final isPeak = d['isPeak'] == true;
                          final isTouched = i == _touchedBarIndex;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: amt,
                                width: isTouched ? 28 : 24,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                                gradient: LinearGradient(
                                  colors: isTouched
                                      ? [const Color(0xFF0F172A), const Color(0xFF334155)]
                                      : isPeak
                                          ? [const Color(0xFF059669), const Color(0xFF34D399)]
                                          : [const Color(0xFFCBD5E1), const Color(0xFF94A3B8)],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                ),
                                backDrawRodData: BackgroundBarChartRodData(
                                  show: true,
                                  toY: maxAmt,
                                  color: const Color(0xFFF8FAFC),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Earnings Source Breakdown Interactive PieChart Donut
  Widget _buildEarningsBreakdownDonut() {
    final sources = [
      {'label': 'Base Service Fares', 'pct': 72.0, 'amount': '₹11,664', 'color': const Color(0xFF059669)},
      {'label': 'Surge & Rain Bonuses', 'pct': 18.0, 'amount': '₹2,916', 'color': const Color(0xFFF59E0B)},
      {'label': 'Customer Tips', 'pct': 10.0, 'amount': '₹1,620', 'color': const Color(0xFF0F172A)},
    ];

    final activeSrc = _touchedPieIndex >= 0 && _touchedPieIndex < sources.length
        ? sources[_touchedPieIndex]
        : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Earnings Breakdown by Source',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tap or hover a slice to inspect payout mix',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 132,
                height: 132,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response == null ||
                                  response.touchedSection == null) {
                                _touchedPieIndex = -1;
                                return;
                              }
                              _touchedPieIndex = response.touchedSection!.touchedSectionIndex;
                            });
                          },
                        ),
                        borderData: FlBorderData(show: false),
                        sectionsSpace: 3,
                        centerSpaceRadius: 38,
                        sections: List.generate(sources.length, (i) {
                          final isTouched = i == _touchedPieIndex;
                          final s = sources[i];
                          return PieChartSectionData(
                            color: s['color'] as Color,
                            value: s['pct'] as double,
                            title: '',
                            radius: isTouched ? 26 : 20,
                          );
                        }),
                      ),
                      swapAnimationDuration: const Duration(milliseconds: 300),
                      swapAnimationCurve: Curves.easeOutCubic,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          activeSrc != null
                              ? '${(activeSrc['pct'] as double).toInt()}%'
                              : '₹16.2k',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          activeSrc != null
                              ? (activeSrc['amount'] as String)
                              : 'This week',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: List.generate(sources.length, (i) {
                    final s = sources[i];
                    final isTouched = i == _touchedPieIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: s['color'] as Color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s['label'] as String,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: isTouched ? FontWeight.w800 : FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Text(
                            s['amount'] as String,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 1. Main Earnings Card with Animated Half-Circle Arc Gauge & Count-Up Ticker
  Widget _buildMainEarningsGaugeCard(double displayEarnings, {bool isMobile = false}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: displayEarnings),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, animatedEarnings, _) {
        return Container(
          padding: EdgeInsets.fromLTRB(isMobile ? 18 : 26, isMobile ? 18 : 24, isMobile ? 18 : 26, isMobile ? 18 : 24),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFDCFCE7), width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left: Label + ₹0 + Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedFilter == 'Today'
                          ? ref.watch(translationsProvider).todaysEarningsLabel
                          : "${_selectedFilter.toUpperCase()} EARNINGS",
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: isMobile ? 11 : 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: const Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${animatedEarnings.toInt()}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: isMobile ? 32 : 40,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded, size: 13, color: Color(0xFF64748B)),
                        const SizedBox(width: 4),
                        Text(
                          displayEarnings == 0 ? 'No earnings yet' : '+14% vs yesterday',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isMobile ? 11 : 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Center / Right: Animated Half-circle Arc Gauge
              SizedBox(
                width: isMobile ? 135 : 170,
                height: isMobile ? 80 : 95,
                child: CustomPaint(
                  painter: _DailyTargetArcPainter(
                    current: animatedEarnings,
                    target: _dailyTarget,
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '₹${animatedEarnings.toInt()} / ₹${_dailyTarget.toInt()}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: isMobile ? 12 : 14.5,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            ref.watch(translationsProvider).dailyTargetLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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
      },
    );
  }

  /// 2. Target Stats Cards Column (₹2500 Daily target | 0% Target completed)
  Widget _buildTargetStatsColumn(int pctAchieved, {bool isMobile = false}) {
    if (isMobile) {
      return Row(
        children: [
          Expanded(
            child: _buildStatCard(
              icon: Icons.track_changes_rounded,
              iconBg: const Color(0xFFECFDF5),
              iconColor: const Color(0xFF065F46),
              value: '₹${_dailyTarget.toInt()}',
              title: 'Daily target',
              onTap: _showTargetConfigDialog,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              icon: Icons.bar_chart_rounded,
              iconBg: const Color(0xFFECFDF5),
              iconColor: const Color(0xFF065F46),
              value: '$pctAchieved%',
              title: 'Target completed',
              onTap: _showTargetConfigDialog,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildStatCard(
          icon: Icons.track_changes_rounded,
          iconBg: const Color(0xFFECFDF5),
          iconColor: const Color(0xFF065F46),
          value: '₹${_dailyTarget.toInt()}',
          title: 'Daily target',
          onTap: _showTargetConfigDialog,
        ),
        const SizedBox(height: 12),
        _buildStatCard(
          icon: Icons.bar_chart_rounded,
          iconBg: const Color(0xFFECFDF5),
          iconColor: const Color(0xFF065F46),
          value: '$pctAchieved%',
          title: 'Target completed',
          onTap: _showTargetConfigDialog,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x040F172A),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF059669), size: 14),
          ],
        ),
      ),
    );
  }

  /// 3. Medium Metric Tile (Jobs today | Trust score)
  Widget _buildMetricTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x040F172A),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF059669), size: 14),
          ],
        ),
      ),
    );
  }

  /// 4. Streak Bonus Banner (Peach/Amber gradient)
  Widget _buildStreakBonusBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFED7AA), width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFFFEDD5),
              shape: BoxShape.circle,
            ),
            child: const Text('🔥', style: TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '3-day streak! Keep going',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'Complete 1 more job for bonus',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 7),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 0.75),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFFED7AA),
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFEA580C)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Sparkle rays and Orange Bonus Pill Button
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
            onTap: _showStreakBonusDialog,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFEA580C),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '₹50 bonus',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 11),
                ],
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }

  /// 5. Today's Jobs Section
  Widget _buildTodaysJobsSection(List<Map<String, dynamic>> completedBookings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "TODAY'S JOBS",
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: const Color(0xFF0F172A),
              ),
            ),
            InkWell(
              onTap: () {
                setState(() => _selectedFilter = 'This Month');
              },
              child: Row(
                children: [
                  Text(
                    'View All',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, color: Color(0xFF059669), size: 14),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x040F172A),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: completedBookings.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Trophy with sparkle rays
                        Container(
                          width: 58,
                          height: 58,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF0FDF4),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(Icons.emoji_events_rounded,
                                color: Color(0xFF059669), size: 28),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No completed jobs yet',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Complete jobs to start earning. Your history will appear here.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: completedBookings.length,
                  separatorBuilder: (context, index) => const Divider(height: 20),
                  itemBuilder: (ctx, i) {
                    final b = completedBookings[i];
                    final skill = b['skill_required'] ?? 'Service';
                    final custName = b['customer_name'] ?? 'Customer';
                    final amount = b['amount'] ?? 150;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.check_circle_rounded,
                                  color: Color(0xFF059669), size: 18),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  skill,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  custName,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Text(
                            '+₹$amount',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// 6. Glassmorphic Wallet Card & Instant Cashout
  Widget _buildUpiTransferBanner() {
    final hasUpi = _upiId != null && _upiId!.isNotEmpty;
    final balanceToWithdraw = _withdrawableBalance > 0 ? _withdrawableBalance : 0.0;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded,
                        color: Color(0xFF34D399), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'WITHDRAWABLE WALLET',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white70,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF059669).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.4)),
                ),
                child: Text(
                  '₹0 FEE',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF34D399),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '₹${balanceToWithdraw.toInt()}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        hasUpi ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                        color: hasUpi ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hasUpi ? _upiId! : 'No UPI linked yet',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _requestPayout,
                icon: const Icon(Icons.bolt_rounded, size: 20, color: Colors.white),
                label: Text(ref.watch(translationsProvider).transferToUpi),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 0.2,
                  ),
                  elevation: 4,
                  shadowColor: const Color(0xFF059669).withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.security_rounded, size: 13, color: Colors.white60),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Direct 24x7 IMPS bank settlement · Processed via NPCI switch',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      color: Colors.white60,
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

// ══════════════════════════════════════════════════════════════════════════════
// HALF-CIRCLE ARC PAINTER FOR DAILY TARGET
// ══════════════════════════════════════════════════════════════════════════════

class _DailyTargetArcPainter extends CustomPainter {
  final double current;
  final double target;

  _DailyTargetArcPainter({required this.current, required this.target});

  @override
  void paint(Canvas canvas, Size size) {
    final double strokeWidth = 9.0;
    final double radius = (size.width - strokeWidth) / 2;
    final Offset center = Offset(size.width / 2, size.height);

    // Background Arc
    final Paint bgPaint = Paint()
      ..color = const Color(0xFFDCFCE7)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      3.14159,
      3.14159,
      false,
      bgPaint,
    );

    // Active Progress Arc
    final Paint activePaint = Paint()
      ..color = const Color(0xFF059669)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double pct = (target > 0 ? (current / target) : 0.0).clamp(0.0, 1.0);
    if (pct > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        3.14159,
        3.14159 * pct,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DailyTargetArcPainter oldDelegate) {
    return oldDelegate.current != current || oldDelegate.target != target;
  }
}
