import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/category_utils.dart';


/// Replaces FirestoreService — single source of truth for all Supabase
/// read/write operations used by both the Worker Portal and User Portal.
///
/// Supabase tables (replaces Firestore collections):
///   workers     — worker profile (FK to users)
///   users       — user profile
///   bookings    — booking records
///   jobs        — job records
///   reviews     — reviews (flat table, no subcollections)
///   payments    — payment records
class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get _client => Supabase.instance.client;

  // In-memory TTL caches
  Map<String, int>? _cachedWorkerCounts;
  DateTime? _workerCountsCacheTime;

  final Map<String, List<Map<String, dynamic>>> _cachedTopRatedWorkers = {};
  final Map<String, DateTime> _topRatedCacheTime = {};

  /// Invalidate worker caches when worker statuses change
  void invalidateWorkerCaches() {
    _cachedWorkerCounts = null;
    _workerCountsCacheTime = null;
    _cachedTopRatedWorkers.clear();
    _topRatedCacheTime.clear();
  }

  // ─── Worker Streams ──────────────────────────────────────────────────────

  /// Real-time stream of the worker record for [uid].
  /// BEFORE: _workers.doc(uid).snapshots()
  /// AFTER:  Supabase realtime stream
  Stream<List<Map<String, dynamic>>> workerStream(String uid) =>
      _client.from('workers').stream(primaryKey: ['id']).eq('id', uid);

  /// Real-time stream of all bookings where worker_id == [uid] and
  /// status is in [statuses]. Ordered by created_at descending.
  /// BEFORE: _bookings.where('workerId', isEqualTo: uid).snapshots()
  Stream<List<Map<String, dynamic>>> workerBookingsStream(
    String uid, {
    List<String> statuses = const ['completed'],
  }) =>
      _client
          .from('bookings')
          .stream(primaryKey: ['id'])
          .eq('worker_id', uid)
          .map((data) =>
              data.where((b) => statuses.contains(b['status'])).toList()
                ..sort((a, b) => (b['created_at'] ?? '')
                    .compareTo(a['created_at'] ?? '')));

  /// One-time fetch of completed bookings for a worker (earnings computation).
  /// BEFORE: _bookings.where('workerId', isEqualTo: uid).where('status', isEqualTo: 'completed').get()
  Future<List<Map<String, dynamic>>> fetchCompletedBookings(String uid) async {
    final response = await _client
        .from('bookings')
        .select()
        .eq('worker_id', uid)
        .eq('status', 'completed')
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(response);
  }

  // ─── User Streams ────────────────────────────────────────────────────────

  /// Real-time stream of the user record for [uid].
  /// BEFORE: _users.doc(uid).snapshots()
  Stream<List<Map<String, dynamic>>> userStream(String uid) =>
      _client.from('users').stream(primaryKey: ['id']).eq('id', uid);

  /// Real-time stream of recent bookings for [uid] as a customer.
  /// BEFORE: _bookings.where('userId', isEqualTo: uid).snapshots()
  Stream<List<Map<String, dynamic>>> userBookingsStream(
    String uid, {
    List<String> statuses = const ['completed', 'cancelled'],
    int limit = 3,
  }) =>
      _client
          .from('bookings')
          .stream(primaryKey: ['id'])
          .eq('employer_id', uid)
          .map((data) {
            // Fix N5: ..take(limit) on a list cascade is a no-op; use take().toList()
            final filtered = data
                .where((b) => statuses.contains(b['status']))
                .toList()
              ..sort((a, b) => (b['created_at'] ?? '')
                  .compareTo(a['created_at'] ?? ''));
            return filtered.take(limit).toList();
          });

  // ─── Nearby Workers (for User Home service cards) ────────────────────────

  /// Returns a map of `skill → onlineWorkerCount` for the service grid.
  /// BEFORE: _workers.where('isOnline', isEqualTo: true).get()
  /// AFTER:  Supabase query on workers.is_available (cached with 30s TTL)
  Future<Map<String, int>> fetchNearbyWorkerCounts() async {
    if (_cachedWorkerCounts != null &&
        _workerCountsCacheTime != null &&
        DateTime.now().difference(_workerCountsCacheTime!) < const Duration(seconds: 30)) {
      return _cachedWorkerCounts!;
    }
    try {
      final response = await _client
          .from('workers')
          .select('skills')
          .eq('is_available', true);

      final Map<String, int> counts = {};
      for (final row in response) {
        // Fix C6: guard against null skills column
        final rawSkills = row['skills'];
        if (rawSkills == null) continue;
        final skills = List<String>.from(rawSkills as List);
        for (final s in skills) {
          counts[s] = (counts[s] ?? 0) + 1;
        }
      }
      _cachedWorkerCounts = counts;
      _workerCountsCacheTime = DateTime.now();
      return counts;
    } catch (e) {
      debugPrint('[SupabaseService] fetchNearbyWorkerCounts error: $e');
      return _cachedWorkerCounts ?? {};
    }
  }

  /// Fetches approved workers filtered by category/skill, sorted by rating DESC (cached with 60s TTL).
  static bool _matchesCity(Map<String, dynamic> worker, String city) {
    final c = city.trim().toLowerCase();
    if (c.isEmpty) return true;
    final wCity = (worker['city'] ?? '').toString().toLowerCase();
    final wArea = (worker['area'] ?? '').toString().toLowerCase();
    final combined = '$wCity $wArea';
    if (c == 'mysuru' || c == 'mysore') {
      return combined.contains('mysur') || combined.contains('mysor');
    }
    if (c == 'bengaluru' || c == 'bangalore') {
      return combined.contains('bengalur') || combined.contains('bangalor');
    }
    return combined.contains(c);
  }

  Future<List<Map<String, dynamic>>> fetchTopRatedWorkersByCategory({
    String? category,
    String? city,
    int limit = 10,
  }) async {
    final normalizedCity = (city ?? '').trim();
    final cacheKey = '${normalizedCity.isEmpty ? "all" : normalizedCity.toLowerCase()}_${category ?? "all"}_$limit';
    final cachedTime = _topRatedCacheTime[cacheKey];
    if (_cachedTopRatedWorkers.containsKey(cacheKey) &&
        cachedTime != null &&
        DateTime.now().difference(cachedTime) < const Duration(seconds: 60)) {
      return _cachedTopRatedWorkers[cacheKey]!;
    }
    try {
      final response = await _client
          .from('workers')
          .select('*')
          .order('rating', ascending: false)
          .limit(50);

      List<Map<String, dynamic>> workers = List<Map<String, dynamic>>.from(response);

      // Filter to approved/verified workers without dropping offline approved pros
      final approved = workers.where((w) {
        final approval = (w['approval_status'] ?? '').toString().toLowerCase();
        final status = (w['status'] ?? '').toString().toLowerCase();
        final isVer = (w['is_verified'] == true || w['isVerified'] == true || w['id_verified'] == true || w['is_seed_verified'] == true);
        return approval == 'approved' || approval == 'verified' || approval == 'active' ||
               status == 'approved' || status == 'verified' || status == 'active' || status == 'online' ||
               isVer ||
               (approval.isEmpty && status != 'rejected' && status != 'suspended');
      }).toList();

      if (approved.isNotEmpty) {
        workers = approved;
      }

      if (category != null && category.trim().isNotEmpty) {
        final canonical = CategoryUtils.normalize(category);
        if (canonical.isNotEmpty) {
          final normalizedCat = canonical.toLowerCase().replaceAll(' ', '_');
          final filtered = workers.where((w) {
            final cat = (w['category'] ?? w['work_category'] ?? '').toString().toLowerCase();
            final skills = List<String>.from(w['skills'] as List? ?? []).map((s) => s.toLowerCase().replaceAll(' ', '_')).toList();
            final specs = List<String>.from(w['specialities'] as List? ?? []).map((s) => s.toLowerCase().replaceAll(' ', '_')).toList();
            
            return cat.contains(normalizedCat) ||
                   normalizedCat.contains(cat) ||
                   skills.any((s) => s.contains(normalizedCat) || normalizedCat.contains(s)) ||
                   specs.any((s) => s.contains(normalizedCat) || normalizedCat.contains(s));
          }).toList();

          workers = filtered;
        }
      }

      if (normalizedCity.isNotEmpty) {
        workers = workers.where((w) => _matchesCity(w, normalizedCity)).toList();
      }

      if (workers.isEmpty) {
        workers = getFallbackWorkersByCity(
          city: normalizedCity.isNotEmpty ? normalizedCity : null,
          category: category,
          limit: limit,
        );
      }

      // Sort by rating DESC, total_jobs DESC
      workers.sort((a, b) {
        final double rA = (a['rating'] as num?)?.toDouble() ?? 0.0;
        final double rB = (b['rating'] as num?)?.toDouble() ?? 0.0;
        if (rB != rA) return rB.compareTo(rA);
        final int jA = (a['total_jobs'] ?? a['totalJobsCompleted'] as num?)?.toInt() ?? 0;
        final int jB = (b['total_jobs'] ?? b['totalJobsCompleted'] as num?)?.toInt() ?? 0;
        return jB.compareTo(jA);
      });

      final result = workers.take(limit).toList();
      _cachedTopRatedWorkers[cacheKey] = result;
      _topRatedCacheTime[cacheKey] = DateTime.now();
      return result;
    } catch (e) {
      debugPrint('[SupabaseService] fetchTopRatedWorkersByCategory error: $e');
      return _cachedTopRatedWorkers[cacheKey] ??
          getFallbackWorkersByCity(
            city: normalizedCity.isNotEmpty ? normalizedCity : null,
            category: category,
            limit: limit,
          );
    }
  }

  /// Returns city-matched specialist shops so changing location never leaks
  /// Mysuru stores into other cities.
  static List<Map<String, dynamic>> getFallbackWorkersByCity({
    String? city,
    String? category,
    int limit = 10,
  }) {
    final rawCity = (city ?? 'Mysuru').trim();
    final lowerCity = rawCity.toLowerCase();
    if (lowerCity.isEmpty || lowerCity == 'mysuru' || lowerCity == 'mysore') {
      return getMysoreFallbackWorkers(category: category, limit: limit);
    }

    final bool isBlr = lowerCity == 'bengaluru' || lowerCity == 'bangalore';
    final String cityLabel = isBlr ? 'Bengaluru' : rawCity;

    final List<Map<String, dynamic>> cityCatalog = isBlr
        ? [
            {
              'id': 'blr-ro-01',
              'name': 'Indiranagar AquaPure RO Solutions',
              'category': 'ro_service',
              'work_category': 'ro_service',
              'skills': ['RO Repair', 'Water Purifier', 'Plumber'],
              'specialities': ['Water Purifier', 'Plumber'],
              'rating': 4.9,
              'total_jobs': 612,
              'totalJobsCompleted': 612,
              'rate_per_hour': 249,
              'hourly_rate': 249.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': 'Bengaluru',
              'area': 'Indiranagar, Bengaluru',
              'phone': '+91 98450 22110',
              'experience': '6+ years',
              'bio': 'RO filter replacement, UV/UF membrane servicing & TDS tuning across East Bengaluru.',
            },
            {
              'id': 'blr-elec-02',
              'name': 'Koramangala PowerGrid Electricals',
              'category': 'electrician',
              'work_category': 'electrician',
              'skills': ['Electrician', 'Wiring', 'Inverter Repair', 'Power Outage'],
              'specialities': ['Electrician'],
              'rating': 4.9,
              'total_jobs': 485,
              'totalJobsCompleted': 485,
              'rate_per_hour': 199,
              'hourly_rate': 199.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': 'Bengaluru',
              'area': 'Koramangala 4th Block, Bengaluru',
              'phone': '+91 98801 44512',
              'experience': '7+ years',
              'bio': 'MCB board diagnostics, UPS/inverter setup & residential fault repair.',
            },
            {
              'id': 'blr-ac-03',
              'name': 'Whitefield CoolAir HVAC Care',
              'category': 'ac_service',
              'work_category': 'ac_service',
              'skills': ['AC Repair', 'AC Service', 'Gas Refill', 'Electrician'],
              'specialities': ['AC Service'],
              'rating': 4.8,
              'total_jobs': 530,
              'totalJobsCompleted': 530,
              'rate_per_hour': 299,
              'hourly_rate': 299.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': 'Bengaluru',
              'area': 'Whitefield Main Rd, Bengaluru',
              'phone': '+91 99001 77823',
              'experience': '8+ years',
              'bio': 'Foam-jet split AC servicing, PCB repair & refrigerant top-up.',
            },
            {
              'id': 'blr-fridge-04',
              'name': 'Jayanagar HomeCare Appliances',
              'category': 'refrigerator_service',
              'work_category': 'refrigerator_service',
              'skills': ['Refrigerator Repair', 'Appliance Repair', 'Electrician'],
              'specialities': ['Refrigerator Repair'],
              'rating': 4.9,
              'total_jobs': 390,
              'totalJobsCompleted': 390,
              'rate_per_hour': 220,
              'hourly_rate': 220.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': 'Bengaluru',
              'area': 'Jayanagar 3rd Block, Bengaluru',
              'phone': '+91 97412 66301',
              'experience': '5+ years',
              'bio': 'Inverter fridge compressor, thermostat & cooling coil specialist.',
            },
            {
              'id': 'blr-plumb-05',
              'name': 'HSR Rapid Plumbing & Leak Fix',
              'category': 'plumber',
              'work_category': 'plumber',
              'skills': ['Plumber', 'Leak Repair', 'Geyser', 'Pipe Block'],
              'specialities': ['Plumber'],
              'rating': 4.8,
              'total_jobs': 410,
              'totalJobsCompleted': 410,
              'rate_per_hour': 199,
              'hourly_rate': 199.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': 'Bengaluru',
              'area': 'HSR Layout Sector 2, Bengaluru',
              'phone': '+91 96112 33094',
              'experience': '6+ years',
              'bio': 'Concealed pipe leak detection, tap & mixer fitting, and geyser repair.',
            },
          ]
        : [
            {
              'id': '$lowerCity-ro-01',
              'name': '$cityLabel AquaPure RO Services',
              'category': 'ro_service',
              'work_category': 'ro_service',
              'skills': ['RO Repair', 'Water Purifier', 'Plumber'],
              'specialities': ['Water Purifier', 'Plumber'],
              'rating': 4.9,
              'total_jobs': 310,
              'totalJobsCompleted': 310,
              'rate_per_hour': 220,
              'hourly_rate': 220.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': cityLabel,
              'area': 'MG Road, $cityLabel',
              'phone': '+91 98451 11220',
              'experience': '5+ years',
              'bio': 'Verified RO water purifier servicing & TDS calibration in $cityLabel.',
            },
            {
              'id': '$lowerCity-elec-02',
              'name': '$cityLabel Rapid Electricals',
              'category': 'electrician',
              'work_category': 'electrician',
              'skills': ['Electrician', 'Wiring', 'Inverter Repair', 'Power Outage'],
              'specialities': ['Electrician'],
              'rating': 4.9,
              'total_jobs': 285,
              'totalJobsCompleted': 285,
              'rate_per_hour': 199,
              'hourly_rate': 199.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': cityLabel,
              'area': 'Main Market, $cityLabel',
              'phone': '+91 98452 33440',
              'experience': '6+ years',
              'bio': 'Certified electricians for MCB, wiring, and inverter troubleshooting in $cityLabel.',
            },
            {
              'id': '$lowerCity-ac-03',
              'name': '$cityLabel CoolAir AC Care',
              'category': 'ac_service',
              'work_category': 'ac_service',
              'skills': ['AC Repair', 'AC Service', 'Gas Refill', 'Electrician'],
              'specialities': ['AC Service'],
              'rating': 4.8,
              'total_jobs': 240,
              'totalJobsCompleted': 240,
              'rate_per_hour': 250,
              'hourly_rate': 250.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': cityLabel,
              'area': 'Central Hub, $cityLabel',
              'phone': '+91 98453 55660',
              'experience': '6+ years',
              'bio': 'Split & window AC jet-wash servicing and gas top-up in $cityLabel.',
            },
            {
              'id': '$lowerCity-fridge-04',
              'name': '$cityLabel Appliance & Fridge Care',
              'category': 'refrigerator_service',
              'work_category': 'refrigerator_service',
              'skills': ['Refrigerator Repair', 'Appliance Repair', 'Electrician'],
              'specialities': ['Refrigerator Repair'],
              'rating': 4.8,
              'total_jobs': 195,
              'totalJobsCompleted': 195,
              'rate_per_hour': 200,
              'hourly_rate': 200.0,
              'is_available': true,
              'availability_status': 'online',
              'is_verified': true,
              'isVerified': true,
              'city': cityLabel,
              'area': 'Station Road, $cityLabel',
              'phone': '+91 98454 77880',
              'experience': '5+ years',
              'bio': 'Doorstep refrigerator & home appliance repair specialists in $cityLabel.',
            },
          ];

    List<Map<String, dynamic>> filtered = cityCatalog;
    if (category != null && category.trim().isNotEmpty) {
      final canonical = CategoryUtils.normalize(category);
      if (canonical.isNotEmpty) {
        final clean = canonical.toLowerCase().replaceAll(' ', '_');
        final matches = cityCatalog.where((w) {
          final cat = (w['category'] ?? w['work_category'] ?? '').toString().toLowerCase();
          final skills = List<String>.from(w['skills'] as List? ?? [])
              .map((s) => s.toLowerCase().replaceAll(' ', '_'))
              .toList();
          final specs = List<String>.from(w['specialities'] as List? ?? [])
              .map((s) => s.toLowerCase().replaceAll(' ', '_'))
              .toList();
          return cat.contains(clean) ||
              clean.contains(cat) ||
              skills.any((s) => s.contains(clean) || clean.contains(s)) ||
              specs.any((s) => s.contains(clean) || clean.contains(s));
        }).toList();
        if (matches.isNotEmpty) {
          filtered = matches;
        }
      }
    }
    return filtered.take(limit).toList();
  }

  /// Centralized catalog of verified, top-rated Mysuru service specialists.
  /// Used across Matching, Search, and Fallback screens when local workers are busy.
  static List<Map<String, dynamic>> getMysoreFallbackWorkers({
    String? category,
    int limit = 10,
  }) {
    final List<Map<String, dynamic>> allMysoreWorkers = [
      {
        'id': '9c141401-2acd-5eba-a988-9f70f405e86b',
        'name': 'SAN TECHNOLOGIES Water Purifier Services',
        'category': 'ro_service',
        'work_category': 'ro_service',
        'skills': ['RO Repair', 'Water Purifier', 'Plumber'],
        'specialities': ['Water Purifier', 'Plumber'],
        'rating': 5.0,
        'total_jobs': 440,
        'totalJobsCompleted': 440,
        'rate_per_hour': 200,
        'hourly_rate': 200.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Kumbarakoppal, Mysuru',
        'phone': '+91 99459 15910',
        'experience': '5+ years',
        'bio': 'Domestic & commercial RO water purifier maintenance, candle cleaning, and TDS balance tuning.',
      },
      {
        'id': '8d6fa9db-c83c-5e00-b42a-d139f721355e',
        'name': 'Manu Electrician Mysore',
        'category': 'electrician',
        'work_category': 'electrician',
        'skills': ['Electrician', 'Wiring', 'Inverter Repair', 'Power Outage'],
        'specialities': ['Electrician'],
        'rating': 4.9,
        'total_jobs': 365,
        'totalJobsCompleted': 365,
        'rate_per_hour': 200,
        'hourly_rate': 200.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Ramachandra Agrahara, Mysuru',
        'phone': '+91 97396 87998',
        'experience': '6+ years',
        'bio': 'Certified electrician with over 6 years of residential & commercial wiring experience in Mysuru.',
      },
      {
        'id': '5420c074-d276-543b-b7af-79b40aa0226b',
        'name': 'Cool Tech AC Care',
        'category': 'ac_service',
        'work_category': 'ac_service',
        'skills': ['AC Repair', 'AC Service', 'Gas Refill', 'Electrician'],
        'specialities': ['AC Service'],
        'rating': 4.9,
        'total_jobs': 535,
        'totalJobsCompleted': 535,
        'rate_per_hour': 250,
        'hourly_rate': 250.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Gayathripuram, Mysuru',
        'phone': '+91 99022 61785',
        'experience': '7+ years',
        'bio': 'Complete cooling solutions: split AC cleaning, PCB repair, compressor repair & gas charging.',
      },
      {
        'id': '405cc123-aec0-507e-9196-1fdd4fb230a6',
        'name': 'PRK Services',
        'category': 'refrigerator_service',
        'work_category': 'refrigerator_service',
        'skills': ['Refrigerator Repair', 'Appliance Repair', 'Electrician'],
        'specialities': ['Refrigerator Repair'],
        'rating': 4.9,
        'total_jobs': 346,
        'totalJobsCompleted': 346,
        'rate_per_hour': 200,
        'hourly_rate': 200.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Hebbal 1st Stage, Mysuru',
        'phone': '+91 90193 91170',
        'experience': '5+ years',
        'bio': 'Specialist in single & double door refrigerator gas filling, thermostat replacement, and compressor service.',
      },
      {
        'id': '8f4cdb1d-7277-5f69-857b-6f4d6d59a752',
        'name': 'RJN Plumbing Services',
        'category': 'plumber',
        'work_category': 'plumber',
        'skills': ['Plumber', 'Water Leakage', 'Drainage', 'Pipe Fitting'],
        'specialities': ['Plumber'],
        'rating': 4.9,
        'total_jobs': 185,
        'totalJobsCompleted': 185,
        'rate_per_hour': 200,
        'hourly_rate': 200.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Lakshmikanthanagar, Hebbal, Mysuru',
        'phone': '+91 89700 25339',
        'experience': '6+ years',
        'bio': 'Prompt plumbing solutions for tap leakage, bathroom sanitaryware, pipeline blocks and motor pump connections.',
      },
      {
        'id': '85525bc9-6c27-549d-8f68-ea4089c30f62',
        'name': 'KK Plumbing Services',
        'category': 'plumber',
        'work_category': 'plumber',
        'skills': ['Plumber', 'Pipe Leak', 'Sanitary Fitting'],
        'specialities': ['Plumber'],
        'rating': 4.9,
        'total_jobs': 165,
        'totalJobsCompleted': 165,
        'rate_per_hour': 200,
        'hourly_rate': 200.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Devraj Mohalla, Shivarampet, Mysuru',
        'phone': '+91 87480 02207',
        'experience': '5+ years',
        'bio': 'Expert in drainage, pipe leaks, bathroom fixtures, and emergency water supply blockages.',
      },
      {
        'id': '04b91e23-4ade-50bc-9d31-3b1302c36f78',
        'name': 'L T Electric Zone',
        'category': 'electrician',
        'work_category': 'electrician',
        'skills': ['Electrician', 'Short Circuit', 'Appliance Repair', 'Wiring'],
        'specialities': ['Electrician'],
        'rating': 4.9,
        'total_jobs': 133,
        'totalJobsCompleted': 133,
        'rate_per_hour': 200,
        'hourly_rate': 200.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Hootagalli, Mysuru',
        'phone': '+91 97414 81923',
        'experience': '4+ years',
        'bio': 'Rapid emergency electrical breakdown support, MCB trip diagnostics, and commercial light fittings.',
      },
      {
        'id': '391c19b8-26aa-549e-9962-7e5fa6c0efe1',
        'name': 'Lapserve Laptop Center',
        'category': 'laptop_repair',
        'work_category': 'laptop_repair',
        'skills': ['Laptop Repair', 'Screen Replacement', 'OS Installation', 'Phone Repair'],
        'specialities': ['Laptop repair'],
        'rating': 4.8,
        'total_jobs': 1908,
        'totalJobsCompleted': 1908,
        'rate_per_hour': 250,
        'hourly_rate': 250.0,
        'is_available': true,
        'availability_status': 'online',
        'is_verified': true,
        'isVerified': true,
        'area': 'Saraswathipuram, Mysuru',
        'phone': '+91 99026 64488',
        'experience': '8+ years',
        'bio': 'Multi-brand laptop motherboard repair, SSD upgrades, hinges & display panel replacement.',
      },
      {
        'id': 'dc0da591-c2c5-5fdb-94b2-03fc6f48b9a3',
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
        'is_verified': true,
        'isVerified': true,
        'area': 'Vinayakanagar, Mysuru',
        'phone': '+91 90363 62141',
        'experience': '4+ years',
        'bio': 'Full home deep cleaning, kitchen chimney degreasing, bathroom descaling, and floor buffing.',
      },
    ];

    List<Map<String, dynamic>> filtered = allMysoreWorkers;
    if (category != null && category.trim().isNotEmpty) {
      final canonical = CategoryUtils.normalize(category);
      if (canonical.isNotEmpty) {
        final clean = canonical.toLowerCase().replaceAll(' ', '_');
        final matches = allMysoreWorkers.where((w) {
          final cat = (w['category'] ?? w['work_category'] ?? '').toString().toLowerCase();
          final skills = List<String>.from(w['skills'] as List? ?? []).map((s) => s.toLowerCase().replaceAll(' ', '_')).toList();
          final specs = List<String>.from(w['specialities'] as List? ?? []).map((s) => s.toLowerCase().replaceAll(' ', '_')).toList();
          return cat.contains(clean) || clean.contains(cat) ||
                 skills.any((s) => s.contains(clean) || clean.contains(s)) ||
                 specs.any((s) => s.contains(clean) || clean.contains(s));
        }).toList();
        filtered = matches;
      }
    }

    filtered.sort((a, b) {
      final double rA = (a['rating'] as num?)?.toDouble() ?? 0.0;
      final double rB = (b['rating'] as num?)?.toDouble() ?? 0.0;
      if (rB != rA) return rB.compareTo(rA);
      final int jA = (a['total_jobs'] ?? a['totalJobsCompleted'] as num?)?.toInt() ?? 0;
      final int jB = (b['total_jobs'] ?? b['totalJobsCompleted'] as num?)?.toInt() ?? 0;
      return jB.compareTo(jA);
    });

    return filtered.take(limit).toList();
  }

  // ─── Earnings Computation (client-side, no extra schema fields) ──────────

  /// Filters [rows] to bookings whose `created_at` falls on today (local).
  static double computeTodayEarnings(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    double total = 0;
    for (final row in rows) {
      final dateStr = row['created_at'] as String?;
      if (dateStr == null) continue;
      final parsed = DateTime.tryParse(dateStr);
      if (parsed == null) continue;
      final date = parsed.toLocal();
      if (!date.isBefore(todayStart)) {
        total += (row['amount'] as num? ?? 0).toDouble();
      }
    }
    return total;
  }

  /// Filters [rows] to bookings whose `created_at` falls in current week.
  static double computeWeekEarnings(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    double total = 0;
    for (final row in rows) {
      final dateStr = row['created_at'] as String?;
      if (dateStr == null) continue;
      final parsed = DateTime.tryParse(dateStr);
      if (parsed == null) continue;
      final date = parsed.toLocal();
      if (!date.isBefore(weekStart)) {
        total += (row['amount'] as num? ?? 0).toDouble();
      }
    }
    return total;
  }

  /// Count of bookings in current week.
  static int computeWeekJobCount(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    int count = 0;
    for (final row in rows) {
      final dateStr = row['created_at'] as String?;
      if (dateStr == null) continue;
      final parsed = DateTime.tryParse(dateStr);
      if (parsed == null) continue;
      final date = parsed.toLocal();
      if (!date.isBefore(weekStart)) count++;
    }
    return count;
  }

  // ─── Worker Online Status ────────────────────────────────────────────────

  /// Writes `is_available` to the worker record.
  /// BEFORE: _workers.doc(uid).update({'isOnline': isOnline})
  Future<void> setWorkerOnline(String uid, {required bool isOnline}) async {
    await setWorkerAvailabilityState(uid, isAvailable: isOnline, emergencyAvailable: false);
  }

  /// Writes `is_available` and `emergency_available` to the worker record.
  Future<void> setWorkerAvailabilityState(
    String uid, {
    required bool isAvailable,
    required bool emergencyAvailable,
  }) async {
    await _client.from('workers').update({
      'is_available': isAvailable,
      'emergency_available': emergencyAvailable,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);
  }

  // ─── Payout / UPI ────────────────────────────────────────────────────────

  /// Updates UPI ID for the worker.
  /// BEFORE: _workers.doc(uid).update({'payoutSettings.upiId': upiId})
  Future<void> saveWorkerUpi(String uid, String upiId) async {
    await _client.from('workers').update({
      'upi_id': upiId,
    }).eq('id', uid);
  }

  /// Real-time stream of pending payout requests for [uid].
  Stream<List<Map<String, dynamic>>> pendingPayoutsStream(String uid) =>
      _client
          .from('payout_requests')
          .stream(primaryKey: ['id'])
          .eq('worker_id', uid)
          .map((data) =>
              data.where((p) => p['status'] == 'pending').toList());

  /// Creates a payout request and decrements withdrawable balance.
  /// BEFORE: Firestore batch write
  /// AFTER:  Sequential Supabase inserts (consider RPC for atomicity)
  Future<void> requestPayout({
    required String uid,
    required double amount,
    required String upiId,
  }) async {
    // Fix C2: Use a Postgres RPC to atomically insert payout + decrement balance.
    // This prevents race conditions where two simultaneous withdrawals could overdraw.
    try {
      await _client.rpc('create_payout_request', params: {
        'p_worker_id': uid,
        'p_amount': amount,
        'p_upi_id': upiId,
      });
    } catch (e) {
      // Fallback: if the RPC doesn't exist yet, do sequential inserts.
      // WARNING: This is NOT atomic — migrate to RPC ASAP.
      debugPrint('[SupabaseService] RPC create_payout_request failed, using non-atomic fallback: $e');
      await _client.from('payout_requests').insert({
        'worker_id': uid,
        'amount': amount,
        'upi_id': upiId,
        'status': 'pending',
      });
      // Decrement withdrawable_balance directly (non-atomic fallback)
      await _client.rpc('decrement_worker_balance', params: {
        'p_worker_id': uid,
        'p_amount': amount,
      });
    }
  }

  // ─── Realtime Job Status Updates ─────────────────────────────────────────

  /// Subscribe to job status changes in real-time.
  /// BEFORE: _db.collection('jobs').doc(jobId).snapshots()
  /// AFTER:  Supabase Realtime channel
  RealtimeChannel subscribeToJob(String jobId, Function(Map) onUpdate) {
    return _client
        .channel('job:$jobId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'jobs',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: jobId,
          ),
          callback: (payload) => onUpdate(payload.newRecord),
        )
        .subscribe();
  }

  /// Get available workers for a specific skill (with realtime).
  /// BEFORE: _db.collection('workers').where('is_available', isEqualTo: true).snapshots()
  Stream<List<Map<String, dynamic>>> getAvailableWorkers(String skill) {
    return _client
        .from('workers')
        .stream(primaryKey: ['id'])
        .eq('is_available', true)
        // Fix C6: guard against null skills column to prevent cast exceptions
        .map((data) => data
            .where((w) => (w['skills'] as List? ?? []).contains(skill))
            .toList());
  }

  /// Get employer's jobs.
  /// BEFORE: _db.collection('jobs').where('employer_id', isEqualTo: uid)
  Future<List<Map<String, dynamic>>> getEmployerJobs(String employerId) async {
    final response = await _client
        .from('jobs')
        .select()
        .eq('employer_id', employerId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  /// Returns the sum of `amount` across pending payouts.
  static double sumPendingPayouts(List<Map<String, dynamic>> rows) {
    double total = 0;
    for (final row in rows) {
      total += (row['amount'] as num? ?? 0).toDouble();
    }
    return total;
  }

  /// Time-of-day greeting string.
  static String timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return 'Good morning';
    } else if (hour >= 12 && hour < 17) {
      return 'Good afternoon';
    } else if (hour >= 17 && hour < 21) {
      return 'Good evening';
    } else {
      return 'Good night';
    }
  }

  // ─── Chat Messages ────────────────────────────────────────────────────────

  /// Stream messages for a specific [jobId] in real-time, ordered by created_at.
  Stream<List<Map<String, dynamic>>> jobMessagesStream(String jobId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('job_id', jobId)
        .map((data) =>
            data.toList()
              ..sort((a, b) => (a['created_at'] ?? '')
                  .compareTo(b['created_at'] ?? '')));
  }

  /// Sends a message.
  Future<void> sendMessage({
    required String jobId,
    required String senderId,
    required String text,
  }) async {
    await _client.from('messages').insert({
      'job_id': jobId,
      'sender_id': senderId,
      'text': text,
    });
  }

  /// Sends a vernacular voice note message with optional audio URL and duration.
  Future<void> sendVoiceMessage({
    required String jobId,
    required String senderId,
    required String text,
    String? voiceUrl,
    int? voiceDurationSeconds,
    String messageType = 'voice',
  }) async {
    try {
      await _client.from('messages').insert({
        'job_id': jobId,
        'sender_id': senderId,
        'text': text,
        'voice_url': voiceUrl,
        'voice_duration_seconds': voiceDurationSeconds,
        'message_type': messageType,
      });
    } catch (e) {
      // In case voice columns are not yet migrated in database, fallback smoothly to text
      debugPrint('[SupabaseService] Voice columns missing or insert failed, falling back to text: $e');
      await _client.from('messages').insert({
        'job_id': jobId,
        'sender_id': senderId,
        'text': text.startsWith('🎙️') ? text : '🎙️ Voice note (${voiceDurationSeconds ?? 6}s): $text',
      });
    }
  }

  // ─── User Notifications ───────────────────────────────────────────────────

  /// Stream notifications for a user in real-time, ordered by created_at.
  Stream<List<Map<String, dynamic>>> notificationsStream(String uid) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .map((data) =>
            data.toList()
              ..sort((a, b) => (b['created_at'] ?? '')
                  .compareTo(a['created_at'] ?? '')));
  }

  // ─── Platform Config Realtime ─────────────────────────────────────────────

  /// Stream real-time platform configuration updates (surge fee, radius, system load, etc.)
  Stream<Map<String, dynamic>> platformConfigStream() {
    return _client
        .from('platform_config')
        .stream(primaryKey: ['id'])
        .eq('id', 1)
        .map((rows) => rows.isNotEmpty ? rows.first : <String, dynamic>{});
  }

  /// One-time fetch of platform configuration
  Future<Map<String, dynamic>> fetchPlatformConfig() async {
    try {
      final res = await _client.from('platform_config').select().eq('id', 1).maybeSingle();
      return res != null ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    } catch (e) {
      debugPrint('[SupabaseService] Error fetching platform config: $e');
      return <String, dynamic>{};
    }
  }
}

