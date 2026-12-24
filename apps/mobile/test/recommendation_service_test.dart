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
  });
}
