import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Daily forecast row returned by [WeatherService].
class DayForecast {
  /// Local date the forecast covers (Asia/Kuala_Lumpur).
  final DateTime date;

  /// Max precipitation probability for the day, 0–100.
  /// `null` when the date is outside Open-Meteo's forecast horizon.
  final double? rainProbPct;

  /// Max temperature in Celsius, or `null` if missing.
  final double? tempMaxC;

  /// Open-Meteo WMO weather code (e.g. 0 clear, 95 thunderstorm).
  final int? weatherCode;

  const DayForecast({
    required this.date,
    this.rainProbPct,
    this.tempMaxC,
    this.weatherCode,
  });

  /// `true` when the day exceeds the supplied rain threshold (default 60%).
  bool isRainy({double threshold = 60}) =>
      rainProbPct != null && rainProbPct! >= threshold;
}

/// Fetches free daily weather forecasts from the Open-Meteo public API.
///
///   GET https://api.open-meteo.com/v1/forecast
///     ?latitude={lat}&longitude={lng}
///     &daily=precipitation_probability_max,weathercode,temperature_2m_max
///     &timezone=Asia/Kuala_Lumpur
///     &start_date=YYYY-MM-DD&end_date=YYYY-MM-DD
///
/// The Open-Meteo forecast endpoint covers up to 16 days ahead. Dates beyond
/// that horizon are returned with `null` probabilities — callers should treat
/// `null` as "no forecast available" rather than "no rain".
class WeatherService {
  static const _base = 'https://api.open-meteo.com/v1/forecast';
  static const _geoBase = 'https://geocoding-api.open-meteo.com/v1/search';

  /// Cache keyed by `"$lat,$lng|$startIso|$endIso"`. Lives for the session.
  final Map<String, List<DayForecast>> _cache = {};

  /// Geocoding cache keyed by lowercased place name. Lives for the session.
  final Map<String, ({double lat, double lng})> _geoCache = {};

  /// Fetches per-day forecast rows from [start] (inclusive) to [end] (inclusive).
  ///
  /// Returns an empty list on network failure — callers should degrade
  /// gracefully (i.e. skip the rain badge) rather than block the UI.
  Future<List<DayForecast>> fetchDailyForecast({
    required double latitude,
    required double longitude,
    required DateTime start,
    required DateTime end,
  }) async {
    final startIso = _ymd(start);
    final endIso = _ymd(end);
    final key = '$latitude,$longitude|$startIso|$endIso';
    final cached = _cache[key];
    if (cached != null) return cached;

    final uri = Uri.parse(_base).replace(queryParameters: {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'daily': 'precipitation_probability_max,weathercode,temperature_2m_max',
      'timezone': 'Asia/Kuala_Lumpur',
      'start_date': startIso,
      'end_date': endIso,
    });

    try {
      final resp = await http.get(uri);
      if (resp.statusCode != 200) {
        debugPrint('[WeatherService] HTTP ${resp.statusCode}: ${resp.body}');
        return [];
      }
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final daily = body['daily'] as Map<String, dynamic>?;
      if (daily == null) return [];

      final dates = (daily['time'] as List?)?.cast<String>() ?? const [];
      final probs = (daily['precipitation_probability_max'] as List?) ?? const [];
      final temps = (daily['temperature_2m_max'] as List?) ?? const [];
      final codes = (daily['weathercode'] as List?) ?? const [];

      final rows = <DayForecast>[];
      for (var i = 0; i < dates.length; i++) {
        rows.add(DayForecast(
          date: DateTime.parse(dates[i]),
          rainProbPct: _asDouble(probs.elementAtOrNull(i)),
          tempMaxC: _asDouble(temps.elementAtOrNull(i)),
          weatherCode: _asInt(codes.elementAtOrNull(i)),
        ));
      }
      _cache[key] = rows;
      return rows;
    } catch (e) {
      debugPrint('[WeatherService] fetchDailyForecast exception: $e');
      return [];
    }
  }

  /// Resolves a place name to coordinates using Open-Meteo's free geocoding
  /// API (no key, no quota):
  ///
  ///   GET https://geocoding-api.open-meteo.com/v1/search?name={q}&count=10
  ///
  /// This is the quota-free fallback for weather coordinates, so rain warnings
  /// keep working even when the Google Places API is rate-limited (429). Uses
  /// the first comma-delimited segment (`"Cameron Highlands, Pahang"` →
  /// `"Cameron Highlands"`) as the query.
  ///
  /// The API has no country filter and ambiguous names exist worldwide
  /// (`"George Town"` → Cayman Islands, `"Victoria"` → many places), so we
  /// fetch several candidates and prefer the Malaysian (`MY`) one, only falling
  /// back to the top global match when no MY result exists.
  ///
  /// Returns `null` on miss or network failure.
  Future<({double lat, double lng})?> geocode(String place) async {
    final cleaned = place.split(',').first.trim();
    if (cleaned.isEmpty) return null;
    final cached = _geoCache[cleaned.toLowerCase()];
    if (cached != null) return cached;

    final uri = Uri.parse(_geoBase).replace(queryParameters: {
      'name': cleaned,
      'count': '10',
      'language': 'en',
    });
    try {
      final resp = await http.get(uri);
      if (resp.statusCode != 200) {
        debugPrint('[WeatherService] geocode HTTP ${resp.statusCode}');
        return null;
      }
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final results = (body['results'] as List?)?.cast<Map<String, dynamic>>();
      if (results == null || results.isEmpty) return null;

      // Prefer a Malaysian match; fall back to the top global result.
      final my = results.firstWhere(
        (r) => (r['country_code'] as String?)?.toUpperCase() == 'MY',
        orElse: () => results.first,
      );
      final lat = _asDouble(my['latitude']);
      final lng = _asDouble(my['longitude']);
      if (lat == null || lng == null) return null;
      final coords = (lat: lat, lng: lng);
      _geoCache[cleaned.toLowerCase()] = coords;
      return coords;
    } catch (e) {
      debugPrint('[WeatherService] geocode exception: $e');
      return null;
    }
  }

  /// Convenience: returns the forecast for a single day, or `null`.
  Future<DayForecast?> forecastFor({
    required double latitude,
    required double longitude,
    required DateTime date,
  }) async {
    final rows = await fetchDailyForecast(
      latitude: latitude,
      longitude: longitude,
      start: date,
      end: date,
    );
    return rows.isEmpty ? null : rows.first;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  static String _ymd(DateTime d) {
    final dl = d.toLocal();
    final mm = dl.month.toString().padLeft(2, '0');
    final dd = dl.day.toString().padLeft(2, '0');
    return '${dl.year}-$mm-$dd';
  }

  static double? _asDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}
