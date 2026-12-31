import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/category_utils.dart';
import '../../../../core/widgets/jugaad_design_tokens.dart';
import 'worker_search_provider.dart';

class WorkerSearchScreen extends ConsumerStatefulWidget {
  final String? initialService;
  const WorkerSearchScreen({super.key, this.initialService});

  @override
  ConsumerState<WorkerSearchScreen> createState() => _WorkerSearchScreenState();
}

class _WorkerSearchScreenState extends ConsumerState<WorkerSearchScreen> {
  final ScrollController _scrollController = ScrollController();
  dynamic _selectedWorker;
  bool _isPickerShowing = false;

  final List<Map<String, dynamic>> _mysorePresets = [
    {'name': 'Mysore Palace Center', 'lat': 12.3051, 'lng': 76.6551},
    {'name': 'Gokulam, Mysuru', 'lat': 12.3308, 'lng': 76.6267},
    {'name': 'Vijayanagar, Mysuru', 'lat': 12.3374, 'lng': 76.6111},
    {'name': 'Kuvempunagar, Mysuru', 'lat': 12.2905, 'lng': 76.6277},
    {'name': 'Hebbal Industrial, Mysuru', 'lat': 12.3562, 'lng': 76.6047},
    {'name': 'Koramangala, Bengaluru', 'lat': 12.9352, 'lng': 77.6245},
    {'name': 'Indiranagar, Bengaluru', 'lat': 12.9784, 'lng': 77.6408},
    {'name': 'Mandya City Center', 'lat': 12.5226, 'lng': 76.8974},
  ];

