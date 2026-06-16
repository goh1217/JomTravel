/// holiday_service.dart
/// Task 1: Integrate sabah-holiday.dydxsoft.my API (with local fallback)
/// Task 2: Check if travel dates match a holiday

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Alias so call-sites can use the shorter name [Holiday].
typedef Holiday = MalaysiaHoliday;

class MalaysiaHoliday {
  final String name;
  final DateTime date;
  final String type;
  final String state;

  const MalaysiaHoliday({
    required this.name,
    required this.date,
    required this.type,
    required this.state,
  });

  factory MalaysiaHoliday.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate = DateTime.now();
    try {
      parsedDate = DateTime.parse(json['date'] as String? ?? '');
    } catch (_) {}
    return MalaysiaHoliday(
      name: json['name'] as String? ?? json['holiday'] as String? ?? '',
      date: parsedDate,
      type: json['type'] as String? ?? 'public',
      state: json['state'] as String? ?? 'ALL',
    );
  }
}

class HolidayCheckResult {
  final List<MalaysiaHoliday> matchedHolidays;
  MalaysiaHoliday? get primaryHoliday =>
      matchedHolidays.isEmpty ? null : matchedHolidays.first;
  bool get hasHoliday => matchedHolidays.isNotEmpty;
  const HolidayCheckResult({required this.matchedHolidays});
}

class HolidayService {
  static const _baseUrl = 'https://sabah-holiday.dydxsoft.my/api';

  static const Map<String, String> _stateCodeMap = {
    'johor': 'MY-01', 'kedah': 'MY-02', 'kelantan': 'MY-03',
    'melaka': 'MY-04', 'malacca': 'MY-04', 'ns': 'MY-05',
    'negeri sembilan': 'MY-05', 'pahang': 'MY-06', 'penang': 'MY-07',
    'pulau pinang': 'MY-07', 'perak': 'MY-08', 'perlis': 'MY-09',
    'selangor': 'MY-10', 'terengganu': 'MY-11', 'sabah': 'MY-12',
    'sarawak': 'MY-13', 'kl': 'MY-14', 'kuala lumpur': 'MY-14',
    'labuan': 'MY-15', 'putrajaya': 'MY-16',
  };

  static final Map<String, List<MalaysiaHoliday>> _cache = {};

  // ── Local fallback: Malaysia public holidays 2025 & 2026 ──────────────────
  static final List<Map<String, String>> _localHolidays = [
    // 2025
    {'date': '2025-01-01', 'name': "New Year's Day", 'type': 'public'},
    {'date': '2025-01-29', 'name': 'Chinese New Year', 'type': 'public'},
    {'date': '2025-01-30', 'name': 'Chinese New Year Holiday', 'type': 'public'},
    {'date': '2025-02-01', 'name': "Federal Territory Day", 'type': 'public'},
    {'date': '2025-03-30', 'name': 'Hari Raya Aidilfitri', 'type': 'public'},
    {'date': '2025-03-31', 'name': 'Hari Raya Aidilfitri Holiday', 'type': 'public'},
    {'date': '2025-04-18', 'name': 'Good Friday', 'type': 'public'},
    {'date': '2025-05-01', 'name': 'Labour Day', 'type': 'public'},
    {'date': '2025-05-12', 'name': 'Wesak Day', 'type': 'public'},
    {'date': '2025-06-02', 'name': "Yang di-Pertuan Agong's Birthday", 'type': 'public'},
    {'date': '2025-06-06', 'name': 'Hari Raya Aidiladha', 'type': 'public'},
    {'date': '2025-06-26', 'name': 'Awal Muharram', 'type': 'public'},
    {'date': '2025-08-31', 'name': 'Merdeka Day', 'type': 'public'},
    {'date': '2025-09-04', 'name': "Prophet Muhammad's Birthday", 'type': 'public'},
    {'date': '2025-09-16', 'name': 'Malaysia Day', 'type': 'public'},
    {'date': '2025-10-20', 'name': 'Deepavali', 'type': 'public'},
    {'date': '2025-12-25', 'name': 'Christmas Day', 'type': 'public'},
    // 2026
    {'date': '2026-01-01', 'name': "New Year's Day", 'type': 'public'},
    {'date': '2026-01-17', 'name': 'Thaipusam', 'type': 'public'},
    {'date': '2026-02-17', 'name': 'Chinese New Year', 'type': 'public'},
    {'date': '2026-02-18', 'name': 'Chinese New Year Holiday', 'type': 'public'},
    {'date': '2026-02-01', 'name': 'Federal Territory Day', 'type': 'public'},
    {'date': '2026-03-20', 'name': 'Hari Raya Aidilfitri', 'type': 'public'},
    {'date': '2026-03-21', 'name': 'Hari Raya Aidilfitri Holiday', 'type': 'public'},
    {'date': '2026-05-01', 'name': 'Labour Day', 'type': 'public'},
    {'date': '2026-05-31', 'name': 'Wesak Day', 'type': 'public'},
    {'date': '2026-05-27', 'name': 'Hari Raya Aidiladha', 'type': 'public'},
    {'date': '2026-06-01', 'name': "Yang di-Pertuan Agong's Birthday", 'type': 'public'},
    {'date': '2026-06-16', 'name': 'Awal Muharram', 'type': 'public'},
    {'date': '2026-08-24', 'name': "Prophet Muhammad's Birthday", 'type': 'public'},
    {'date': '2026-08-31', 'name': 'Merdeka Day', 'type': 'public'},
    {'date': '2026-09-16', 'name': 'Malaysia Day', 'type': 'public'},
    {'date': '2026-11-08', 'name': 'Deepavali', 'type': 'public'},
    {'date': '2026-12-25', 'name': 'Christmas Day', 'type': 'public'},
  ];

