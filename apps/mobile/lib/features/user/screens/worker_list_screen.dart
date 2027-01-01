import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:jugaad_mvp/shared/widgets/shimmer_card.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/search_debouncer.dart';

class WorkerListScreen extends StatefulWidget {
  const WorkerListScreen({super.key});

  @override
  State<WorkerListScreen> createState() => _WorkerListScreenState();
}

class _WorkerListScreenState extends State<WorkerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final SearchDebouncer<String> _debouncer = SearchDebouncer(delay: const Duration(milliseconds: 250));
  bool _isLoading = true;
  bool _isAreaBusyFallback = false;

  List<Map<String, dynamic>> _workers = [];
  List<Map<String, dynamic>> _filteredWorkersCache = [];
  final Map<String, Map<String, dynamic>> _userCache = {};
  StreamSubscription? _workersSubscription;
  String _selectedCategory = 'All';
  String _quickSortMode = 'All';
  String _selectedCity = 'Mysuru';
  final List<String> _cities = ['Mysuru', 'Bengaluru', 'All Cities'];
  final List<String> _categories = [
    'All',
    'Electrician',
    'Plumber',
    'Laptop repair',
    'Phone repair',
    'Carpenter',
    'Painter',
    'AC service',
    'Cleaning',
  ];

  static const Map<String, IconData> _categoryIcons = {
    'All': Icons.grid_view_rounded,
    'Electrician': Icons.bolt_rounded,
    'Plumber': Icons.plumbing_rounded,
    'Laptop repair': Icons.laptop_mac_rounded,
    'Phone repair': Icons.smartphone_rounded,
    'Carpenter': Icons.carpenter_rounded,
    'Painter': Icons.format_paint_rounded,
    'AC service': Icons.ac_unit_rounded,
    'Cleaning': Icons.cleaning_services_rounded,
  };

  static final List<Map<String, dynamic>> _mockWorkers = [
    {
      'id': 'mock_1',
      'name': 'Manu Electrician Mysore',
      'category': 'electrician',
      'work_category': 'electrician',
      'skills': ['Electrician', 'Wiring', 'Inverter Repair'],
      'specialities': ['Electrician'],
      'rating': 4.9,
      'total_jobs': 365,
      'totalJobsCompleted': 365,
      'rate_per_hour': 200,
      'hourly_rate': 200.0,
      'is_available': true,
      'availability_status': 'online',
      'area': 'Ramachandra Agrahara, Mysuru',
      'phone': '+91 97396 87998',
      'experience': '6+ years',
      'bio': 'Certified electrician with over 6 years of residential & commercial wiring experience in Mysuru.',
      'id_verified': true,
      'phone_verified': true,
      'skill_verified': true,
    },
    {
      'id': 'mock_2',
      'name': 'KK Plumbing Services',
      'category': 'plumber',
      'work_category': 'plumber',
      'skills': ['Plumber', 'Pipe Leak', 'Sanitary Fitting'],
      'specialities': ['Plumber'],
      'rating': 4.9,
      'total_jobs': 185,
      'totalJobsCompleted': 185,
      'rate_per_hour': 200,
      'hourly_rate': 200.0,
      'is_available': true,
      'availability_status': 'online',
      'area': 'Devraj Mohalla, Shivarampet, Mysuru',
      'phone': '+91 87480 02207',
      'experience': '5+ years',
      'bio': 'Expert in drainage, pipe leaks, bathroom fixtures, and emergency water supply blockages.',
      'id_verified': true,
      'phone_verified': true,
      'skill_verified': true,
    },
    {
      'id': 'mock_3',
      'name': 'Cool Tech AC Care',
      'category': 'ac_service',
      'work_category': 'ac_service',
      'skills': ['AC Repair', 'AC Service', 'Gas Refill'],
      'specialities': ['AC Service'],
      'rating': 4.9,
      'total_jobs': 535,
      'totalJobsCompleted': 535,
      'rate_per_hour': 250,
      'hourly_rate': 250.0,
      'is_available': true,
      'availability_status': 'online',
      'area': 'Gayathripuram, Mysuru',
      'phone': '+91 99022 61785',
      'experience': '7+ years',
      'bio': 'Complete cooling solutions: split AC cleaning, PCB repair, compressor repair & gas charging.',
      'id_verified': true,
      'phone_verified': true,
      'skill_verified': true,
    },
    {
      'id': 'mock_4',
      'name': 'Lapserve Laptop Center',
      'category': 'laptop_repair',
      'work_category': 'laptop_repair',
      'skills': ['Laptop Repair', 'Screen Replacement', 'OS Installation'],
      'specialities': ['Laptop repair'],
      'rating': 4.8,
      'total_jobs': 1908,
      'totalJobsCompleted': 1908,
      'rate_per_hour': 300,
      'hourly_rate': 300.0,
      'is_available': true,
      'availability_status': 'online',
      'area': 'Saraswathipuram, Mysuru',
      'phone': '+91 99026 64488',
      'experience': '8+ years',
      'bio': 'Multi-brand laptop motherboard repair, SSD upgrades, hinges & display panel replacement.',
      'id_verified': true,
      'phone_verified': true,
      'skill_verified': true,
    },
    {
      'id': 'mock_5',
      'name': 'SAN Tech Water Purifier',
      'category': 'ro_service',
      'work_category': 'ro_service',
      'skills': ['RO Repair', 'Water Purifier', 'Filter Change'],
      'specialities': ['Water Purifier'],
      'rating': 5.0,
      'total_jobs': 440,
      'totalJobsCompleted': 440,
      'rate_per_hour': 200,
      'hourly_rate': 200.0,
      'is_available': true,
      'availability_status': 'online',
      'area': 'Kumbarakoppal, Mysuru',
      'phone': '+91 99459 15910',
      'experience': '5+ years',
      'bio': 'Domestic & commercial RO water purifier maintenance, candle cleaning, and TDS balance tuning.',
      'id_verified': true,
      'phone_verified': true,
      'skill_verified': true,
    },
    {
      'id': 'mock_6',
      'name': 'Sriranga Home Cleaning',
      'category': 'cleaning',
      'work_category': 'cleaning',
      'skills': ['House Cleaning', 'Deep Cleaning', 'Sanitization'],
      'specialities': ['Cleaning'],
      'rating': 4.8,
      'total_jobs': 140,
      'totalJobsCompleted': 140,
      'rate_per_hour': 180,
      'hourly_rate': 180.0,
      'is_available': true,
      'availability_status': 'online',
      'area': 'Vinayakanagar, Mysuru',
      'phone': '+91 90363 62141',
      'experience': '4+ years',
      'bio': 'Full home deep cleaning, kitchen chimney degreasing, bathroom descaling, and floor buffing.',
      'id_verified': true,
      'phone_verified': true,
      'skill_verified': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _updateFilteredWorkers();
    _fetchInitialWorkers();
    _initWorkersStream();
  }

  Future<void> _fetchInitialWorkers() async {
    try {
      final response = await SupabaseConfig.client
          .from('workers')
          .select('*')
          .order('rating', ascending: false)
          .limit(100);

      if (mounted && response.isNotEmpty) {
        final approved = response.where((w) {
          final st = (w['status'] ?? w['approval_status'] ?? '').toString().toLowerCase();
          return st == 'approved' || st == 'verified' || st == 'active';
        }).toList();

        setState(() {
          _workers = List<Map<String, dynamic>>.from(approved.isNotEmpty ? approved : response);
          _isLoading = false;
          _updateFilteredWorkers();
        });
      }
    } catch (e) {
      debugPrint('[WorkerListScreen] Direct select error: $e');
    } finally {
      if (mounted && _workers.isEmpty) {
        setState(() {
          _workers = List<Map<String, dynamic>>.from(_mockWorkers);
          _isLoading = false;
          _updateFilteredWorkers();
        });
      }
    }
  }

  void _initWorkersStream() {
    try {
      _workersSubscription = SupabaseConfig.client
          .from('workers')
          .stream(primaryKey: ['id'])
          .listen((List<Map<String, dynamic>> workersData) {
            if (!mounted) return;

            final approvedWorkers = workersData.where((w) {
              final st = (w['status'] ?? w['approval_status'] ?? '').toString().toLowerCase();
              return st == 'approved' || st == 'verified' || st == 'active';
            }).toList();

            setState(() {
              if (approvedWorkers.isNotEmpty) {
                _workers = approvedWorkers;
              } else if (_workers.isEmpty) {
                _workers = List<Map<String, dynamic>>.from(_mockWorkers);
              }
              _isLoading = false;
              _updateFilteredWorkers();
            });
          }, onError: (err) {
            debugPrint('[WorkerListScreen] Stream error: $err');
            if (mounted) {
              setState(() {
                if (_workers.isEmpty) {
                  _workers = List<Map<String, dynamic>>.from(_mockWorkers);
                }
                _isLoading = false;
                _updateFilteredWorkers();
              });
            }
          });
    } catch (e) {
      debugPrint('[WorkerListScreen] Stream subscription exception: $e');
      if (mounted) {
        setState(() {
          if (_workers.isEmpty) {
            _workers = List<Map<String, dynamic>>.from(_mockWorkers);
          }
          _isLoading = false;
          _updateFilteredWorkers();
        });
      }
    }
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _searchController.dispose();
    _workersSubscription?.cancel();
    super.dispose();
  }

  Future<void> _makeCall(String rawPhone) async {
    HapticFeedback.mediumImpact();
    if (rawPhone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone number not available'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final clean = rawPhone.replaceAll(RegExp(r'\D'), '');
    final number = clean.length == 10 ? '+91$clean' : '+$clean';
    final uri = Uri.parse('tel:$number');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      final fallbackUri = Uri.parse('tel:$rawPhone');
      if (await canLaunchUrl(fallbackUri)) {
        await launchUrl(fallbackUri);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Calling $rawPhone...'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _updateFilteredWorkers() {
    final listToFilter = (_workers.isNotEmpty ? _workers : _mockWorkers).where((w) {
      if (w['id'].toString().startsWith('mock_')) {
        return w['is_available'] == true;
      }
      return w['availability_status'] == 'online' || w['is_available'] == true || w['is_online'] == true;
    }).toList();

    if (_workers.isEmpty) {
      _userCache['mock_1'] = {'email': 'rahul.sharma@jugaad.com', 'phone': '+91 98765 43210'};
      _userCache['mock_2'] = {'email': 'priya.singh@jugaad.com', 'phone': '+91 98765 43211'};
      _userCache['mock_3'] = {'email': 'amit.kumar@jugaad.com', 'phone': '+91 98765 43212'};
      _userCache['mock_4'] = {'email': 'vikram.patel@jugaad.com', 'phone': '+91 98765 43213'};
      _userCache['mock_5'] = {'email': 'water.care@jugaad.com', 'phone': '+91 99459 15910'};
      _userCache['mock_6'] = {'email': 'sriranga.clean@jugaad.com', 'phone': '+91 90363 62141'};
    }

    var cityFiltered = listToFilter;
    if (_selectedCity != 'All Cities') {
      final cityLower = _selectedCity.toLowerCase();
      final aliases = cityLower == 'mysuru'
          ? ['mysuru', 'mysore']
          : (cityLower == 'bengaluru' ? ['bengaluru', 'bangalore'] : [cityLower]);
      cityFiltered = listToFilter.where((w) {
        final areaStr = (w['area'] ?? '').toString().toLowerCase();
        final cityStr = (w['city'] ?? '').toString().toLowerCase();
        final combined = '$areaStr $cityStr';
        return aliases.any((a) => combined.contains(a));
      }).toList();
    }

    var categoryFiltered = cityFiltered;
    if (_selectedCategory != 'All') {
      final selectedClean = _selectedCategory.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_');
      String rootKeyword = selectedClean;
      if (selectedClean.startsWith('electr')) {
        rootKeyword = 'electr';
      } else if (selectedClean.startsWith('plumb')) {
        rootKeyword = 'plumb';
      } else if (selectedClean.startsWith('carpent')) {
        rootKeyword = 'carpent';
      } else if (selectedClean.startsWith('paint')) {
        rootKeyword = 'paint';
      } else if (selectedClean.startsWith('clean')) {
        rootKeyword = 'clean';
      } else if (selectedClean.contains('laptop') || selectedClean.contains('computer')) {
        rootKeyword = 'laptop';
      } else if (selectedClean.contains('phone') || selectedClean.contains('mobile')) {
        rootKeyword = 'phone';
      } else if (selectedClean.contains('ac')) {
        rootKeyword = 'ac';
      }

      categoryFiltered = cityFiltered.where((w) {
        final cat = (w['category'] ?? w['work_category'] ?? '').toString().toLowerCase().replaceAll(' ', '_');
        final skills = List<String>.from(w['skills'] as List? ?? [])
            .map((s) => s.toLowerCase().replaceAll(' ', '_'))
            .toList();
        final specialities = List<String>.from(w['specialities'] as List? ?? [])
            .map((s) => s.toLowerCase().replaceAll(' ', '_'))
            .toList();

        if (cat.contains(selectedClean) || cat.contains(rootKeyword)) return true;
        if (skills.any((s) => s.contains(selectedClean) || s.contains(rootKeyword))) return true;
        if (specialities.any((s) => s.contains(selectedClean) || s.contains(rootKeyword))) return true;

        return false;
      }).toList();
    }

    if (_searchQuery.trim().isEmpty) {
      _filteredWorkersCache = _applyQuickFilter(categoryFiltered);
      _isAreaBusyFallback = false;
      return;
    }
    final query = _searchQuery.trim().toLowerCase();
    final directMatches = categoryFiltered.where((w) {
      final name = (w['name'] as String? ?? '').toLowerCase();
      final bio = (w['bio'] as String? ?? '').toLowerCase();
      final area = (w['area'] as String? ?? '').toLowerCase();
      final category = (w['category'] ?? w['work_category'] ?? '').toString().toLowerCase();
      final skills = List<String>.from(w['skills'] as List? ?? [])
          .map((s) => s.toLowerCase())
          .toList();
      final specialities = List<String>.from(w['specialities'] as List? ?? [])
          .map((s) => s.toLowerCase())
          .toList();

      final cachedUser = _userCache[w['id']] ?? {};
      final email = (cachedUser['email'] as String? ?? '').toLowerCase();
      final phone = (cachedUser['phone'] ?? w['phone'] ?? w['phone_masked'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
             bio.contains(query) ||
             area.contains(query) ||
             email.contains(query) ||
             phone.contains(query) ||
             category.contains(query) ||
             skills.any((s) => s.contains(query)) ||
             specialities.any((s) => s.contains(query));
    }).toList();

    if (directMatches.isNotEmpty) {
      _filteredWorkersCache = directMatches;
      _isAreaBusyFallback = false;
    } else {
      // Fallback: If no workers match the specific area/query, sort all citywide workers by highest rating
      final sortedCitywide = List<Map<String, dynamic>>.from(categoryFiltered);
      sortedCitywide.sort((a, b) {
        final double rA = (a['rating'] as num?)?.toDouble() ?? 0.0;
        final double rB = (b['rating'] as num?)?.toDouble() ?? 0.0;
        if (rB != rA) return rB.compareTo(rA);
        final int jA = (a['total_jobs'] as num?)?.toInt() ?? 0;
        final int jB = (b['total_jobs'] as num?)?.toInt() ?? 0;
        return jB.compareTo(jA);
      });
      _filteredWorkersCache = sortedCitywide;
      _isAreaBusyFallback = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section with Brand Icon, Dual-Tone Title & KPI Stat Pills
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 740;
                  final titleBlock = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.build_rounded,
                          color: Color(0xFF16A34A),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: isWide ? 26 : 23,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                ),
                                children: const [
                                  TextSpan(text: 'Jugaad '),
                                  TextSpan(
                                    text: 'Experts',
                                    style: TextStyle(color: Color(0xFF16A34A)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Browse all skilled workers and their live status.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  final kpiBadges = Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _buildHeaderKpiPill(
                        icon: Icons.groups_rounded,
                        iconColor: const Color(0xFF16A34A),
                        bgColor: const Color(0xFFECFDF5),
                        borderColor: const Color(0xFFA7F3D0),
                        value: '120+',
                        label: 'Verified Workers',
                      ),
                      _buildHeaderKpiPill(
                        icon: Icons.star_rounded,
                        iconColor: const Color(0xFFF59E0B),
                        bgColor: const Color(0xFFFFFBEB),
                        borderColor: const Color(0xFFFDE68A),
                        value: '4.8 ★',
                        label: 'Avg. Rating',
                      ),
                      _buildHeaderKpiPill(
                        icon: Icons.bolt_rounded,
                        iconColor: const Color(0xFF16A34A),
                        bgColor: const Color(0xFFECFDF5),
                        borderColor: const Color(0xFFA7F3D0),
                        value: '24/7',
                        label: 'Service Available',
                      ),
                    ],
                  );

                  if (isWide) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: titleBlock),
                        const SizedBox(width: 16),
                        kpiBadges,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleBlock,
                      const SizedBox(height: 12),
                      kpiBadges,
                    ],
                  );
                },
              ),
            ),

            // Search bar with 250ms debounce & integrated City Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          _debouncer.run(
                            query: val,
                            action: () async => val,
                            onResult: (result, fromCache) {
                              if (mounted) {
                                setState(() {
                                  _searchQuery = result;
                                  _updateFilteredWorkers();
                                });
                              }
                            },
                          );
                        },
                        decoration: InputDecoration(
                          hintText: 'Search by name, skill, area, or email...',
                          hintStyle: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF94A3B8),
                            fontSize: 13.5,
                          ),
                          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF16A34A), size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                      _updateFilteredWorkers();
                                    });
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    Container(
                      height: 24,
                      width: 1,
                      color: const Color(0xFFE2E8F0),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCity,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B), size: 18),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                          items: _cities.map((city) {
                            return DropdownMenuItem<String>(
                              value: city,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.location_on_rounded, color: Color(0xFF16A34A), size: 15),
                                  const SizedBox(width: 4),
                                  Text(city),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedCity = val;
                                _updateFilteredWorkers();
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Category Filter Chips with Icons
            Container(
              height: 48,
              margin: const EdgeInsets.only(bottom: 4),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                cacheExtent: 300,
                addAutomaticKeepAlives: false,
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final isSelected = _selectedCategory == category;
                  final iconData = _categoryIcons[category] ?? Icons.handyman_rounded;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      avatar: Icon(
                        iconData,
                        size: 15,
                        color: isSelected ? Colors.white : const Color(0xFF475569),
                      ),
                      label: Text(
                        category,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: const Color(0xFF16A34A),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50.0),
                        side: BorderSide(
                          color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
                          width: 1.0,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                      labelPadding: const EdgeInsets.only(left: 4, right: 4),
                      showCheckmark: false,
                      onSelected: (selected) {
                        if (selected) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedCategory = category;
                            _updateFilteredWorkers();
                          });
                        }
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),

            // 1-Tap Quick-Filter Strip (Top Rated / Instant 15m / Lowest Price)
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                children: ['All', 'Top Rated 4.8★+', 'Instant 15m', 'Lowest Price'].map((mode) {
                  final selected = _quickSortMode == mode;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _quickSortMode = mode;
                            _updateFilteredWorkers();
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: selected ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Text(
                            mode,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            if (_isAreaBusyFallback && !_isLoading)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.bolt_rounded, color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Region Busy Advisory',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF92400E),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Workers in your region are currently busy. You can book these high-rated ${_selectedCategory == 'All' ? 'service specialists' : '$_selectedCategory experts'} across the entire city!',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: const Color(0xFF78350F),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Main List / 2-Column Desktop Grid
            Expanded(
              child: _isLoading
                  ? _buildSearchSonarLoadingState()
                  : _filteredWorkersCache.isEmpty
                      ? _buildEmptyState()
                      : LayoutBuilder(
                          builder: (context, listConstraints) {
                            final useGrid = listConstraints.maxWidth >= 900;
                            Widget buildItem(int index) {
                              final worker = _filteredWorkersCache[index];
                              final phone = (worker['phone'] ?? _userCache[worker['id']]?['phone'] ?? '').toString();
                              final card = _WorkerCard(
                                key: ValueKey(worker['id']),
                                worker: worker,
                                userData: _userCache[worker['id']] ?? {},
                                onTap: () => _showWorkerDetailsBottomSheet(worker),
                                onCall: () => _makeCall(phone),
                              );
                              if (index < 8) {
                                return card
                                    .animate()
                                    .fadeIn(delay: (index * 45).ms, duration: 280.ms)
                                    .slideY(begin: 0.04, end: 0, duration: 280.ms, curve: Curves.easeOutCubic);
                              }
                              return card;
                            }

                            if (useGrid) {
                              final rowCount = (_filteredWorkersCache.length / 2).ceil();
                              return ListView.separated(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                itemCount: rowCount,
                                separatorBuilder: (_, _) => const SizedBox(height: 16),
                                itemBuilder: (context, rowIndex) {
                                  final leftIdx = rowIndex * 2;
                                  final rightIdx = leftIdx + 1;
                                  final hasRight = rightIdx < _filteredWorkersCache.length;
                                  return Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: buildItem(leftIdx)),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: hasRight
                                            ? buildItem(rightIdx)
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  );
                                },
                              );
                            }

                            return ListView.separated(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              itemCount: _filteredWorkersCache.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 14),
                              itemBuilder: (context, index) => buildItem(index),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _applyQuickFilter(List<Map<String, dynamic>> input) {
    final list = List<Map<String, dynamic>>.from(input);
    if (_quickSortMode == 'Top Rated 4.8★+') {
      final filtered = list.where((w) => ((w['rating'] as num?)?.toDouble() ?? 4.5) >= 4.8).toList();
      filtered.sort((a, b) => ((b['rating'] as num?)?.toDouble() ?? 0).compareTo((a['rating'] as num?)?.toDouble() ?? 0));
      return filtered.isNotEmpty ? filtered : list;
    }
    if (_quickSortMode == 'Instant 15m') {
      list.sort((a, b) => ((a['eta_mins'] as num?)?.toInt() ?? 15).compareTo((b['eta_mins'] as num?)?.toInt() ?? 15));
    } else if (_quickSortMode == 'Lowest Price') {
      list.sort((a, b) => ((a['hourly_rate'] as num?)?.toDouble() ?? 349).compareTo((b['hourly_rate'] as num?)?.toDouble() ?? 349));
    }
    return list;
  }

  Widget _buildHeaderKpiPill({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                  height: 1.1,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSonarLoadingState() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(color: Color(0x06000000), blurRadius: 10, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                    const Icon(Icons.search, size: 14, color: AppColors.primary),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SCANNING ALL LOCATIONS',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Matching certified pros by availability & rating...',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _buildShimmerProCard(),
        const SizedBox(height: 14),
        _buildShimmerProCard(),
        const SizedBox(height: 14),
        _buildShimmerProCard(),
      ],
    );
  }

  Widget _buildShimmerProCard() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFF1F5F9),
      highlightColor: Colors.white,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [
            BoxShadow(color: Color(0x06000000), blurRadius: 10, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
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
                        width: 140,
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 90,
                        height: 11,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 52,
                  height: 24,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 110,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  width: 76,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 20,
                ),
              ],
            ),
            child: const Icon(
              Icons.engineering_outlined,
              color: Color(0xFF94A3B8),
              size: 48,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Workers Found',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Try adjusting your search query or reset filters to see all available experts.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF64748B),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _searchController.clear();
                _searchQuery = '';
                _selectedCategory = 'All';
                _updateFilteredWorkers();
              });
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(
              'Reset Filters & Show All',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  void _showWorkerDetailsBottomSheet(Map<String, dynamic> worker) {
    final cachedUser = _userCache[worker['id']] ?? {};
    final String workerId = worker['id'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2.25),
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: _fetchWorkerReviews(workerId),
                      builder: (context, snapshot) {
                        final reviews = snapshot.data ?? [];
                        final reviewsLoading = snapshot.connectionState == ConnectionState.waiting;

                        return ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                          children: [
                            // Worker Detail Header
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 36,
                                  backgroundColor: const Color(0xFFF0FDF4),
                                  backgroundImage: (worker['id_document_url'] is String && (worker['id_document_url'] as String).isNotEmpty)
                                      ? CachedNetworkImageProvider(worker['id_document_url'] as String)
                                      : null,
                                  child: (worker['id_document_url'] == null || (worker['id_document_url'] as String).isEmpty)
                                      ? Text(
                                          (worker['name'] as String? ?? 'W').substring(0, 1).toUpperCase(),
                                          style: GoogleFonts.plusJakartaSans(
                                            color: const Color(0xFF16A34A),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 28,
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
                                              worker['name'] ?? 'Worker Name',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF0F172A),
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const SizedBox(width: 6),
                                          _buildVerificationStages(worker, size: 14),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: (worker['is_available'] == true)
                                              ? const Color(0xFFE8F5E9)
                                              : const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: (worker['is_available'] == true)
                                                    ? const Color(0xFF2E7D32)
                                                    : const Color(0xFF64748B),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              (worker['is_available'] == true) ? 'Available Now' : 'Offline',
                                              style: GoogleFonts.plusJakartaSans(
                                                color: (worker['is_available'] == true)
                                                    ? const Color(0xFF2E7D32)
                                                    : const Color(0xFF64748B),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          _buildVerificationChip('Phone', worker['phone_verified'] == true, Icons.phone_android_rounded, const Color(0xFF16A34A)),
                                          _buildVerificationChip('Identity', worker['identity_verified'] == true || worker['id_verified'] == true || worker['isVerified'] == true, Icons.verified_user_rounded, const Color(0xFF16A34A)),
                                          _buildVerificationChip('Skill', worker['skill_verified'] == true, Icons.star_rounded, const Color(0xFFEAB308)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Stats Grid
                            Row(
                              children: [
                                _buildDetailStatCard(
                                  icon: Icons.star_rounded,
                                  iconColor: const Color(0xFFEAB308),
                                  title: 'Rating',
                                  value: '${worker['rating'] ?? 0.0}',
                                ),
                                const SizedBox(width: 12),
                                _buildDetailStatCard(
                                  icon: Icons.done_all_rounded,
                                  iconColor: const Color(0xFF16A34A),
                                  title: 'Jobs Done',
                                  value: '${worker['total_jobs'] ?? worker['totalJobsCompleted'] ?? 0}',
                                ),
                                const SizedBox(width: 12),
                                _buildDetailStatCard(
                                  icon: Icons.work_history_rounded,
                                  iconColor: const Color(0xFF16A34A),
                                  title: 'Experience',
                                  value: worker['experience'] ?? 'N/A',
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Bio section
                            if (worker['bio'] != null && (worker['bio'] as String).trim().isNotEmpty) ...[
                              Text(
                                'About Me',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                worker['bio'],
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  color: const Color(0xFF475569),
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],

                            // Skills Section
                            Text(
                              'Skills',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: List<String>.from(worker['skills'] as List? ?? [])
                                  .map((s) => Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          s,
                                          style: GoogleFonts.plusJakartaSans(
                                            color: const Color(0xFF475569),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 24),

                            // Contact details
                            Text(
                              'Contact Details',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildContactRow(Icons.phone_rounded, worker['phone'] ?? cachedUser['phone'] ?? 'N/A'),
                            const SizedBox(height: 8),
                            _buildContactRow(Icons.email_rounded, cachedUser['email'] ?? 'N/A'),
                            const SizedBox(height: 8),
                            _buildContactRow(Icons.location_on_rounded, worker['area'] ?? 'N/A'),
                            const SizedBox(height: 24),

                            // Reviews List (Recent Jobs History)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Reviews & Job History',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                if (reviews.isNotEmpty)
                                  Text(
                                    '${reviews.length} total',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: const Color(0xFF94A3B8),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            if (reviewsLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0),
                                child: ShimmerList(itemCount: 2),
                              )
                            else if (reviews.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16.0),
                                child: Text(
                                  'No reviews yet for this worker.',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    color: const Color(0xFF94A3B8),
                                    fontStyle: FontStyle.italic,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: reviews.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final r = reviews[index];
                                  final reviewer = r['reviewer'] ?? {};
                                  final reviewerName = reviewer['name'] as String? ?? 'Jugaad Customer';
                                  final rating = r['rating'] as int? ?? 5;
                                  final comment = r['comment'] as String? ?? '';
                                  final dateStr = r['created_at'] as String?;
                                  String timeStr = '';
                                  if (dateStr != null) {
                                    try {
                                      final date = DateTime.parse(dateStr).toLocal();
                                      timeStr = '${date.day}/${date.month}/${date.year}';
                                    } catch (_) {}
                                  }

                                  return Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFF),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: const Color(0xFFEFF3F8)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              reviewerName,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: const Color(0xFF1E293B),
                                              ),
                                            ),
                                            Text(
                                              timeStr,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 11,
                                                color: const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: List.generate(5, (starIdx) {
                                            return Icon(
                                              Icons.star_rounded,
                                              color: starIdx < rating
                                                  ? const Color(0xFFEAB308)
                                                  : const Color(0xFFE2E8F0),
                                              size: 14,
                                            );
                                          }),
                                        ),
                                        if (comment.trim().isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            comment,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13,
                                              color: const Color(0xFF475569),
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                            const SizedBox(height: 24),

                            // Call button
                            ElevatedButton.icon(
                              onPressed: () {
                                final phone = (worker['phone'] as String? ?? '').isNotEmpty
                                    ? worker['phone'] as String
                                    : (cachedUser['phone'] as String? ?? '');
                                _makeCall(phone);
                              },
                              icon: const Icon(Icons.call_rounded),
                              label: Text('Call ${worker['name'] ?? 'Worker'}'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                textStyle: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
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
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _fetchWorkerReviews(String workerId) async {
    if (workerId.startsWith('mock_')) {
      await Future.delayed(const Duration(milliseconds: 150)); // simulate slight database latency
      return [
        {
          'id': 'rev_${workerId}_1',
          'reviewer_id': 'u_mock_1',
          'reviewee_id': workerId,
          'rating': 5,
          'comment': 'Awesome work! Came on time and did the job very professionally.',
          'created_at': DateTime.now().subtract(const Duration(days: 3)).toUtc().toIso8601String(),
          'reviewer': {'name': 'Arjun Mehta'}
        },
        {
          'id': 'rev_${workerId}_2',
          'reviewer_id': 'u_mock_2',
          'reviewee_id': workerId,
          'rating': 4,
          'comment': 'Quick and reliable service. Rates were very reasonable.',
          'created_at': DateTime.now().subtract(const Duration(days: 8)).toUtc().toIso8601String(),
          'reviewer': {'name': 'Sneha Reddy'}
        }
      ];
    }

    try {
      final response = await SupabaseConfig.client
          .from('reviews')
          .select('*, reviewer:users!reviewer_id(name)')
          .eq('reviewee_id', workerId)
          .order('created_at', ascending: false)
          .limit(5);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('[WorkerListScreen] _fetchWorkerReviews error: $e');
      return [];
    }
  }

  Widget _buildDetailStatCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEFF3F8)),
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: const Color(0xFF0F172A),
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: const Color(0xFF64748B),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String detail) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF64748B), size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            detail,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              color: const Color(0xFF334155),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _WorkerCard extends StatefulWidget {
  final Map<String, dynamic> worker;
  final Map<String, dynamic> userData;
  final VoidCallback onTap;
  final VoidCallback onCall;

  const _WorkerCard({
    super.key,
    required this.worker,
    required this.userData,
    required this.onTap,
    required this.onCall,
  });

  @override
  State<_WorkerCard> createState() => _WorkerCardState();
}

class _WorkerCardState extends State<_WorkerCard> with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  bool _isHovered = false;
  late final PageController _slideController;
  late final AnimationController _pulseController;
  Timer? _slideTimer;
  int _slideIndex = 0;

  @override
  void initState() {
    super.initState();
    final initial = (widget.worker['id']?.hashCode ?? 0).abs() % 3;
    _slideIndex = initial;
    _slideController = PageController(initialPage: initial);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _startSlideTimer();
  }

  void _startSlideTimer() {
    _slideTimer?.cancel();
    _slideTimer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
      if (!mounted || _isHovered) return;
      final next = (_slideIndex + 1) % 3;
      if (_slideController.hasClients) {
        _slideController.animateToPage(
          next,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _slideController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  ({Color start, Color end, Color accent}) _resolveCategoryPalette(String cat) {
    final lower = cat.toLowerCase();
    if (lower.contains('electr') || lower.contains('mcb') || lower.contains('fan')) {
      return (
        start: const Color(0xFFEA580C),
        end: const Color(0xFFD97706),
        accent: const Color(0xFFEA580C),
      );
    }
    if (lower.contains('plumb') || lower.contains('water') || lower.contains('pipe') || lower.contains('ro')) {
      return (
        start: const Color(0xFF047857),
        end: const Color(0xFF059669),
        accent: const Color(0xFF059669),
      );
    }
    if (lower.contains('ac') || lower.contains('cool') || lower.contains('fridge') || lower.contains('refrigerator')) {
      return (
        start: const Color(0xFF0369A1),
        end: const Color(0xFF0284C7),
        accent: const Color(0xFF0284C7),
      );
    }
    if (lower.contains('laptop') || lower.contains('phone') || lower.contains('mobile')) {
      return (
        start: const Color(0xFF3730A3),
        end: const Color(0xFF4F46E5),
        accent: const Color(0xFF4F46E5),
      );
    }
    if (lower.contains('carpent') || lower.contains('stove') || lower.contains('paint')) {
      return (
        start: const Color(0xFFB45309),
        end: const Color(0xFFD97706),
        accent: const Color(0xFFB45309),
      );
    }
    return (
      start: const Color(0xFF0F172A),
      end: const Color(0xFF334155),
      accent: const Color(0xFF0F172A),
    );
  }

  IconData _resolveCategoryIcon(String cat) {
    final lower = cat.toLowerCase();
    if (lower.contains('ro') || lower.contains('purifier') || lower.contains('water')) {
      return Icons.water_drop_rounded;
    }
    if (lower.contains('refrigerator') || lower.contains('fridge') || lower.contains('ac')) {
      return Icons.ac_unit_rounded;
    }
    if (lower.contains('electr')) return Icons.bolt_rounded;
    if (lower.contains('plumb')) return Icons.plumbing_rounded;
    if (lower.contains('laptop')) return Icons.laptop_mac_rounded;
    if (lower.contains('phone') || lower.contains('mobile')) return Icons.smartphone_rounded;
    if (lower.contains('carpent')) return Icons.carpenter_rounded;
    if (lower.contains('paint')) return Icons.format_paint_rounded;
    if (lower.contains('clean')) return Icons.cleaning_services_rounded;
    return Icons.handyman_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.worker['name'] ?? 'Expert';
    final area = widget.worker['area'] ?? 'N/A';
    final skills = List<String>.from(widget.worker['skills'] as List? ?? []);
    final int jobs = widget.worker['total_jobs'] ?? widget.worker['totalJobsCompleted'] ?? widget.worker['completed_jobs'] ?? 0;
    final rawRating = widget.worker['rating'];
    final double? rating = (rawRating != null && jobs > 0) ? (double.tryParse(rawRating.toString())) : null;
    final exp = widget.worker['experience'] ?? '5+ years';
    final rate = widget.worker['hourly_rate'] ?? widget.worker['rate_per_hour'] ?? 200;
    final etaMins = widget.worker['eta_mins'] ?? 15;
    final isAvailable = widget.worker['is_available'] == true || widget.worker['availability_status'] == 'online' || widget.worker['is_online'] == true;
    final specialities = List<String>.from(widget.worker['specialities'] as List? ?? []);
    final category = widget.worker['category'] ?? widget.worker['work_category'];
    final categoryText = (category != null && category.toString().trim().isNotEmpty)
        ? category.toString().replaceAll('_', ' ')
        : (specialities.isNotEmpty
            ? specialities.first
            : (skills.isNotEmpty ? skills.first : 'Worker'));

    final initials = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'W';
    final scale = _isPressed ? 0.985 : (_isHovered ? 1.032 : 1.0);
    final catIcon = _resolveCategoryIcon(categoryText);
    final palette = _resolveCategoryPalette(categoryText);
    final ratingLabel = rating != null ? rating.toStringAsFixed(1) : 'New';
    final jobsLabel = jobs > 0 ? '($jobs jobs)' : '(New)';

    return RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, _isHovered ? -6.0 : 0.0, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _isHovered ? Colors.white.withValues(alpha: 0.96) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isHovered
                    ? palette.accent
                    : const Color(0xFFE2E8F0),
                width: _isHovered ? 2.0 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isHovered
                      ? palette.accent.withValues(alpha: 0.28)
                      : const Color(0x080F172A),
                  blurRadius: _isHovered ? 30 : 12,
                  spreadRadius: _isHovered ? 2 : 0,
                  offset: Offset(0, _isHovered ? 12 : 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Rich Vibrant 3-Slide Designer Stage (Zero AI/human photos)
                Container(
                  height: 146,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [palette.start, palette.end],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      // Subtle decorative radial highlights
                      Positioned(
                        top: -36,
                        right: -24,
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -44,
                        left: -20,
                        child: Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),

                      // Hover Glass Blur Highlight Overlay (mounted only while hovered to avoid idle saveLayer overhead)
                      if (_isHovered)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.24),
                                      Colors.white.withValues(alpha: 0.06),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    width: 1.2,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 3-Slide Interactive & Auto-Animating Showcase
                      PageView(
                        controller: _slideController,
                        onPageChanged: (idx) {
                          if (mounted) setState(() => _slideIndex = idx);
                        },
                        children: [
                          // Slide 1: Live Dispatch & Breathing Category Icon Core
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, _) {
                                  final t = _pulseController.value;
                                  return Container(
                                    width: 82 + (t * 20),
                                    height: 82 + (t * 20),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.34 - (t * 0.22)),
                                        width: 1.6,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              AnimatedScale(
                                scale: _isHovered ? 1.08 : 1.0,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.20),
                                    borderRadius: BorderRadius.circular(17),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.45),
                                      width: 1.4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.16),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(catIcon, color: Colors.white, size: 29),
                                ),
                              ),
                            ],
                          ),

                          // Slide 2: Verified Trust & Track Record
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 52),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.20),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.star_rounded, color: Color(0xFFFDE047), size: 15),
                                            const SizedBox(width: 4),
                                            Text(
                                              '$ratingLabel Rated',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.20),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                                        ),
                                        child: Text(
                                          '$jobs+ Jobs',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.verified_user_rounded, size: 13, color: Color(0xFFA7F3D0)),
                                        const SizedBox(width: 5),
                                        Text(
                                          'KYC & Skill Verified Pro',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Slide 3: Transparent Pricing & Doorstep Guarantee
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 52),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.16),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      '₹$rate/hr • Zero Visit Fee',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: palette.accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.shield_outlined, size: 13, color: Colors.white),
                                      const SizedBox(width: 4),
                                      Text(
                                        '30-Day Service Warranty • ${etaMins}m ETA',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white.withValues(alpha: 0.94),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Bottom-center: Interactive 3-Slide Pill Indicator
                      Positioned(
                        bottom: 10,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (i) {
                            final active = _slideIndex == i;
                            return GestureDetector(
                              onTap: () {
                                _slideController.animateToPage(
                                  i,
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: active ? 18 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: active ? Colors.white : Colors.white.withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      // Top-left: Online status + Category pill
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x180F172A),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: isAvailable ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(catIcon, size: 12, color: palette.accent),
                              const SizedBox(width: 4),
                              Text(
                                categoryText,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Top-right: Quick Call button
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Tooltip(
                          message: 'Call $name',
                          child: InkWell(
                          onTap: widget.onCall,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x180F172A),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Icon(Icons.call_rounded, color: palette.accent, size: 16),
                          ),
                        ),
                      ),
                      ),
                      // Bottom-left: Monogram initials badge
                      Positioned(
                        bottom: 10,
                        left: 10,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x180F172A),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initials,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: palette.accent,
                            ),
                          ),
                        ),
                      ),
                      // Bottom-right: Floating White "Book / ₹rate/hr" Pill
                      Positioned(
                        bottom: 10,
                        right: 10,
                        child: Tooltip(
                          message: 'View profile & book',
                          child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          elevation: 3,
                          shadowColor: const Color(0x280F172A),
                          child: InkWell(
                            onTap: widget.onTap,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Book',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: palette.accent,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    '₹$rate/hr',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF475569),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Line 1: Worker Name + Verification Badges
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildVerificationStages(widget.worker, size: 12),
                  ],
                ),
                const SizedBox(height: 4),

                // Line 2: ★ 4.9 (133 jobs) • 15 MINS
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFF0F172A), size: 15),
                    const SizedBox(width: 4),
                    Text(
                      '$ratingLabel $jobsLabel',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '•',
                      style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$etaMins MINS',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF059669),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Line 3: Experience • Locality
                Text(
                  '$exp exp • $area',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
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
    );
  }
}

Widget _buildVerificationStages(Map<String, dynamic> worker, {double size = 14}) {
  final phone = worker['phone_verified'] == true;
  final identity = worker['identity_verified'] == true || worker['id_verified'] == true || worker['isVerified'] == true;
  final skill = worker['skill_verified'] == true;

  if (!phone && !identity && !skill) return const SizedBox.shrink();

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (phone) ...[
        Container(
          margin: const EdgeInsets.only(right: 4),
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            color: Color(0xFFF0FDF4),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.phone_android_rounded, color: const Color(0xFF16A34A), size: size),
        ),
      ],
      if (identity) ...[
        Container(
          margin: const EdgeInsets.only(right: 4),
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            color: Color(0xFFE8F5E9),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.verified_user_rounded, color: const Color(0xFF15803D), size: size),
        ),
      ],
      if (skill) ...[
        Container(
          margin: const EdgeInsets.only(right: 4),
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF8E1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.star_rounded, color: const Color(0xFFB45309), size: size),
        ),
      ],
    ],
  );
}

Widget _buildVerificationChip(String label, bool isVerified, IconData icon, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: isVerified ? color.withValues(alpha: 0.08) : const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: isVerified ? color.withValues(alpha: 0.2) : const Color(0xFFE2E8F0),
        width: 1,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 12,
          color: isVerified ? color : const Color(0xFF94A3B8),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: isVerified ? color : const Color(0xFF64748B),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}
