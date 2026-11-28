import 'package:flutter/foundation.dart';

@immutable
class DistrictCoordinates {
  final String name;
  final double latitude;
  final double longitude;

  const DistrictCoordinates({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

/// Official Sri Lanka district coordinates lookup table
class SriLankaDistricts {
  static const Map<String, DistrictCoordinates> coordinates = {
    'kegalle': DistrictCoordinates(name: 'Kegalle', latitude: 7.2513, longitude: 80.3464),
    'kurunegala': DistrictCoordinates(name: 'Kurunegala', latitude: 7.4863, longitude: 80.3623),
    'kandy': DistrictCoordinates(name: 'Kandy', latitude: 7.2906, longitude: 80.6337),
    'matale': DistrictCoordinates(name: 'Matale', latitude: 7.4675, longitude: 80.6234),
    'nuwara eliya': DistrictCoordinates(name: 'Nuwara Eliya', latitude: 6.9497, longitude: 80.7891),
    'colombo': DistrictCoordinates(name: 'Colombo', latitude: 6.9271, longitude: 79.8612),
    'gampaha': DistrictCoordinates(name: 'Gampaha', latitude: 7.0840, longitude: 80.0098),
    'kalutara': DistrictCoordinates(name: 'Kalutara', latitude: 6.5854, longitude: 79.9607),
    'galle': DistrictCoordinates(name: 'Galle', latitude: 6.0535, longitude: 80.2210),
    'matara': DistrictCoordinates(name: 'Matara', latitude: 5.9549, longitude: 80.5550),
    'hambantota': DistrictCoordinates(name: 'Hambantota', latitude: 6.1429, longitude: 81.1212),
    'jaffna': DistrictCoordinates(name: 'Jaffna', latitude: 9.6615, longitude: 80.0255),
    'kilinochchi': DistrictCoordinates(name: 'Kilinochchi', latitude: 9.3803, longitude: 80.3770),
    'mannar': DistrictCoordinates(name: 'Mannar', latitude: 8.9810, longitude: 79.9044),
    'vavuniya': DistrictCoordinates(name: 'Vavuniya', latitude: 8.7514, longitude: 80.4971),
    'mullaitivu': DistrictCoordinates(name: 'Mullaitivu', latitude: 9.2671, longitude: 80.8142),
    'batticaloa': DistrictCoordinates(name: 'Batticaloa', latitude: 7.7310, longitude: 81.6747),
    'ampara': DistrictCoordinates(name: 'Ampara', latitude: 7.2974, longitude: 81.6720),
    'trincomalee': DistrictCoordinates(name: 'Trincomalee', latitude: 8.5874, longitude: 81.2152),
    'anuradhapura': DistrictCoordinates(name: 'Anuradhapura', latitude: 8.3114, longitude: 80.4037),
    'polonnaruwa': DistrictCoordinates(name: 'Polonnaruwa', latitude: 7.9403, longitude: 81.0188),
    'badulla': DistrictCoordinates(name: 'Badulla', latitude: 6.9934, longitude: 81.0550),
    'monaragala': DistrictCoordinates(name: 'Monaragala', latitude: 6.8714, longitude: 81.3487),
    'ratnapura': DistrictCoordinates(name: 'Ratnapura', latitude: 6.6828, longitude: 80.4037),
    'puttalam': DistrictCoordinates(name: 'Puttalam', latitude: 8.0408, longitude: 79.8394),
  };

  /// Extracts the district name from a raw string such as "Kegalle · Eggplant" or "Kurunegala"
  static String extractDistrict(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Kurunegala';
    final parts = raw.split('·');
    final cleaned = parts.first.trim();
    return cleaned.isNotEmpty ? cleaned : 'Kurunegala';
  }

  /// Looks up coordinates for a district or returns Kurunegala default
  static DistrictCoordinates lookup(String? rawDistrict) {
    final districtName = extractDistrict(rawDistrict).toLowerCase();
    return coordinates[districtName] ??
        const DistrictCoordinates(name: 'Kurunegala', latitude: 7.4863, longitude: 80.3623);
  }
}
