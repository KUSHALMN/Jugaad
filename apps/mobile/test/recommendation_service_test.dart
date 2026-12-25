import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/core/services/recommendation_service.dart';

void main() {
  group('WorkerRecommendationService', () {
    test('bayesianRating prevents 1-job 5.0 bias', () {
      final oneJobFive = WorkerRecommendationService.bayesianRating(5.0, 1);
      final seasonedPro = WorkerRecommendationService.bayesianRating(4.9, 200);
      expect(seasonedPro, greaterThan(oneJobFive));
    });

    test('distanceDecay and priceFairness behave monotonically', () {
      expect(
        WorkerRecommendationService.distanceDecay(0.5),
        greaterThan(WorkerRecommendationService.distanceDecay(6.0)),
      );
      expect(WorkerRecommendationService.priceFairnessScore(180, medianRate: 200), 1.0);
      expect(WorkerRecommendationService.priceFairnessScore(400, medianRate: 200), lessThan(0.5));
    });

    test('rankWorkers supports diversity re-ranking and repeat-hire affinity', () {
      final workers = <Map<String, dynamic>>[
        {
          'id': 'w1',
          'name': 'Ravi Elec',
          'skills': ['electrician'],
          'rating': 4.9,
          'total_jobs': 180,
          'hourly_rate': 200,
          'lat': 12.305,
          'lng': 76.645,
          'is_online': true,
          'face_verified': true,
          'id_verified': true,
        },
        {
          'id': 'w2',
          'name': 'Sunil Elec',
          'skills': ['electrician'],
          'rating': 4.85,
          'total_jobs': 150,
          'hourly_rate': 210,
          'lat': 12.306,
          'lng': 76.646,
          'is_online': true,
          'face_verified': true,
          'id_verified': true,
        },
        {
          'id': 'w3',
          'name': 'Manju Plumb',
          'skills': ['plumber'],
          'rating': 4.8,
          'total_jobs': 140,
          'hourly_rate': 200,
          'lat': 12.307,
          'lng': 76.647,
          'is_online': true,
          'face_verified': true,
          'id_verified': true,
        },
      ];

      final diverse = WorkerRecommendationService.rankWorkers(
        workers,
        userLat: 12.304,
        userLng: 76.644,
        serviceType: 'all',
        diversify: true,
      );
      expect(diverse[0]['id'], 'w1');
      expect(diverse[1]['id'], 'w3');
      expect((diverse[0]['recommendation_reasons'] as List), contains('Face ID Verified'));

      final personalized = WorkerRecommendationService.rankWorkers(
        workers,
        userLat: 12.304,
        userLng: 76.644,
        serviceType: 'electrician',
        pastWorkerRatings: const {'w2': 5.0},
        diversify: false,
      );
      expect(personalized[0]['id'], 'w2');
      expect((personalized[0]['recommendation_reasons'] as List), contains('Previously Hired'));
    });

    test('v2 freshness, reliability, category normalization, strict online, and urgent mode', () {
      final now = DateTime.utc(2026, 12, 25, 18, 0);
      expect(
        WorkerRecommendationService.freshnessScore(
          now.subtract(const Duration(minutes: 5)).toIso8601String(),
          now: now,
        ),
        1.0,
      );
      expect(
        WorkerRecommendationService.freshnessScore(
          now.subtract(const Duration(hours: 12)).toIso8601String(),
          now: now,
        ),
        lessThan(0.6),
      );
      expect(WorkerRecommendationService.reliabilityScore(0), 0.85);
      expect(
        WorkerRecommendationService.reliabilityScore(50, cancelledJobs: 1),
        greaterThan(WorkerRecommendationService.reliabilityScore(5, cancelledJobs: 5)),
      );
      expect(WorkerRecommendationService.workloadPenalty(0), 0.0);
      expect(
        WorkerRecommendationService.workloadPenalty(2),
        greaterThan(WorkerRecommendationService.workloadPenalty(1)),
      );
      expect(
        WorkerRecommendationService.skillMatchScore(const ['AC Service'], 'ac_service'),
        1.0,
      );

      final nearOnline = <String, dynamic>{
        'id': 'fast-near',
        'name': 'Near Pro',
        'skills': ['AC Service'],
        'rating': 4.5,
        'total_jobs': 30,
        'hourly_rate': 250,
        'lat': 12.305,
        'lng': 76.645,
        'is_online': true,
        'is_available': true,
        'last_seen_at': now.subtract(const Duration(minutes: 3)).toIso8601String(),
        'id_verified': true,
        'face_verified': true,
      };
      final farOfflineAvailable = <String, dynamic>{
        'id': 'slow-far',
        'name': 'Far Pro',
        'skills': ['AC Service'],
        'rating': 4.95,
        'total_jobs': 250,
        'hourly_rate': 180,
        'lat': 12.390,
        'lng': 76.720,
        'is_online': false,
        'is_available': true,
        'active_jobs': 2,
        'last_seen_at': now.subtract(const Duration(hours: 48)).toIso8601String(),
        'id_verified': true,
        'face_verified': true,
      };

      final ranked = WorkerRecommendationService.rankWorkers(
        [farOfflineAvailable, nearOnline],
        userLat: 12.304,
        userLng: 76.644,
        serviceType: 'ac_service',
        urgent: true,
        now: now,
      );
      expect(ranked[0]['id'], 'fast-near');
      expect((ranked[0]['recommendation_reasons'] as List), contains('Fastest Dispatch'));
      expect(ranked[0]['confidence'], 'high');
      expect((ranked[1]['recommendation_reasons'] as List), isNot(contains('Online Now')));
    });
  });
}
