import 'dart:math' as math;

/// Hybrid multi-factor worker recommendation service (offline-capable Dart mirror
/// of `apps/backend/services/recommendation_engine.py`).
class WorkerRecommendationService {
  static const double priorRating = 4.35;
  static const double minConfidence = 10.0;
  static const double distanceTauKm = 3.5;
  static const int jobSaturation = 500;
  static const double defaultMedianRate = 200.0;

  static const Map<String, double> weights = {
    'distance': 0.28,
    'rating': 0.24,
    'experience': 0.14,
    'skill_match': 0.14,
    'availability': 0.08,
    'price_fairness': 0.06,
    'trust': 0.06,
  };

  /// Computes Bayesian-smoothed rating to prevent small-sample 1-job 5.0 bias.
  static double bayesianRating(double? rating, int completedJobs) {
    final v = math.max(0, completedJobs);
    final r = (rating != null && rating > 0) ? rating : priorRating;
    return (v * r + minConfidence * priorRating) / (v + minConfidence);
  }

  /// Exponential proximity decay favoring nearby workers: e^(-d / tau).
  static double distanceDecay(double? distanceKm) {
    if (distanceKm == null || distanceKm < 0) return 0.35;
    return math.exp(-distanceKm / distanceTauKm);
  }

  /// Log-scaled reliability score bounded in [0.0, 1.0].
  static double experienceScore(int completedJobs) {
    final v = math.max(0, completedJobs);
    return (math.log(1 + v) / math.log(1 + jobSaturation)).clamp(0.0, 1.0);
  }

  /// Scores hourly rate fairness relative to category median.
  static double priceFairnessScore(double? hourlyRate, {double medianRate = defaultMedianRate}) {
    if (hourlyRate == null || hourlyRate <= 0) return 0.75;
    final ratio = hourlyRate / math.max(medianRate, 1.0);
    if (ratio <= 1.0) return 1.0;
    return math.max(0.2, 1.0 - (ratio - 1.0) * 0.65);
  }

