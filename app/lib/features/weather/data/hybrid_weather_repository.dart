import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';

/// Hybrid weather repository supporting both OpenWeatherMap and Open-Meteo.
///
/// Fetches the OpenWeatherMap API key securely from Firestore (`config/weather -> apiKey`).
/// If configured and active, it queries OpenWeatherMap; otherwise it smoothly falls back
/// to the keyless Open-Meteo API and local Firestore cache.
class HybridWeatherRepository implements WeatherRepository {
  final FirebaseFirestore _firestore;

  HybridWeatherRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static WeatherForecast? _lastForecast;

  Future<String?> _getOpenWeatherApiKey() async {
    try {
      // Check config/weather
      final configDoc = await _firestore.collection('config').doc('weather').get();
      if (configDoc.exists && configDoc.data()?['apiKey'] != null) {
        return configDoc.data()!['apiKey'] as String?;
      }

      // Check weather/weather
      final weatherDoc = await _firestore.collection('weather').doc('weather').get();
      if (weatherDoc.exists && weatherDoc.data()?['apiKey'] != null) {
        return weatherDoc.data()!['apiKey'] as String?;
      }
    } catch (e) {
      debugPrint('[Weather] Firestore config read error: $e');
    }
    return null;
  }

  @override
  Future<WeatherForecast> getForecast({
    double? latitude,
    double? longitude,
  }) async {
    final lat = latitude ?? 7.4863; // Kurunegala
    final lon = longitude ?? 80.3623;

    // 1. Try OpenWeatherMap if key exists in Firestore
    final owmKey = await _getOpenWeatherApiKey();
    if (owmKey != null && owmKey.trim().isNotEmpty) {
      try {
        final owmForecast = await _fetchFromOpenWeather(lat, lon, owmKey.trim());
        if (owmForecast != null) {
          _lastForecast = owmForecast;
          _persistCache(lat, lon, owmForecast);
          return owmForecast;
        }
      } catch (e) {
        debugPrint('[Weather] OpenWeather lookup failed, falling back to Open-Meteo: $e');
      }
    }

    // 2. Fallback to Open-Meteo (Fast, public, zero-setup)
    try {
      final openMeteoForecast = await _fetchFromOpenMeteo(lat, lon);
      if (openMeteoForecast != null) {
        _lastForecast = openMeteoForecast;
        _persistCache(lat, lon, openMeteoForecast);
        return openMeteoForecast;
      }
    } catch (e) {
      debugPrint('[Weather] Open-Meteo lookup error: $e');
    }

    // 3. Fallback to Firestore Cache
    final cached = await _fetchFromCache(lat, lon);
    if (cached != null) return cached;
    if (_lastForecast != null) return _lastForecast!.copyWith(isCached: true);

    // 4. Default baseline for Sri Lanka Intermediate Lowland
    return WeatherForecast(
      currentTemperature: 29.0,
      condition: 'Scattered Clouds',
      humidity: 82,
      rainChance: 35,
      daily: [
        DailyForecast(
          date: DateTime.now(),
          high: 31.0,
          low: 24.0,
          condition: 'Scattered Clouds',
          rainChance: 35,
        ),
      ],
      fetchedAt: DateTime.now(),
      isCached: true,
    );
  }

  @override
  Stream<WeatherForecast> watchForecast({double? latitude, double? longitude}) async* {
    if (_lastForecast != null) yield _lastForecast!;
    try {
      final f = await getForecast(latitude: latitude, longitude: longitude);
      yield f;
    } catch (_) {}
  }

  Future<WeatherForecast?> _fetchFromOpenWeather(
    double lat,
    double lon,
    String apiKey,
  ) async {
    final url = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&units=metric&appid=$apiKey',
    );
    final response = await http.get(url).timeout(const Duration(seconds: 6));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final main = data['main'] as Map<String, dynamic>? ?? {};
      final weatherList = (data['weather'] as List<dynamic>?) ?? [];
      final weather = weatherList.isNotEmpty ? weatherList[0] as Map<String, dynamic> : {};

      final temp = (main['temp'] as num?)?.toDouble() ?? 29.0;
      final humidity = (main['humidity'] as num?)?.toInt() ?? 80;
      final condition = (weather['main'] as String?) ?? 'Scattered Clouds';

