import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../domain/alerts_repository.dart';
import '../domain/outbreak_alert.dart';

/// Real Firebase implementation of [AlertsRepository] querying `outbreakAlerts`
/// from Cloud Firestore.
///
/// Features:
/// - Fetches real-time alerts or snapshots from `outbreakAlerts`.
/// - Filters by proximity (Haversine formula) to the farmer's district/GPS.
/// - If no outbreaks exist in the user's area, returns an empty list `[]` so
///   the app shows a reassuring safe state ("No outbreaks near you").
class FirebaseAlertsRepository implements AlertsRepository {
  FirebaseAlertsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final Set<String> _readAlertIds = {};

  static double calculateDistanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * (pi / 180.0);
    final dLon = (lon2 - lon1) * (pi / 180.0);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180.0)) *
            cos(lat2 * (pi / 180.0)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  OutbreakAlert _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final centerPoint = data['centerPoint'];
    double lat = 7.4863;
    double lon = 80.3623;

    if (centerPoint is GeoPoint) {
      lat = centerPoint.latitude;
      lon = centerPoint.longitude;
    } else if (centerPoint is Map) {
      lat = (centerPoint['latitude'] as num?)?.toDouble() ?? lat;
      lon = (centerPoint['longitude'] as num?)?.toDouble() ?? lon;
    } else if (data['centerLat'] != null && data['centerLon'] != null) {
      lat = (data['centerLat'] as num).toDouble();
      lon = (data['centerLon'] as num).toDouble();
    }

    final disease = data['diseaseType'] as String? ??
        data['disease'] as String? ??
        'Early Blight';
    final crop = data['crop'] as String? ?? 'Nightshade crops';
    final areaLabel = data['areaLabel'] as String? ?? 'Regional Zone';
    final radiusKm = (data['radiusKm'] as num?)?.toDouble() ?? 25.0;
    final reportCount = (data['reportCount'] as num?)?.toInt() ?? 1;
    final windowDays = (data['windowDays'] as num?)?.toInt() ?? 2;

    AlertSeverity severity = AlertSeverity.moderate;
    final sevStr = (data['severity'] as String?)?.toLowerCase();
    if (sevStr == 'high') {
      severity = AlertSeverity.high;
    } else if (sevStr == 'peripheral' || sevStr == 'low') {
      severity = AlertSeverity.peripheral;
    }

    DateTime createdAt = DateTime.now();
    final rawCreated = data['createdAt'];
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is String) {
      createdAt = DateTime.tryParse(rawCreated) ?? createdAt;
    }

    final steps = (data['preventiveSteps'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [
          'Inspect lower leaves for symptoms.',
          'Avoid overhead sprinkler watering to minimize moisture.',
          'Isolate affected plants immediately.',
        ];

    return OutbreakAlert(
      id: doc.id,
      disease: disease,
      crop: crop,
      areaLabel: areaLabel,
      approxLatitude: lat,
      approxLongitude: lon,
      radiusKm: radiusKm,
      reportCount: reportCount,
      windowDays: windowDays,
      severity: severity,
      createdAt: createdAt,
      preventiveSteps: steps,
      isRead: _readAlertIds.contains(doc.id),
    );
  }

  @override
  Stream<List<OutbreakAlert>> watchNearby({
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) {
    return _firestore
        .collection('outbreakAlerts')
        .snapshots()
        .map((snapshot) {
          final alerts = snapshot.docs.map(_fromDoc).toList();
          if (latitude == null || longitude == null) {
            return alerts;
          }
          final maxDist = radiusKm ?? 35.0;
          return alerts.where((alert) {
            final dist = calculateDistanceKm(
              latitude,
              longitude,
              alert.approxLatitude,
              alert.approxLongitude,
            );
            return dist <= (maxDist + alert.radiusKm);
          }).toList();
        });
  }

  @override
  Future<List<OutbreakAlert>> getNearby({
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async {
    try {
      final snapshot = await _firestore.collection('outbreakAlerts').get();
      final alerts = snapshot.docs.map(_fromDoc).toList();
      if (latitude == null || longitude == null) {
        return alerts;
      }
      final maxDist = radiusKm ?? 35.0;
      return alerts.where((alert) {
        final dist = calculateDistanceKm(
          latitude,
          longitude,
          alert.approxLatitude,
          alert.approxLongitude,
        );
        return dist <= (maxDist + alert.radiusKm);
      }).toList();
    } catch (e) {
      debugPrint('[FirebaseAlertsRepository] Error fetching alerts: $e');
      return [];
    }
  }

  @override
  Future<void> markRead(String alertId) async {
    _readAlertIds.add(alertId);
  }

  void dispose() {}
}