  final List<String> _services = [
    'All',
    'Electrician',
    'Plumber',
    'Laptop Repair',
    'Phone Repair',
    'Carpenter',
    'Painter',
    'AC Service',
    'Cleaning',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initialRaw = widget.initialService ?? '';
      final canonical = CategoryUtils.normalize(initialRaw);

      if (canonical.isNotEmpty) {
        ref.read(workerSearchProvider.notifier).setInitialServiceType(canonical);
      }

      await ref.read(workerSearchProvider.notifier).checkAndResolveLocation();
    });

    _scrollController.addListener(() {
      final state = ref.read(workerSearchProvider);
      if (_scrollController.hasClients &&
          _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        if (!state.isLoading && !state.isLoadingMore && state.hasMore) {
          ref.read(workerSearchProvider.notifier).search();
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showManualLocationPicker() {
    if (_isPickerShowing) return;
    _isPickerShowing = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Select Location & Service Zone',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Select one of our active zones to find available workers nearby:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: _mysorePresets.map((preset) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFEEEEEE)),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.location_on_rounded, color: AppColors.primary),
                        title: Text(
                          preset['name'],
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Coords: ${preset['lat'].toStringAsFixed(4)}, ${preset['lng'].toStringAsFixed(4)}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        onTap: () {
                          ref.read(workerSearchProvider.notifier).selectManualLocation(
                            preset['lat'],
                            preset['lng'],
                            preset['name'],
                          );
                          Navigator.pop(context);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    ).then((_) {
      if (mounted) {
        setState(() {
          _isPickerShowing = false;
        });
      }
    });
  }

  void _onWorkerCardTap(dynamic worker) {
    HapticFeedback.selectionClick();
    if (worker is Map) {
      ref.read(workerSearchProvider.notifier).logWorkerEvent('tap', Map<String, dynamic>.from(worker));
    }
    setState(() {
      _selectedWorker = worker;
    });
    _showWorkerDetailSheet(worker);
  }

  void _showWorkerDetailSheet(dynamic worker) {
    final t = ref.read(translationsProvider);
    final String name = worker['name'] ?? 'Worker';
    final double rating = (worker['rating'] as num? ?? 0.0).toDouble();
    final double distanceMeters = (worker['distance_m'] as num? ?? worker['distance_meters'] as num? ?? 0.0).toDouble();
    final String rawCategory = (worker['category'] ?? worker['work_category'] ?? 'Service Expert').toString();
    final String category = rawCategory.replaceAll('_', ' ').split(' ').map((s) => s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1)}' : '').join(' ');
    final bool isVerified = worker['is_verified'] ?? worker['isVerified'] ?? false;
    final String? profilePhoto = worker['profile_photo'] ?? worker['face_photo_url'];
    final double? hourlyRate = (worker['hourly_rate'] ?? worker['rate_per_hour'] as num?)?.toDouble();
    final int completedJobs = (worker['total_completed_jobs'] ?? worker['total_jobs'] ?? worker['totalJobsCompleted'] ?? 0) as int;

    final int etaMins = (distanceMeters > 0)
        ? ((distanceMeters / 400).ceil() + 4).clamp(5, 45)
        : 15;

    final distanceText = distanceMeters > 0
        ? (distanceMeters >= 1000 ? '${(distanceMeters / 1000).toStringAsFixed(1)} km away' : '${distanceMeters.toStringAsFixed(0)} m away')
        : 'Mysuru Citywide';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  backgroundImage: (profilePhoto != null && profilePhoto.isNotEmpty)
                      ? CachedNetworkImageProvider(profilePhoto, maxWidth: 128, maxHeight: 128)
                      : null,
                  child: (profilePhoto == null || profilePhoto.isEmpty)
                      ? Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'W',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.verified, color: AppColors.primary, size: 18),
                          ]
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category,
                        style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (rating > 0 && completedJobs > 0) ...[
                            const Icon(Icons.star, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              rating.toStringAsFixed(1),
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              ' ($completedJobs jobs)',
                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'NEW PRO',
                                style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ),
                          ],
                          const SizedBox(width: 10),
                          const Icon(Icons.near_me, color: AppColors.primary, size: 15),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              distanceText,
                              style: GoogleFonts.plusJakartaSans(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          t.estimatedEtaLabel,
                          style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '~$etaMins mins',
                          style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 30, color: Colors.blue.withValues(alpha: 0.2)),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          t.hourlyRateLabel,
                          style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hourlyRate != null && hourlyRate > 0 ? '₹${hourlyRate.toInt()}/hr' : 'Standard',
                          style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF10B981)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 30, color: Colors.blue.withValues(alpha: 0.2)),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          t.statusLabel,
                          style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.available,
                          style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF10B981)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (worker is Map) {
                    ref.read(workerSearchProvider.notifier).logWorkerEvent('booking', Map<String, dynamic>.from(worker));
                  }
                  Navigator.pop(ctx);
                  final workerId = worker['id']?.toString() ?? '';
                  context.push('/user/post-job/step1?category=${Uri.encodeComponent(rawCategory)}&worker_id=${Uri.encodeComponent(workerId)}');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(t.bookPersonNow(name), style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<WorkerSearchState>(workerSearchProvider, (previous, next) {
      if (next.errorMessage != null &&
          (next.errorMessage!.contains('permission') ||
           next.errorMessage!.contains('denied') ||
           next.errorMessage!.contains('disabled') ||
           next.errorMessage!.contains('Failed to get location')) &&
          !next.isResolvingLocation &&
          next.lat == 0.0 &&
          next.lng == 0.0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showManualLocationPicker();
        });
      }
    });

    final state = ref.watch(workerSearchProvider);
    final t = ref.watch(translationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          t.findAWorker,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded, color: AppColors.primary),
            tooltip: t.recenterGps,
            onPressed: () {
              HapticFeedback.mediumImpact();
              ref.read(workerSearchProvider.notifier).checkAndResolveLocation();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Category selector strip + Urgent / Night Dispatch toggle
            Consumer(
              builder: (context, ref, _) {
                final currentServiceType = ref.watch(workerSearchProvider.select((s) => s.serviceType));
                final isUrgent = ref.watch(workerSearchProvider.select((s) => s.urgentOnly));
                return Container(
                  height: 48,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _services.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            avatar: Icon(
                              Icons.bolt_rounded,
                              size: 15,
                              color: isUrgent ? Colors.white : const Color(0xFFD97706),
                            ),
                            label: Text(
                              t.urgentLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isUrgent ? Colors.white : const Color(0xFF92400E),
                              ),
                            ),
                            selected: isUrgent,
                            selectedColor: const Color(0xFFD97706),
                            backgroundColor: const Color(0xFFFFFBEB),
                            showCheckmark: false,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(50),
                              side: BorderSide(
                                color: isUrgent ? Colors.transparent : const Color(0xFFFDE68A),
                              ),
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              ref.read(workerSearchProvider.notifier).toggleUrgent();
                            },
                          ),
                        );
                      }
                      final service = _services[index - 1];
                      final filterVal = service == 'All' ? '' : service;
                      final isSelected = CategoryUtils.normalize(currentServiceType) ==
                          CategoryUtils.normalize(filterVal);
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(
                            service == 'All' ? t.allCategory : t.translateServiceTitle(service),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : AppColors.textSecondary,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.background,
                          showCheckmark: false,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                            side: BorderSide(
                              color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB),
                            ),
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              HapticFeedback.selectionClick();
                              ref.read(workerSearchProvider.notifier).updateServiceType(filterVal);
                            }
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

            // Map-First View with Draggable Bottom Sheet
            Expanded(
              child: Stack(
                children: [
                  // 1. Map Canvas View
                  Positioned.fill(
                    child: _buildMapCanvas(state),
                  ),

                  // 2. Compact Dispatch Coverage HUD Pill (replaces duplicate amber banner)
                  if (state.workers.isNotEmpty)
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: (state.isCitywideFallback || state.total == 0)
                                  ? const Color(0xFFFDE68A)
                                  : const Color(0xFFA7F3D0),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x140F172A),
                                blurRadius: 12,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: (state.isCitywideFallback || state.total == 0)
                                      ? const Color(0xFFF59E0B)
                                      : const Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  (state.isCitywideFallback || state.total == 0)
                                      ? '${state.workers.length} Top-Rated Pros • Expanded to ${state.activeLocationName} • ~15m ETA'
                                      : '${state.workers.length} Verified Pros Nearby • ${state.activeLocationName} • ~12m ETA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // 3. Draggable Scrollable Sheet (Uber / Rapido Style)
                  DraggableScrollableSheet(
                    initialChildSize: MediaQuery.sizeOf(context).width > 900 ? 0.50 : 0.45,
                    minChildSize: 0.18,
                    maxChildSize: 0.88,
                    builder: (context, scrollController) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 16,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: _buildBottomSheetContent(state, scrollController),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapCanvas(WorkerSearchState state) {
    final categoryName = state.serviceType.isEmpty ? 'Workers' : state.serviceType;
    return Container(
      color: const Color(0xFFEEF4F2),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Rich vector city map backdrop (isolated for 60fps static caching)
          RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _GridMapPainter(),
            ),
          ),

          // Search radar pulse when loading
          if (state.isLoading || state.isResolvingLocation)
            Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.sizeOf(context).height * 0.28),
              child: LocalPulsingRadar(
                color: state.urgentOnly ? JugaadDesignTokens.amber : AppColors.primary,
                serviceType: categoryName,
              ),
            )
          else
            Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.sizeOf(context).height * 0.32),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer 10km coverage ring
                  Container(
                    width: MediaQuery.sizeOf(context).width > 900 ? 440 : 320,
                    height: MediaQuery.sizeOf(context).width > 900 ? 250 : 210,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.elliptical(220, 125)),
                      color: AppColors.primary.withValues(alpha: 0.02),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        width: 1.0,
                      ),
                    ),
                  ),
                  // Middle 5km dispatch ring
                  Container(
                    width: MediaQuery.sizeOf(context).width > 900 ? 290 : 220,
                    height: MediaQuery.sizeOf(context).width > 900 ? 175 : 148,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.elliptical(145, 88)),
                      color: AppColors.primary.withValues(alpha: 0.035),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.20),
                        width: 1.2,
                      ),
                    ),
                  ),
                  // Range labels
                  Positioned(
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        '5 km dispatch zone',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                  // User location pin marker
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                        ),
                      ),
                    ),
                  ),

                  // Worker pins distributed cleanly around wider radial ring without clipping
                  ...List.generate(state.workers.length.clamp(0, 6), (index) {
                    final w = state.workers[index];
                    final isSelected = _selectedWorker != null && _selectedWorker['id'] == w['id'];
                    final name = (w['name'] ?? 'Worker').toString();
                    final count = state.workers.length.clamp(1, 6);
                    final isWide = MediaQuery.sizeOf(context).width > 900;
                    final angle = -math.pi / 2 + (index * (2 * math.pi / count));
                    final radiusX = (isWide ? 185.0 : 122.0) + (index.isEven ? 20.0 : 0.0);
                    final radiusY = (isWide ? 82.0 : 62.0) + (index.isOdd ? 10.0 : 0.0);
                    final dx = math.cos(angle) * radiusX;
                    final dy = math.sin(angle) * radiusY;

              return Transform.translate(
                offset: Offset(dx, dy),
                child: GestureDetector(
                  onTap: () => _onWorkerCardTap(w),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.28)
                              : const Color(0x180F172A),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      border: Border.all(
                        color: isSelected ? Colors.white : const Color(0xFFBBF7D0),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : const Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          name,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomSheetContent(WorkerSearchState state, ScrollController scrollController) {
    if (state.isLoading) {
      return _buildScanningState(state, scrollController);
    }

    if (state.workers.isEmpty) {
      return ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 32),
          const Icon(Icons.search_off_rounded, color: Colors.grey, size: 56),
          const SizedBox(height: 16),
          Text(
            'No Workers Found Nearby',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Try selecting a different service category or zone.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        final rowCount = isWide ? (state.workers.length / 2).ceil() : state.workers.length;

        return ListView.builder(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: rowCount + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  if (state.isCitywideFallback) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt_rounded, color: Color(0xFFD97706), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.advisoryMessage ??
                                  'High demand in ${state.userDivision} — showing top-rated ${state.serviceType.isEmpty ? 'Service' : state.serviceType} specialists in ${state.userCity}.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                height: 1.35,
                                color: const Color(0xFF92400E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          state.isCitywideFallback
                              ? 'Top-Rated ${state.serviceType.isEmpty ? 'Workers' : state.serviceType} (${state.userCity})'
                              : '${state.workers.length} ${state.serviceType.isEmpty ? 'Workers' : '${state.serviceType}s'} Available',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _showManualLocationPicker,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFF059669)),
                              const SizedBox(width: 4),
                              Text(
                                state.activeLocationName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF047857),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              );
            }

            if (isWide) {
              final leftIdx = (index - 1) * 2;
              final rightIdx = leftIdx + 1;
              final hasRight = rightIdx < state.workers.length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: RepaintBoundary(
                        child: _buildWorkerCard(state.workers[leftIdx], isFallback: state.isCitywideFallback),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: hasRight
                          ? RepaintBoundary(
                              child: _buildWorkerCard(state.workers[rightIdx], isFallback: state.isCitywideFallback),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
            }

            final w = state.workers[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RepaintBoundary(
                child: _buildWorkerCard(w, isFallback: state.isCitywideFallback),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildWorkerCard(dynamic worker, {bool isFallback = false}) {
    final t = ref.read(translationsProvider);
    final String name = worker['name'] ?? 'Worker';
    final double rating = (worker['rating'] as num? ?? 0.0).toDouble();
    final double distanceMeters = (worker['distance_m'] as num? ?? worker['distance_meters'] as num? ?? 0.0).toDouble();
    final String rawCategory = (worker['category'] ?? worker['work_category'] ?? 'Worker').toString();
    final String category = rawCategory.replaceAll('_', ' ').split(' ').map((s) => s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1)}' : '').join(' ');
    final bool isVerified = worker['is_verified'] ?? worker['isVerified'] ?? false;
    final String? profilePhoto = worker['profile_photo'] ?? worker['face_photo_url'];
    final double? recoScore = (worker['recommendation_score'] as num?)?.toDouble();
    final List<String> recoReasons = (worker['recommendation_reasons'] is List)
        ? (worker['recommendation_reasons'] as List).map((e) => e.toString()).take(2).toList()
        : const [];
    final double? hourlyRate = (worker['hourly_rate'] ?? worker['rate_per_hour'] as num?)?.toDouble();
    final int completedJobs = (worker['total_completed_jobs'] ?? worker['total_jobs'] ?? worker['totalJobsCompleted'] ?? 0) as int;
    final String? areaName = worker['area'] ?? worker['city'];

    final distanceText = distanceMeters > 0
        ? (distanceMeters >= 1000 ? '${(distanceMeters / 1000).toStringAsFixed(1)} km away' : '${distanceMeters.toStringAsFixed(0)} m away')
        : (areaName != null && areaName.isNotEmpty ? areaName : 'Mysuru');

    final int etaMins = distanceMeters > 0 ? ((distanceMeters / 400).ceil() + 4).clamp(5, 45) : 15;
    final isSelected = _selectedWorker != null && _selectedWorker['id'] == worker['id'];
    final bool isUrgentActive = ref.read(workerSearchProvider).urgentOnly;
    final bool highlightUrgent = isUrgentActive && !isFallback && (worker['is_online'] == true);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _onWorkerCardTap(worker),
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: JugaadDesignTokens.card(
            borderColor: isSelected
                ? AppColors.primary
                : (highlightUrgent ? JugaadDesignTokens.amber : JugaadDesignTokens.border),
            borderWidth: (isSelected || highlightUrgent) ? 1.6 : 1.0,
            highlighted: isSelected || highlightUrgent,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                      image: (profilePhoto != null && profilePhoto.isNotEmpty)
                          ? DecorationImage(
                              image: CachedNetworkImageProvider(profilePhoto, maxWidth: 104, maxHeight: 104),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: (profilePhoto == null || profilePhoto.isEmpty)
                        ? Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'W',
                            style: GoogleFonts.plusJakartaSans(
                              color: const Color(0xFF047857),
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            if (isVerified) ...[
                              const SizedBox(width: 5),
                              const Icon(Icons.verified_rounded, color: Color(0xFF059669), size: 15),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$category • ~$etaMins mins ETA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isFallback || rating >= 4.8) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 12, color: Color(0xFFD97706)),
                          const SizedBox(width: 2),
                          Text(
                            rating > 0 ? rating.toStringAsFixed(1) : 'Top',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF92400E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: Color(0xFF64748B), size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      distanceText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (completedJobs > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      '$completedJobs ${t.jobsCountLabel}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ],
                ],
              ),
              if (recoReasons.isNotEmpty || (recoScore != null && recoScore > 0)) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (recoScore != null && recoScore > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Text(
                          '${recoScore.round()}% ${t.matchLabel}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF047857),
                          ),
                        ),
                      ),
                    for (final reason in recoReasons)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          t.translateRecommendationReason(reason),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    (hourlyRate != null && hourlyRate > 0) ? '₹${hourlyRate.toInt()}/hr' : '₹200/hr',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _onWorkerCardTap(worker),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          t.bookNow,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward_rounded, size: 13),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanningState(WorkerSearchState state, ScrollController scrollController) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _ScanningTelemetryHeader(serviceType: state.serviceType),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            if (isWide) {
              return const Row(
                children: [
                  Expanded(child: _ExpertSkeletonCard()),
                  SizedBox(width: 14),
                  Expanded(child: _ExpertSkeletonCard()),
                ],
              );
            }
            return const Column(
              children: [
                _ExpertSkeletonCard(),
                SizedBox(height: 12),
                _ExpertSkeletonCard(),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _GridMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft map canvas base with radial emerald dispatch vignette
    final basePaint = Paint()..color = const Color(0xFFEEF4F2);
    canvas.drawRect(Offset.zero & size, basePaint);

    final glowCenter = Offset(w * 0.5, h * 0.34);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF10B981).withValues(alpha: 0.14),
          const Color(0xFF10B981).withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.42));
    canvas.drawCircle(glowCenter, w * 0.42, glowPaint);

    // 2. Subtle city park & green zone polygons
    final parkPaint = Paint()..color = const Color(0xFFD5ECE0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.10, w * 0.16, h * 0.14),
        const Radius.circular(28),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.76, h * 0.08, w * 0.18, h * 0.16),
        const Radius.circular(32),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.11, h * 0.09),
        const Radius.circular(20),
      ),
      parkPaint,
    );

    // 3. Soft lake / water feature accent
    final waterPath = Path()
      ..moveTo(w * 0.80, h * 0.30)
      ..quadraticBezierTo(w * 0.90, h * 0.28, w * 0.95, h * 0.36)
      ..quadraticBezierTo(w * 0.92, h * 0.46, w * 0.82, h * 0.44)
      ..quadraticBezierTo(w * 0.74, h * 0.39, w * 0.80, h * 0.30)
      ..close();
    canvas.drawPath(waterPath, Paint()..color = const Color(0xFFCFE6F7));

    // 4. Subtle city block buildings grid
    final blockPaint = Paint()..color = const Color(0xFFE3EBE8);
    const double blockStep = 64.0;
    for (double x = 16; x < w; x += blockStep) {
      for (double y = 16; y < h; y += blockStep) {
        final hash = ((x.toInt() * 31 + y.toInt() * 17) % 100);
        if (hash < 45) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, 26 + (hash % 14).toDouble(), 18 + (hash % 12).toDouble()),
              const Radius.circular(4),
            ),
            blockPaint,
          );
        }
      }
    }

    // 5. Fine secondary street network
    final streetPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (double x = 0; x < w; x += 64) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), streetPaint);
    }
    for (double y = 0; y < h; y += 64) {
      canvas.drawLine(Offset(0, y), Offset(w, y), streetPaint);
    }

    // 6. Major curved arterial roads & ring road (casing + crisp white fill)
    final roadCasing = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.55)
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final roadFill = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final hArterial = Path()
      ..moveTo(0, h * 0.28)
      ..cubicTo(w * 0.28, h * 0.24, w * 0.62, h * 0.36, w, h * 0.26);
    final vArterial = Path()
      ..moveTo(w * 0.32, 0)
      ..cubicTo(w * 0.36, h * 0.22, w * 0.44, h * 0.42, w * 0.38, h);
    final diagArterial = Path()
      ..moveTo(w * 0.70, 0)
      ..quadraticBezierTo(w * 0.56, h * 0.26, w * 0.78, h * 0.62);

    for (final p in [hArterial, vArterial, diagArterial]) {
      canvas.drawPath(p, roadCasing);
      canvas.drawPath(p, roadFill);
    }

    // Subtle Ring Road loop around dispatch center
    final ringRect = Rect.fromCenter(center: glowCenter, width: w * 0.56, height: h * 0.52);
    canvas.drawOval(
      ringRect,
      Paint()
        ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.45)
        ..strokeWidth = 6.0
        ..style = PaintingStyle.stroke,
    );
    canvas.drawOval(
      ringRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 3.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScanningTelemetryHeader extends StatefulWidget {
  final String serviceType;
  const _ScanningTelemetryHeader({required this.serviceType});

  @override
  State<_ScanningTelemetryHeader> createState() => _ScanningTelemetryHeaderState();
}

class _ScanningTelemetryHeaderState extends State<_ScanningTelemetryHeader> {
  int _phaseIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2200), (t) {
      if (mounted) {
        setState(() {
          _phaseIndex = (_phaseIndex + 1) % 3;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.serviceType.isEmpty ? 'worker' : widget.serviceType;
    final phases = [
      'Locating certified $service experts nearby...',
      'Scanning 5.0 km radius in active zone...',
      'Ranking by response time, verified skills & rating...',
    ];

    const stepLabels = ['Zone Lock', 'Pro Scan', 'ETA Rank'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: const Icon(Icons.radar_rounded, color: Color(0xFF059669), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RADAR TELEMETRY',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: const Color(0xFF059669),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: Text(
                        phases[_phaseIndex],
                        key: ValueKey(_phaseIndex),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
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
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF047857),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(3, (i) {
              final active = i <= _phaseIndex;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        height: 4,
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFF059669) : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        stepLabels[i],
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _ExpertSkeletonCard extends StatelessWidget {
  const _ExpertSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 104,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.person_search_rounded, color: Color(0xFFCBD5E1), size: 32),
          ),
          const SizedBox(height: 10),
          Container(
            height: 14,
            width: 150,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 11,
            width: 110,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}

class LocalPulsingRadar extends StatefulWidget {
  final Color color;
  final String serviceType;
  const LocalPulsingRadar({
    super.key,
    required this.color,
    required this.serviceType,
  });

  @override
  State<LocalPulsingRadar> createState() => _LocalPulsingRadarState();
}

class _LocalPulsingRadarState extends State<LocalPulsingRadar> with TickerProviderStateMixin {
  late AnimationController _sweepController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _sweepController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  IconData _getServiceIcon(String service) {
    final s = service.toLowerCase().replaceAll('_', ' ');
    if (s.contains('electr') || s.contains('power') || s.contains('short')) {
      return Icons.bolt_rounded;
    } else if (s.contains('plumb') || s.contains('water') || s.contains('leak') || s.contains('pipe')) {
      return Icons.plumbing_rounded;
    } else if (s.contains('laptop') || s.contains('pc') || s.contains('computer')) {
      return Icons.laptop_chromebook_rounded;
    } else if (s.contains('phone') || s.contains('mobile')) {
      return Icons.phone_android_rounded;
    } else if (s.contains('carpent') || s.contains('wood')) {
      return Icons.handyman_rounded;
    } else if (s.contains('paint')) {
      return Icons.format_paint_rounded;
    } else if (s.contains('ac') || s.contains('cool')) {
      return Icons.ac_unit_rounded;
    } else if (s.contains('clean')) {
      return Icons.cleaning_services_rounded;
    } else if (s.contains('ro') || s.contains('purifier')) {
      return Icons.water_drop_rounded;
    } else {
      return Icons.person_search_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Radar canvas with sweep, concentric rings, and target blips
          AnimatedBuilder(
            animation: Listenable.merge([_sweepController, _pulseController]),
            builder: (context, child) {
              return CustomPaint(
                size: const Size(280, 280),
                painter: _RadarSweepPainter(
                  sweepAngle: _sweepController.value * 2 * math.pi,
                  pulseProgress: _pulseController.value,
                  radarColor: widget.color,
                ),
              );
            },
          ),

          // 2. Concentric expanding sonar wave rings
          ...List.generate(3, (i) {
            return AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final double delay = i * 0.33;
                final double t = (_pulseController.value - delay) % 1.0;
                final double scale = 0.8 + (t * 1.8);
                final double opacity = (1.0 - t).clamp(0.0, 0.45);

                return Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.color.withValues(alpha: 0.6),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }),

          // 3. Central pulsing dish core
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final scale = 0.95 + 0.08 * math.sin(_pulseController.value * 2 * math.pi);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.45),
                        blurRadius: 18,
                        spreadRadius: 6,
                      ),
                    ],
                  ),
                  child: Icon(
                    _getServiceIcon(widget.serviceType),
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              );
            },
          ),

          // 4. Glassmorphic live telemetry pill
          Positioned(
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
                ],
                border: Border.all(color: widget.color.withValues(alpha: 0.3), width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0xFF10B981), blurRadius: 4, spreadRadius: 1),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE RADAR • 5.0 KM RANGE',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: AppColors.textPrimary,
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

class _RadarSweepPainter extends CustomPainter {
  final double sweepAngle;
  final double pulseProgress;
  final Color radarColor;

  _RadarSweepPainter({
    required this.sweepAngle,
    required this.pulseProgress,
    required this.radarColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2 - 14;

    // 1. Concentric range circle rings (25%, 50%, 75%, 100%)
    final ringPaint = Paint()
      ..color = radarColor.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final ringLabels = const [(0.28, '1 km'), (0.52, '3 km'), (0.76, '5 km'), (1.0, '')];
    for (final (fraction, label) in ringLabels) {
      final r = maxRadius * fraction;
      canvas.drawCircle(center, r, ringPaint);
      if (label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: radarColor.withValues(alpha: 0.65),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(center.dx + 4, center.dy - r + 2));
      }
    }

    // 2. Crosshair grid lines
    final crossPaint = Paint()
      ..color = radarColor.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(center.dx - maxRadius, center.dy), Offset(center.dx + maxRadius, center.dy), crossPaint);
    canvas.drawLine(Offset(center.dx, center.dy - maxRadius), Offset(center.dx, center.dy + maxRadius), crossPaint);

    // 3. Rotating radar sweep beam (SweepGradient)
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: 0.0,
        endAngle: math.pi / 2,
        colors: [
          radarColor.withValues(alpha: 0.0),
          radarColor.withValues(alpha: 0.35),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(sweepAngle - (math.pi / 2));
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: maxRadius),
      0.0,
      math.pi / 2,
      true,
      sweepPaint,
    );

    // Bright leading edge line
    final leadingPaint = Paint()
      ..color = radarColor.withValues(alpha: 0.8)
      ..strokeWidth = 2.0;
    final edgeX = maxRadius * math.cos(math.pi / 2);
    final edgeY = maxRadius * math.sin(math.pi / 2);
    canvas.drawLine(Offset.zero, Offset(edgeX, edgeY), leadingPaint);
    canvas.restore();

    // 4. Detected target worker blips
    final blipPositions = [
      Offset(center.dx + maxRadius * 0.48 * math.cos(0.8), center.dy + maxRadius * 0.48 * math.sin(0.8)),
      Offset(center.dx + maxRadius * 0.68 * math.cos(2.4), center.dy + maxRadius * 0.68 * math.sin(2.4)),
      Offset(center.dx + maxRadius * 0.82 * math.cos(4.1), center.dy + maxRadius * 0.82 * math.sin(4.1)),
      Offset(center.dx + maxRadius * 0.35 * math.cos(5.3), center.dy + maxRadius * 0.35 * math.sin(5.3)),
    ];

    for (int i = 0; i < blipPositions.length; i++) {
      final pos = blipPositions[i];
      final angleToBlip = math.atan2(pos.dy - center.dy, pos.dx - center.dx);
      double normalizedAngle = angleToBlip < 0 ? angleToBlip + 2 * math.pi : angleToBlip;
      double normalizedSweep = sweepAngle % (2 * math.pi);
      double diff = (normalizedSweep - normalizedAngle).abs();
      if (diff > math.pi) diff = 2 * math.pi - diff;

      // Glow intensity spikes when sweep line is near
      final double intensity = (1.0 - (diff / (math.pi / 2))).clamp(0.2, 1.0);

      final blipGlow = Paint()
        ..color = (i % 2 == 0 ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withValues(alpha: 0.4 * intensity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, 8 * intensity, blipGlow);

      final blipDot = Paint()
        ..color = (i % 2 == 0 ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withValues(alpha: intensity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, 4, blipDot);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarSweepPainter oldDelegate) {
    return oldDelegate.sweepAngle != sweepAngle || oldDelegate.pulseProgress != pulseProgress;
  }
}