      return WeatherForecast(
        currentTemperature: temp,
        condition: condition,
        humidity: humidity,
        rainChance: 35,
        daily: [
          DailyForecast(
            date: DateTime.now(),
            high: (main['temp_max'] as num?)?.toDouble() ?? temp + 2,
            low: (main['temp_min'] as num?)?.toDouble() ?? temp - 3,
            condition: condition,
            rainChance: 35,
          ),
        ],
        fetchedAt: DateTime.now(),
        isCached: false,
      );
    }
    return null;
  }

  Future<WeatherForecast?> _fetchFromOpenMeteo(double lat, double lon) async {
    final url = Uri.parse(
      'https://api.open-meteo.com/v1/forecast?'
      'latitude=$lat&longitude=$lon&'
      'current=temperature_2m,relative_humidity_2m,weather_code&'
      'daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&'
      'timezone=Asia%2FColombo',
    );

    final response = await http.get(url).timeout(const Duration(seconds: 6));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final current = data['current'] as Map<String, dynamic>? ?? {};
      final daily = data['daily'] as Map<String, dynamic>? ?? {};

      final temp = (current['temperature_2m'] as num?)?.toDouble() ?? 29.0;
      final humidity = (current['relative_humidity_2m'] as num?)?.toInt() ?? 80;
      final weatherCode = (current['weather_code'] as num?)?.toInt() ?? 0;
      final condition = _wmoToCondition(weatherCode);

      final dailyDates = (daily['time'] as List<dynamic>?) ?? [];
      final dailyMax = (daily['temperature_2m_max'] as List<dynamic>?) ?? [];
      final dailyMin = (daily['temperature_2m_min'] as List<dynamic>?) ?? [];
      final dailyProb = (daily['precipitation_probability_max'] as List<dynamic>?) ?? [];
      final dailyCodes = (daily['weather_code'] as List<dynamic>?) ?? [];

      final List<DailyForecast> dailyList = [];
      for (var i = 0; i < dailyDates.length && i < 7; i++) {
        final dateStr = dailyDates[i].toString();
        final d = DateTime.tryParse(dateStr) ?? DateTime.now().add(Duration(days: i));
        dailyList.add(
          DailyForecast(
            date: d,
            high: (dailyMax.length > i ? (dailyMax[i] as num).toDouble() : temp + 2),
            low: (dailyMin.length > i ? (dailyMin[i] as num).toDouble() : temp - 4),
            condition: _wmoToCondition(dailyCodes.length > i ? (dailyCodes[i] as num).toInt() : 0),
            rainChance: dailyProb.length > i ? (dailyProb[i] as num).toInt() : 30,
          ),
        );
      }

      final rainChance = dailyList.isNotEmpty ? dailyList.first.rainChance : 30;
      return WeatherForecast(
        currentTemperature: temp,
        condition: condition,
        humidity: humidity,
        rainChance: rainChance,
        daily: dailyList,
        fetchedAt: DateTime.now(),
        isCached: false,
      );
    }
    return null;
  }

  String _wmoToCondition(int code) {
    if (code == 0) return 'Clear Sky';
    if (code <= 3) return 'Partly Cloudy';
    if (code <= 48) return 'Foggy';
    if (code <= 55) return 'Drizzle';
    if (code <= 65) return 'Rain';
    if (code <= 82) return 'Rain Showers';
    if (code >= 95) return 'Thunderstorm';
    return 'Scattered Clouds';
  }

  Future<void> _persistCache(double lat, double lon, WeatherForecast f) async {
    try {
      final key = '${lat.toStringAsFixed(1)}_${lon.toStringAsFixed(1)}';
      await _firestore.collection('weatherCache').doc(key).set({
        'temp': f.currentTemperature,
        'condition': f.condition,
        'humidity': f.humidity,
        'rainChance': f.rainChance,
        'fetchedAt': f.fetchedAt.toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<WeatherForecast?> _fetchFromCache(double lat, double lon) async {
    try {
      final key = '${lat.toStringAsFixed(1)}_${lon.toStringAsFixed(1)}';
      final doc = await _firestore.collection('weatherCache').doc(key).get();
      if (doc.exists && doc.data() != null) {
        final d = doc.data()!;
        return WeatherForecast(
          currentTemperature: (d['temp'] as num?)?.toDouble() ?? 29.0,
          condition: (d['condition'] as String?) ?? 'Partly Cloudy',
          humidity: (d['humidity'] as num?)?.toInt() ?? 80,
          rainChance: (d['rainChance'] as num?)?.toInt() ?? 30,
          daily: [],
          fetchedAt: DateTime.tryParse(d['fetchedAt'] ?? '') ?? DateTime.now(),
          isCached: true,
        );
      }
    } catch (_) {}
    return null;
  }
}