  /// Task 1: Fetch holiday list — tries API first, falls back to local data.
  static Future<List<MalaysiaHoliday>> fetchHolidays({
    required String stateCode,
    required int year,
  }) async {
    final cacheKey = '$stateCode-$year';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    // Try API first
    final urls = [
      '$_baseUrl/holidays?state=$stateCode&year=$year',
      '$_baseUrl/holidays?year=$year',
    ];

    for (final url in urls) {
      try {
        debugPrint('[HolidayService] Fetching: $url');
        final response = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 8));

        if (response.statusCode == 200) {
          final body = jsonDecode(response.body);
          List<dynamic> raw = [];
          if (body is List) {
            raw = body;
          } else if (body is Map) {
            raw = (body['holidays'] ?? body['data'] ?? body['results'] ?? []) as List;
          }

          final holidays = raw
              .map((e) => MalaysiaHoliday.fromJson(e as Map<String, dynamic>))
              .where((h) => h.name.isNotEmpty)
              .toList();

          if (holidays.isNotEmpty) {
            _cache[cacheKey] = holidays;
            debugPrint('[HolidayService] API: ${holidays.length} holidays');
            return holidays;
          }
        }
      } catch (e) {
        debugPrint('[HolidayService] API error: $e');
      }
    }

    // Fallback to local hardcoded data
    debugPrint('[HolidayService] Using local fallback for $year');
    final fallback = _localHolidays
        .where((h) => h['date']!.startsWith('$year'))
        .map((h) => MalaysiaHoliday.fromJson(h))
        .toList();

    _cache[cacheKey] = fallback;
    return fallback;
  }

  /// Task 2: Check if any travel date matches a holiday.
  static Future<HolidayCheckResult> checkTripDates({
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final stateCode = _extractStateCode(destination);
    final years = <int>{startDate.year, endDate.year};

    final allHolidays = <MalaysiaHoliday>[];
    for (final year in years) {
      final h = await fetchHolidays(stateCode: stateCode, year: year);
      allHolidays.addAll(h);
    }

    final matched = allHolidays.where((h) {
      // Compare date only (ignore time)
      final hDate = DateTime(h.date.year, h.date.month, h.date.day);
      final start = DateTime(startDate.year, startDate.month, startDate.day);
      final end = DateTime(endDate.year, endDate.month, endDate.day);
      return !hDate.isBefore(start) && !hDate.isAfter(end);
    }).toList();

    matched.sort((a, b) => a.date.compareTo(b.date));
    return HolidayCheckResult(matchedHolidays: matched);
  }

  /// Instance method: return all holidays between [start] and [end] for
  /// the given [stateId] slug (e.g. 'kuala-lumpur', 'penang', 'selangor').
  Future<List<Holiday>> holidaysInRange({
    required DateTime start,
    required DateTime end,
    required String stateId,
  }) async {
    // Convert slug ('kuala-lumpur') → destination string ('kuala lumpur')
    // so _extractStateCode can map it to a MY-XX code.
    final stateCode = _extractStateCode(stateId.replaceAll('-', ' '));
    final years = <int>{start.year, end.year};

    final all = <MalaysiaHoliday>[];
    for (final year in years) {
      final h = await fetchHolidays(stateCode: stateCode, year: year);
      all.addAll(h);
    }

    final filtered = all.where((h) {
      final hd = DateTime(h.date.year, h.date.month, h.date.day);
      final s = DateTime(start.year, start.month, start.day);
      final e = DateTime(end.year, end.month, end.day);
      return !hd.isBefore(s) && !hd.isAfter(e);
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return filtered;
  }

  static String _extractStateCode(String destination) {
    final lower = destination.toLowerCase();
    for (final entry in _stateCodeMap.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return 'MY-14';
  }
}
