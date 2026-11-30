import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Service responsible for device geolocation querying and permission handling.
class LocationService {
  /// Default fallback location: Kurunegala, Central Agriculture Zone, Sri Lanka.
  static const double defaultLatitude = 7.4863;
  static const double defaultLongitude = 80.3623;

  /// Retrieves the current device position, prompting for permissions if required.
  /// Falls back smoothly to the default coordinates if permission is denied or location services are disabled.
  Future<Position?> getCurrentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('[LocationService] Location services are disabled.');
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('[LocationService] Location permissions are denied.');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('[LocationService] Location permissions are permanently denied.');
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5),
      );
    } catch (e) {
      debugPrint('[LocationService] Error fetching position: $e');
      return null;
    }
  }
}

/// Provider exposing the [LocationService] instance.
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Async provider that fetches the current device position once on read.
final userLocationProvider = FutureProvider<Position?>((ref) async {
  const bool kUseFakes = bool.fromEnvironment('USE_FAKES', defaultValue: false);
  if (kUseFakes) {
    return Position(
      latitude: LocationService.defaultLatitude,
      longitude: LocationService.defaultLongitude,
      timestamp: DateTime.now(),
      accuracy: 10.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );
  }
  final service = ref.watch(locationServiceProvider);
  return await service.getCurrentPosition();
});
