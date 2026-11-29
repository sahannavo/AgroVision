import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/alerts/data/firebase_alerts_repository.dart';

void main() {
  group('FirebaseAlertsRepository Unit Tests', () {
    test('calculateDistanceKm returns accurate spherical distance', () {
      // Colombo (6.9271, 79.8612) to Kandy (7.2906, 80.6337) is approx 95-115 km
      final dist = FirebaseAlertsRepository.calculateDistanceKm(
        6.9271,
        79.8612,
        7.2906,
        80.6337,
      );

      expect(dist, greaterThan(90));
      expect(dist, lessThan(125));
    });

    test('calculateDistanceKm returns zero for same point', () {
      final dist = FirebaseAlertsRepository.calculateDistanceKm(
        7.4818,
        80.3609,
        7.4818,
        80.3609,
      );
      expect(dist, closeTo(0.0, 0.001));
    });
  });
}
