import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/services/recommendation_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/utils/category_utils.dart';

class WorkerSearchState {
  final List<dynamic> workers;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final double lat;
  final double lng;
  final double radiusKm;
  final String serviceType;
  final int page;
  final bool hasMore;
  final int total;
  final bool hasLocationPermission;
  final bool isResolvingLocation;
  final String activeLocationName;
  final bool isCitywideFallback;
  final String? advisoryMessage;
  final String userCity;
  final String userDivision;
  final bool isUpcomingCity;
  final bool urgentOnly;

  WorkerSearchState({
    this.workers = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.lat = 0.0,
    this.lng = 0.0,
    this.radiusKm = 5.0,
    this.serviceType = '',
    this.page = 0,
    this.hasMore = false,
    this.total = 0,
    this.hasLocationPermission = false,
    this.isResolvingLocation = false,
    this.activeLocationName = 'Not Set',
    this.isCitywideFallback = false,
    this.advisoryMessage,
    this.userCity = 'Mysuru',
    this.userDivision = 'Your Region',
    this.isUpcomingCity = false,
    this.urgentOnly = false,
  });

  WorkerSearchState copyWith({
    List<dynamic>? workers,
    bool? isLoading,
    bool? isLoadingMore,
    Object? errorMessage = const Object(),
    double? lat,
    double? lng,
    double? radiusKm,
    String? serviceType,
    int? page,
    bool? hasMore,
    int? total,
    bool? hasLocationPermission,
    bool? isResolvingLocation,
    String? activeLocationName,
    bool? isCitywideFallback,
    String? advisoryMessage,
    String? userCity,
    String? userDivision,
    bool? isUpcomingCity,
    bool? urgentOnly,
  }) {
    return WorkerSearchState(
      workers: workers ?? this.workers,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage == const Object() ? this.errorMessage : errorMessage as String?,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      radiusKm: radiusKm ?? this.radiusKm,
      serviceType: serviceType ?? this.serviceType,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      hasLocationPermission: hasLocationPermission ?? this.hasLocationPermission,
      isResolvingLocation: isResolvingLocation ?? this.isResolvingLocation,
      activeLocationName: activeLocationName ?? this.activeLocationName,
      isCitywideFallback: isCitywideFallback ?? this.isCitywideFallback,
      advisoryMessage: advisoryMessage ?? this.advisoryMessage,
      userCity: userCity ?? this.userCity,
      userDivision: userDivision ?? this.userDivision,
      isUpcomingCity: isUpcomingCity ?? this.isUpcomingCity,
      urgentOnly: urgentOnly ?? this.urgentOnly,
    );
  }
}

class WorkerSearchNotifier extends Notifier<WorkerSearchState> {
  String _lastRecoSessionId = '';

  @override
  WorkerSearchState build() {
    return WorkerSearchState();
  }

  /// Logs a tap or booking event linked to the latest recommendation session.
  void logWorkerEvent(String eventType, Map<String, dynamic> worker, {int? rankPosition}) {
    final wid = worker['id']?.toString() ?? '';
    if (wid.isEmpty || _lastRecoSessionId.isEmpty) return;
    final rawScore = worker['recommendation_score'];
    final double? score = rawScore is num ? rawScore.toDouble() : null;
    final idx = rankPosition ??
        state.workers.indexWhere((w) => w is Map && w['id']?.toString() == wid);
    final slug = CategoryUtils.normalize(state.serviceType).toLowerCase().replaceAll(' ', '_');
    ApiService().logRecommendationEvents([
      {
        'worker_id': wid,
        'event_type': eventType,
        'session_id': _lastRecoSessionId,
        if (slug.isNotEmpty) 'service_type': slug,
        if (idx >= 0 && idx <= 100) 'rank_position': idx,
        if (score != null && score >= 0 && score <= 100) 'recommendation_score': score,
        'urgent': state.urgentOnly,
        'algorithm': 'hybrid_bayesian_v2',
      },
    ]);
  }

  /// Check GPS permissions and resolve the user's coordinates.
  Future<void> checkAndResolveLocation() async {
    state = state.copyWith(isResolvingLocation: true, errorMessage: null);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('[LOCATION_PROVIDER] Location services disabled. Falling back to Mysuru Center.');
        state = state.copyWith(
          hasLocationPermission: false,
          lat: 12.3051,
          lng: 76.6551,
          activeLocationName: 'Mysuru Center (Fallback)',
          isResolvingLocation: false,
        );
        search(refresh: true);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('[LOCATION_PROVIDER] Location permission denied. Falling back to Mysuru Center.');
          state = state.copyWith(
            hasLocationPermission: false,
            lat: 12.3051,
            lng: 76.6551,
            activeLocationName: 'Mysuru Center (Fallback)',
            isResolvingLocation: false,
          );
          search(refresh: true);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('[LOCATION_PROVIDER] Location permission permanently denied. Falling back to Mysuru Center.');
        state = state.copyWith(
          hasLocationPermission: false,
          lat: 12.3051,
          lng: 76.6551,
          activeLocationName: 'Mysuru Center (Fallback)',
          isResolvingLocation: false,
        );
        search(refresh: true);
        return;
      }