  /// Haversine distance in kilometers between two lat/lng pairs.
  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_degToRad(lat1)) * math.cos(_degToRad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.min(1.0, math.sqrt(a.toDouble())));
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static List<String> _extractSkills(Map<String, dynamic> worker) {
    final out = <String>[];
    for (final key in const ['skills', 'specialities']) {
      final raw = worker[key];
      if (raw is List) {
        for (final item in raw) {
          final s = item.toString().trim().toLowerCase();
          if (s.isNotEmpty) out.add(s);
        }
      } else if (raw is String && raw.trim().isNotEmpty) {
        out.add(raw.trim().toLowerCase());
      }
    }
    for (final key in const ['work_category', 'category', 'trade']) {
      final raw = worker[key]?.toString().trim().toLowerCase();
      if (raw != null && raw.isNotEmpty) out.add(raw);
    }
    return out.toSet().toList();
  }

  static double skillMatchScore(List<String> workerSkills, String? targetSkill) {
    final t = (targetSkill ?? '').trim().toLowerCase();
    if (t.isEmpty || t == 'all' || t == 'service') return 0.8;
    if (workerSkills.any((s) => s == t)) return 1.0;
    if (workerSkills.any((s) => s.contains(t) || t.contains(s))) return 0.72;
    return 0.25;
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return math.max(0, v);
    if (v is num) return math.max(0, v.round());
    return math.max(0, double.tryParse(v.toString())?.round() ?? 0);
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  /// Scores and ranks workers with optional MMR-style category diversity when browsing "All".
  static List<Map<String, dynamic>> rankWorkers(
    List<Map<String, dynamic>> workers, {
    double? userLat,
    double? userLng,
    String? serviceType,
    Map<String, double>? pastWorkerRatings,
    bool diversify = true,
  }) {
    if (workers.isEmpty) return const [];

    final rates = workers
        .map((w) => _toDouble(w['hourly_rate'] ?? w['rate_per_hour']))
        .whereType<double>()
        .where((r) => r > 0)
        .toList()
      ..sort();
    final medianRate = rates.isNotEmpty ? rates[rates.length ~/ 2] : defaultMedianRate;

    final scored = workers.map((w) {
      final id = (w['id'] ?? w['worker_id'] ?? '').toString();
      final jobs = _toInt(w['total_completed_jobs'] ?? w['total_jobs'] ?? w['totalJobsCompleted']);
      final rawRating = _toDouble(w['rating']);
      final rate = _toDouble(w['hourly_rate'] ?? w['rate_per_hour']);
      final wLat = _toDouble(w['lat'] ?? w['latitude']);
      final wLng = _toDouble(w['lng'] ?? w['longitude']);

      double? distKm = _toDouble(w['distance_km']);
      if (distKm == null && userLat != null && userLng != null && wLat != null && wLng != null) {
        distKm = double.parse(haversineKm(userLat, userLng, wLat, wLng).toStringAsFixed(2));
      }

      final skills = _extractSkills(w);
      final bRating = bayesianRating(rawRating, jobs);
      final sDist = distanceDecay(distKm);
      final sRating = (bRating / 5.0).clamp(0.0, 1.0);
      final sExp = experienceScore(jobs);
      final sSkill = skillMatchScore(skills, serviceType);
      final isOnline = w['is_online'] == true || w['is_available'] == true;
      final sAvail = isOnline ? 1.0 : 0.35;
      final sPrice = priceFairnessScore(rate, medianRate: medianRate);
      final faceVerified = w['face_verified'] == true;
      final idVerified = w['id_verified'] == true || w['is_verified'] == true;
      final sTrust = (idVerified ? 0.5 : 0.15) + (faceVerified ? 0.5 : 0.0);

      final base = weights['distance']! * sDist +
          weights['rating']! * sRating +
          weights['experience']! * sExp +
          weights['skill_match']! * sSkill +
          weights['availability']! * sAvail +
          weights['price_fairness']! * sPrice +
          weights['trust']! * sTrust;

      double affinity = 0.0;
      if (pastWorkerRatings != null && pastWorkerRatings.containsKey(id)) {
        final prev = pastWorkerRatings[id]!;
        if (prev >= 4.0) {
          affinity = 0.12;
        } else if (prev >= 3.0) {
          affinity = 0.04;
        } else {
          affinity = -0.10;
        }
      }

      final finalScore = ((base + affinity).clamp(0.0, 1.0) * 1000).round() / 10.0;
      final reasons = <String>[];
      if (affinity >= 0.10) reasons.add('Previously Hired');
      if (distKm != null && distKm <= 2.0) {
        reasons.add('Closest (<2 km)');
      } else if (distKm != null && distKm <= 5.0) {
        reasons.add('Nearby');
      }
      if (bRating >= 4.65 && jobs >= 15) reasons.add('Top Rated');
      if (faceVerified) {
        reasons.add('Face ID Verified');
      } else if (idVerified) {
        reasons.add('KYC Verified');
      }
      if (rate != null && rate > 0 && rate <= medianRate) reasons.add('Best Value');
      if (isOnline) reasons.add('Online Now');

      return <String, dynamic>{
        ...w,
        if (distKm != null) 'distance_km': distKm,
        'bayesian_rating': double.parse(bRating.toStringAsFixed(2)),
        'recommendation_score': finalScore,
        'recommendation_reasons': reasons.take(3).toList(),
      };
    }).toList();

    scored.sort(
      (a, b) => (b['recommendation_score'] as double).compareTo(a['recommendation_score'] as double),
    );

    final isBrowseAll = (serviceType ?? '').trim().isEmpty || serviceType!.trim().toLowerCase() == 'all';
    if (!diversify || !isBrowseAll || scored.length <= 2) {
      return scored;
    }

    final remaining = List<Map<String, dynamic>>.from(scored);
    final selected = <Map<String, dynamic>>[];
    final counts = <String, int>{};

    while (remaining.isNotEmpty) {
      var bestIdx = 0;
      var bestAdj = double.negativeInfinity;
      for (var i = 0; i < remaining.length; i++) {
        final skills = _extractSkills(remaining[i]);
        final cat = skills.isNotEmpty ? skills.first : 'general';
        final adj = (remaining[i]['recommendation_score'] as double) - ((counts[cat] ?? 0) * 4.0);
        if (adj > bestAdj) {
          bestAdj = adj;
          bestIdx = i;
        }
      }
      final chosen = remaining.removeAt(bestIdx);
      final chosenSkills = _extractSkills(chosen);
      final cat = chosenSkills.isNotEmpty ? chosenSkills.first : 'general';
      counts[cat] = (counts[cat] ?? 0) + 1;
      selected.add(chosen);
    }

    return selected;
  }
}
