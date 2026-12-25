// lib/core/models/nearby_worker_model.dart
// ═══════════════════════════════════════════════════════════════════
// Data model for workers returned by the PostGIS spatial search API.
// Maps 1:1 with the WorkerSearchResponse Pydantic model in the
// FastAPI backend.
// ═══════════════════════════════════════════════════════════════════

class NearbyWorkerModel {
  /// Worker's unique ID (Firebase UID)
  final String id;

  /// Display name
  final String name;

  /// Phone number (may be null if privacy-restricted)
  final String? phone;

  /// List of service skills (e.g. ['electrician', 'plumber'])
  final List<String> serviceTypes;

  /// Average rating (0.0 - 5.0)
  final double rating;

  /// Geodesic distance from the user's location in meters.
  /// Calculated by PostGIS ST_Distance on the GEOGRAPHY column.
  /// Returns -1.0 if distance is unknown (fallback query without PostGIS).
  final double distanceMeters;

  /// Whether the worker is currently available
  final bool isAvailable;

  /// Profile photo URL (never falls back to ID document URL)
  final String? profilePhoto;

  /// Total number of completed jobs
  final int completedJobs;

  /// Whether this worker accepts emergency requests
  final bool emergencyAvailable;

  /// Recommendation metadata from hybrid Bayesian v2 engine
  final double? recommendationScore;
  final double? bayesianRating;
  final List<String> recommendationReasons;
  final bool isOnline;
  final bool faceVerified;

  const NearbyWorkerModel({
    required this.id,
    required this.name,
    this.phone,
    required this.serviceTypes,
    required this.rating,
    required this.distanceMeters,
    required this.isAvailable,
    this.profilePhoto,
    required this.completedJobs,
    required this.emergencyAvailable,
    this.recommendationScore,
    this.bayesianRating,
    this.recommendationReasons = const [],
    this.isOnline = false,
    this.faceVerified = false,
  });

  /// Parse from the JSON map returned by FastAPI /workers/recommended or /workers/search.
  factory NearbyWorkerModel.fromJson(Map<String, dynamic> json) {
    final rawDistanceKm = json['distance_km'];
    final rawDistance = json['distance_meters'] ?? json['distance_m'];
    final double dist = rawDistance != null
        ? (rawDistance as num).toDouble()
        : (rawDistanceKm != null ? (rawDistanceKm as num).toDouble() * 1000.0 : -1.0);

    final rawServices = json['service_types'] ?? json['skills'];
    final List<String> services = (rawServices is List)
        ? rawServices.map((e) => e.toString()).toList()
        : (json['category'] != null
            ? [json['category'].toString()]
            : (json['work_category'] != null ? [json['work_category'].toString()] : []));

    final rawJobs = json['completed_jobs'] ?? json['total_completed_jobs'] ?? json['total_jobs'] ?? json['totalJobsCompleted'];
    final int jobs = rawJobs != null ? (rawJobs as num).toInt() : 0;

    final rawReasons = json['recommendation_reasons'];
    final List<String> reasons = rawReasons is List
        ? rawReasons.map((e) => e.toString()).toList()
        : const [];

    return NearbyWorkerModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Worker',
      phone: json['phone_masked'] as String? ?? json['phone'] as String?,
      serviceTypes: services,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      distanceMeters: dist,
      isAvailable: json['is_available'] as bool? ?? false,
      profilePhoto: json['profile_photo'] as String? ?? json['face_photo_url'] as String?,
      completedJobs: jobs,
      emergencyAvailable: json['emergency_available'] as bool? ?? false,
      recommendationScore: (json['recommendation_score'] as num?)?.toDouble(),
      bayesianRating: (json['bayesian_rating'] as num?)?.toDouble(),
      recommendationReasons: reasons,
      isOnline: json['is_online'] as bool? ?? false,
      faceVerified: json['face_verified'] as bool? ?? false,
    );
  }

  /// Serialize to JSON (useful for caching or passing between screens)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'service_types': serviceTypes,
      'rating': rating,
      'distance_meters': distanceMeters,
      'is_available': isAvailable,
      'profile_photo': profilePhoto,
      'completed_jobs': completedJobs,
      'emergency_available': emergencyAvailable,
      if (recommendationScore != null) 'recommendation_score': recommendationScore,
      if (bayesianRating != null) 'bayesian_rating': bayesianRating,
      'recommendation_reasons': recommendationReasons,
      'is_online': isOnline,
      'face_verified': faceVerified,
    };
  }

  /// Human-readable distance string.
  /// - Under 1km: shows meters (e.g. "850m")
  /// - 1km+: shows km with one decimal (e.g. "2.3 km")
  /// - Unknown (-1): shows "Unknown"
  String get distanceLabel {
    if (distanceMeters < 0) return 'Unknown';
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()}m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  /// Formatted rating string (e.g. "4.8★")
  String get ratingLabel => '${rating.toStringAsFixed(1)}★';

  @override
  String toString() =>
      'NearbyWorkerModel(id: $id, name: $name, distance: $distanceLabel)';
}