      // Permission granted, query current location
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 7),
        ),
      );

      final resolvedArea = (position.latitude >= 12.15 &&
              position.latitude <= 12.45 &&
              position.longitude >= 76.50 &&
              position.longitude <= 76.80)
          ? 'Mysuru'
          : (position.latitude >= 12.75 &&
                  position.latitude <= 13.25 &&
                  position.longitude >= 77.35 &&
                  position.longitude <= 77.85)
              ? 'Bengaluru'
              : 'Nearby Area';

      state = state.copyWith(
        hasLocationPermission: true,
        lat: position.latitude,
        lng: position.longitude,
        activeLocationName: resolvedArea,
        isResolvingLocation: false,
      );

      // Trigger search with current coordinates
      search(refresh: true);

    } catch (e) {
      debugPrint('[LOCATION_PROVIDER] Error resolving location: $e. Falling back to default coordinates.');
      state = state.copyWith(
        hasLocationPermission: false,
        lat: 12.3051,
        lng: 76.6551,
        activeLocationName: 'Mysuru Center (Default)',
        isResolvingLocation: false,
      );
      search(refresh: true);
    }
  }

  /// Pick a preset neighborhood or custom location
  void selectManualLocation(double lat, double lng, String name) {
    state = state.copyWith(
      lat: lat,
      lng: lng,
      activeLocationName: name,
      hasLocationPermission: false,
      errorMessage: null,
    );
    search(refresh: true);
  }

  /// Run search API call
  Future<void> search({bool refresh = false}) async {
    double searchLat = state.lat;
    double searchLng = state.lng;
    if (searchLat == 0.0 && searchLng == 0.0) {
      searchLat = 12.3051;
      searchLng = 76.6551;
      state = state.copyWith(
        lat: searchLat,
        lng: searchLng,
        activeLocationName: 'Mysuru Center (Default)',
      );
    }

    final int targetPage = refresh ? 0 : state.page;
    
    if (refresh) {
      state = state.copyWith(isLoading: true, errorMessage: null);
    } else {
      state = state.copyWith(isLoadingMore: true);
    }

    final canonicalService = CategoryUtils.normalize(state.serviceType);
    final slugService = canonicalService.toLowerCase().replaceAll(' ', '_');

    try {
      Map<String, dynamic> res = {};
      bool fromRecommendedEndpoint = false;

      // Primary path: call backend hybrid Bayesian v2 recommendation endpoint first
      try {
        final recoRes = await ApiService().getRecommendedWorkers(
          lat: state.lat,
          lng: state.lng,
          radiusKm: state.radiusKm > 0 ? state.radiusKm : 15.0,
          serviceType: slugService,
          diversify: slugService.isEmpty || slugService == 'all',
          urgent: state.urgentOnly,
          limit: 20,
        );
        final recoWorkers = recoRes['workers'];
        if (recoWorkers is List && recoWorkers.isNotEmpty) {
          res = recoRes;
          fromRecommendedEndpoint = true;
        }
      } catch (_) {
        // Gracefully fall back to /v1/workers/search below
      }

      if (!fromRecommendedEndpoint) {
        res = await ApiService().searchWorkers(
          lat: state.lat,
          lng: state.lng,
          radiusKm: state.radiusKm,
          serviceType: slugService,
          division: state.activeLocationName,
          page: targetPage,
          limit: 8,
        );
      }

      List<dynamic> fetchedWorkers = (res['workers'] as List? ?? const []).map((item) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          // Normalize distance_km <-> distance_m so map radar & ETA labels stay consistent
          if (map['distance_m'] == null && map['distance_km'] is num) {
            map['distance_m'] = ((map['distance_km'] as num).toDouble() * 1000).round();
          }
          return map;
        }
        return item;
      }).toList();
      final int total = res['total'] ?? 0;
      final bool hasMore = fromRecommendedEndpoint ? false : (res['has_more'] ?? false);
      bool isFallback = res['mode'] == 'citywide_rating_fallback' || res['is_fallback'] == true;
      String? advisory = res['advisory_message'] as String?;
      String resolvedCity = res['user_city'] as String? ?? state.userCity;
      String resolvedDiv = res['user_division'] as String? ?? (state.activeLocationName.isNotEmpty ? state.activeLocationName : 'Your Region');
      bool isUpcoming = res['is_upcoming_city'] as bool? ?? false;

      // Fallback: If 0 workers found nearby, load Top-Rated Workers sorted by highest rating
      if (fetchedWorkers.isEmpty) {
        final dbWorkers = await SupabaseService().fetchTopRatedWorkersByCategory(
          category: canonicalService,
          limit: 12,
        );
        if (dbWorkers.isNotEmpty) {
          fetchedWorkers = dbWorkers;
        } else {
          fetchedWorkers = _getMysoreWorkersForService(canonicalService);
        }
        isFallback = true;
        if (advisory == null || advisory.isEmpty) {
          final catLabel = canonicalService.isNotEmpty ? canonicalService : 'Service';
          advisory = 'Workers in your region ($resolvedDiv) are currently busy. You can book these high-rated $catLabel workers across the entire city of $resolvedCity!';
        }
      } else if (isFallback && (advisory == null || advisory.isEmpty)) {
        final catLabel = canonicalService.isNotEmpty ? canonicalService : 'Service';
        advisory = 'Workers in your region ($resolvedDiv) are currently busy. You can book these high-rated $catLabel workers across the entire city of $resolvedCity!';
      }

      final merged = refresh
          ? fetchedWorkers
          : [...state.workers, ...fetchedWorkers];
      final updatedWorkers = WorkerRecommendationService.rankWorkers(
        merged.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList(),
        userLat: state.lat,
        userLng: state.lng,
        serviceType: canonicalService,
        urgent: state.urgentOnly,
      );

      // Fire-and-forget impression logging for recommendation feedback loop
      if (refresh && updatedWorkers.isNotEmpty) {
        _lastRecoSessionId = 'reco_${DateTime.now().microsecondsSinceEpoch}';
        final impressionEvents = <Map<String, dynamic>>[];
        for (var i = 0; i < updatedWorkers.length && i < 10; i++) {
          final w = updatedWorkers[i];
          final wid = w['id']?.toString() ?? '';
          if (wid.isEmpty) continue;
          final rawScore = w['recommendation_score'];
          final double? score = rawScore is num ? rawScore.toDouble() : null;
          impressionEvents.add({
            'worker_id': wid,
            'event_type': 'impression',
            'session_id': _lastRecoSessionId,
            if (slugService.isNotEmpty) 'service_type': slugService,
            'rank_position': i,
            if (score != null && score >= 0 && score <= 100) 'recommendation_score': score,
            'urgent': state.urgentOnly,
            'algorithm': 'hybrid_bayesian_v2',
          });
        }
        ApiService().logRecommendationEvents(impressionEvents);
      }

      state = state.copyWith(
        workers: updatedWorkers,
        isLoading: false,
        isLoadingMore: false,
        page: targetPage + 1,
        hasMore: hasMore,
        total: total > 0 ? total : updatedWorkers.length,
        isCitywideFallback: isFallback,
        advisoryMessage: advisory,
        userCity: resolvedCity,
        userDivision: resolvedDiv,
        isUpcomingCity: isUpcoming,
      );
    } catch (e) {
      // Fallback on network/API exception: show citywide workers with advisory
      List<dynamic> mysoreWorkers = [];
      try {
        mysoreWorkers = await SupabaseService().fetchTopRatedWorkersByCategory(
          category: canonicalService,
          limit: 12,
        );
      } catch (_) {}

      if (mysoreWorkers.isEmpty) {
        mysoreWorkers = _getMysoreWorkersForService(canonicalService);
      }

      final catLabel = canonicalService.isNotEmpty ? canonicalService : 'Service';
      final fallbackAdvisory = 'Workers in your region (${state.activeLocationName}) are currently busy. You can book these high-rated $catLabel workers across the entire city of Mysuru!';

      final rankedFallback = WorkerRecommendationService.rankWorkers(
        mysoreWorkers.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList(),
        userLat: state.lat,
        userLng: state.lng,
        serviceType: canonicalService,
        urgent: state.urgentOnly,
      );

      state = state.copyWith(
        workers: rankedFallback,
        isLoading: false,
        isLoadingMore: false,
        total: rankedFallback.length,
        isCitywideFallback: true,
        advisoryMessage: fallbackAdvisory,
        userCity: 'Mysuru',
        userDivision: state.activeLocationName,
        isUpcomingCity: false,
        errorMessage: null,
      );
    }
  }

  /// Mysore Fallback Workers database sorted by rating DESC
  List<dynamic> _getMysoreWorkersForService(String serviceType) {
    return SupabaseService.getMysoreFallbackWorkers(category: serviceType, limit: 12);
  }

  /// Preset the service type before initial search runs (avoids race condition)
  void setInitialServiceType(String type) {
    final canonical = CategoryUtils.normalize(type);
    state = state.copyWith(serviceType: canonical, page: 0);
  }

  /// Set the selected service type filtering chip
  void updateServiceType(String type) {
    final canonical = CategoryUtils.normalize(type);
    state = state.copyWith(serviceType: canonical, page: 0);
    search(refresh: true);
  }

  /// Update search radius manually
  void updateRadius(double radius) {
    state = state.copyWith(radiusKm: radius, page: 0);
    search(refresh: true);
  }

  /// Toggle Urgent / Night Dispatch ranking mode (prioritizes proximity & live presence)
  void toggleUrgent() {
    state = state.copyWith(urgentOnly: !state.urgentOnly, page: 0);
    search(refresh: true);
  }
}

final workerSearchProvider = NotifierProvider<WorkerSearchNotifier, WorkerSearchState>(
  WorkerSearchNotifier.new,
);
