import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/my_state_holidays.dart';

/// One resolved Malaysian public holiday.
class Holiday {
  /// ISO date `YYYY-MM-DD` (Asia/Kuala_Lumpur).
  final String date;

  /// Display name (e.g. "Hari Raya Aidilfitri").
  final String name;

  /// `'federal'` if observed nationwide, `'state'` for state-only days.
  final String scope;

  /// ISO state codes the holiday applies to. Empty list when [scope] is
  /// `'federal'` (federal holidays are implicitly all-states).
  final List<String> states;

  const Holiday({
    required this.date,
    required this.name,
    required this.scope,
    this.states = const [],
  });

  bool appliesTo(String? isoStateCode) {
    if (scope == 'federal') return true;
    if (isoStateCode == null) return false;
    return states.contains(isoStateCode);
  }
}

/// Fetches Malaysian public holidays for a given year and filters them down to
/// federal + state-specific entries relevant to the traveller's stateId.
///
/// Federal/national holidays come from the free Nager.Date API:
///   GET https://date.nager.at/api/v3/PublicHolidays/{year}/MY
///
/// State-specific observances (Sultan birthdays, Thaipusam, etc.) come from
/// the curated [stateHolidaysByYear] map.
class HolidayService {
  static const _base = 'https://date.nager.at/api/v3/PublicHolidays';

  /// Cached per year so a multi-day trip only fires one request.
  final Map<int, List<Holiday>> _cache = {};

  /// Returns every holiday (federal + state) for [year]. Caller filters by
  /// [appliesTo] when rendering per-state UI.
  Future<List<Holiday>> fetchYear(int year) async {
    final cached = _cache[year];
    if (cached != null) return cached;

    final federal = await _fetchFederal(year);
    final state = _localState(year);
    final merged = [...federal, ...state];
    _cache[year] = merged;
    return merged;
  }

  /// Returns the holidays that overlap [start]..[end] inclusive and apply to
  /// the supplied app-level [stateId] (e.g. `'kuala-lumpur'`). Multi-year
  /// ranges fan out into per-year fetches.
  Future<List<Holiday>> holidaysInRange({
    required DateTime start,
    required DateTime end,
    required String stateId,
  }) async {
    final iso = stateIdToIso[stateId];
    final years = <int>{};
    for (var d = DateTime(start.year, start.month, start.day);
        !d.isAfter(end);
        d = d.add(const Duration(days: 1))) {
      years.add(d.year);
    }

    final all = <Holiday>[];
    for (final y in years) {
      all.addAll(await fetchYear(y));
    }

    final startIso = _ymd(start);
    final endIso = _ymd(end);
    return all
        .where((h) => h.date.compareTo(startIso) >= 0 &&
            h.date.compareTo(endIso) <= 0)
        .where((h) => h.appliesTo(iso))
        .toList();
  }

  // ── Internal ───────────────────────────────────────────────────────────────

  Future<List<Holiday>> _fetchFederal(int year) async {
    final uri = Uri.parse('$_base/$year/MY');
    try {
      final resp = await http.get(uri);
      if (resp.statusCode != 200) {
        debugPrint('[HolidayService] Nager.Date HTTP ${resp.statusCode}');
        return [];
      }
      final list = jsonDecode(resp.body) as List<dynamic>;
      return list.map((raw) {
        final m = raw as Map<String, dynamic>;
        // Nager exposes a `global` flag — true means observed everywhere.
        // Some MY entries arrive with `global:false` but no MY county
        // breakdown, so we still surface them as federal-scope to be safe.
        return Holiday(
          date: (m['date'] as String?) ?? '',
          name: (m['localName'] as String?) ??
              (m['name'] as String?) ??
              'Public Holiday',
          scope: 'federal',
        );
      }).where((h) => h.date.isNotEmpty).toList();
    } catch (e) {
      debugPrint('[HolidayService] _fetchFederal exception: $e');
      return [];
    }
  }

  List<Holiday> _localState(int year) {
    final entries = stateHolidaysByYear[year] ?? const [];
    return entries
        .map((e) => Holiday(
              date: e.date,
              name: e.name,
              scope: 'state',
              states: e.states,
            ))
        .toList();
  }

  static String _ymd(DateTime d) {
    final dl = d.toLocal();
    final mm = dl.month.toString().padLeft(2, '0');
    final dd = dl.day.toString().padLeft(2, '0');
    return '${dl.year}-$mm-$dd';
  }
}
