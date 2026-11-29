import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/sri_lanka_districts.dart';
import '../../auth/data/providers.dart';
import '../domain/alerts_repository.dart';
import 'fake_alerts_repository.dart';
import 'firebase_alerts_repository.dart';
import '../domain/outbreak_alert.dart';

const bool kUseFakes = bool.fromEnvironment('USE_FAKES', defaultValue: false);

/// Provider exposing the [AlertsRepository] instance.
/// Uses [FirebaseAlertsRepository] when live, or [FakeAlertsRepository] when USE_FAKES=true.
final alertsRepositoryProvider = Provider<AlertsRepository>((ref) {
  if (kUseFakes) {
    return FakeAlertsRepository();
  }
  return FirebaseAlertsRepository();
});

class AlertsData {
  const AlertsData({
    required this.alerts,
    required this.lastUpdated,
    required this.userPlot,
    this.seasonSummary = 'Maha season surveillance',
  });

  final List<OutbreakAlert> alerts;
  final DateTime lastUpdated;
  final UserPlotLocation userPlot;
  final String seasonSummary;
}

final alertsDataProvider = FutureProvider<AlertsData>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  final coords = SriLankaDistricts.lookup(user?.region);
  final districtName = SriLankaDistricts.extractDistrict(user?.region);

  final alerts = await ref.watch(alertsRepositoryProvider).getNearby(
    latitude: user?.latitude ?? coords.latitude,
    longitude: user?.longitude ?? coords.longitude,
    radiusKm: 35,
  );

  return AlertsData(
    alerts: alerts,
    lastUpdated: DateTime.now(),
    userPlot: UserPlotLocation(
      latitude: user?.latitude ?? coords.latitude,
      longitude: user?.longitude ?? coords.longitude,
      plotName: '$districtName Farm Plot',
    ),
    seasonSummary: 'Maha season surveillance · $districtName Zone',
  );
});
