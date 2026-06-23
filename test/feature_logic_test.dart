// Deterministic unit tests for the weather/holiday/indoor-swap feature logic.
//
// These cover the pure functions behind the 7 tasks without needing a device,
// Firebase, or API keys:
//   - classifyActivityType            (3A: outdoor/indoor tagging)
//   - DayForecast.isRainy             (3B: 60% rain threshold)
//   - MalaysiaHoliday / checkTripDates (task 1: public holidays on trip dates)
//   - resolveStateId                  (task 1: destination → stateId)

import 'package:flutter_test/flutter_test.dart';

import 'package:jomtravel/data/malaysia_data.dart';
import 'package:jomtravel/data/my_state_holidays.dart';
import 'package:jomtravel/services/weather_service.dart';
import 'package:jomtravel/services/holiday_service.dart';

void main() {
  group('classifyActivityType (3A)', () {
    test('outdoor keyword wins over category', () {
      expect(
        classifyActivityType(type: 'sightseeing', title: 'Penang National Park'),
        'outdoor',
      );
      expect(
        classifyActivityType(type: 'culture', title: 'Lookout Point'),
        'outdoor',
      );
    });

    test('indoor keyword is checked before outdoor keyword', () {
      // "Village Park Restaurant" contains both 'park' (outdoor) and
      // 'restaurant' (indoor) — indoor must win because it is matched first.
      expect(
        classifyActivityType(type: 'food', title: 'Village Park Restaurant'),
        'indoor',
      );
      expect(
        classifyActivityType(type: 'shopping', title: 'Suria KLCC'),
        'indoor',
      );
    });

    test('falls back to category when no keyword matches', () {
      expect(classifyActivityType(type: 'nature', title: 'Sungai Klang'), 'outdoor');
      expect(classifyActivityType(type: 'food', title: 'Jalan Alor'), 'indoor');
      expect(classifyActivityType(type: 'culture', title: 'Thean Hou'), 'mixed');
      expect(classifyActivityType(type: 'sightseeing', title: 'City Centre'), 'mixed');
    });

    test('classification is case-insensitive', () {
      expect(classifyActivityType(type: 'NATURE', title: 'BEACH'), 'outdoor');
    });
  });

  group('DayForecast.isRainy (3B)', () {
    DayForecast f(double? p) => DayForecast(date: DateTime(2026, 1, 1), rainProbPct: p);

    test('60% meets the default threshold, 59% does not', () {
      expect(f(60).isRainy(), isTrue);
      expect(f(59.9).isRainy(), isFalse);
      expect(f(100).isRainy(), isTrue);
    });

    test('respects a custom threshold', () {
      expect(f(80).isRainy(threshold: 90), isFalse);
      expect(f(95).isRainy(threshold: 90), isTrue);
    });

    test('null probability is never rainy (no forecast != no rain)', () {
      expect(f(null).isRainy(), isFalse);
    });
  });

  group('MalaysiaHoliday.fromJson (task 1)', () {
    test('parses the standard API shape', () {
      final h = MalaysiaHoliday.fromJson({
        'name': 'Merdeka Day',
        'date': '2026-08-31',
        'type': 'public',
        'state': 'MY-12',
      });
      expect(h.name, 'Merdeka Day');
      expect(h.date, DateTime(2026, 8, 31));
      expect(h.type, 'public');
      expect(h.state, 'MY-12');
    });

    test('accepts the "holiday" key as a name alias', () {
      final h = MalaysiaHoliday.fromJson({
        'holiday': 'Wesak Day',
        'date': '2026-05-31',
      });
      expect(h.name, 'Wesak Day');
      expect(h.date, DateTime(2026, 5, 31));
    });

    test('defaults type to public and state to ALL when omitted', () {
      final h = MalaysiaHoliday.fromJson({
        'name': "New Year's Day",
        'date': '2026-01-01',
      });
      expect(h.type, 'public');
      expect(h.state, 'ALL');
    });

    test('an unparseable date does not throw', () {
      expect(
        () => MalaysiaHoliday.fromJson({'name': 'X', 'date': 'not-a-date'}),
        returnsNormally,
      );
    });
  });

  group('HolidayCheckResult (task 1)', () {
    test('empty result has no holiday and a null primary', () {
      const r = HolidayCheckResult(matchedHolidays: []);
      expect(r.hasHoliday, isFalse);
      expect(r.primaryHoliday, isNull);
    });

    test('non-empty result exposes the first match as primary', () {
      final first = MalaysiaHoliday(
        name: 'Labour Day',
        date: DateTime(2026, 5, 1),
        type: 'public',
        state: 'ALL',
      );
      final r = HolidayCheckResult(matchedHolidays: [
        first,
        MalaysiaHoliday(
          name: 'Wesak Day',
          date: DateTime(2026, 5, 31),
          type: 'public',
          state: 'ALL',
        ),
      ]);
      expect(r.hasHoliday, isTrue);
      expect(r.primaryHoliday, same(first));
    });
  });

  group('HolidayService.checkTripDates (task 1)', () {
    // checkTripDates hits a live API and falls back to bundled 2025/2026 data
    // when offline, so these assertions test properties that hold for either
    // source rather than an exact holiday list.

    test('every matched holiday falls inside the trip range, sorted ascending',
        () async {
      final start = DateTime(2026, 1, 1);
      final end = DateTime(2026, 1, 31);
      final result = await HolidayService.checkTripDates(
        destination: 'Kuala Lumpur',
        startDate: start,
        endDate: end,
      );

      DateTime? prev;
      for (final h in result.matchedHolidays) {
        final d = DateTime(h.date.year, h.date.month, h.date.day);
        expect(d.isBefore(start), isFalse,
            reason: '${h.name} (${h.date}) is before the range start');
        expect(d.isAfter(end), isFalse,
            reason: '${h.name} (${h.date}) is after the range end');
        if (prev != null) {
          expect(d.isBefore(prev), isFalse, reason: 'matches are not sorted');
        }
        prev = d;
      }
    });

    test('finds New Year\'s Day when the range covers 1 Jan', () async {
      final result = await HolidayService.checkTripDates(
        destination: 'Kuala Lumpur',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 2),
      );
      expect(result.hasHoliday, isTrue);
      expect(
        result.matchedHolidays.any((h) => h.name.contains('New Year')),
        isTrue,
      );
    });
  });

  group('resolveStateId — destination → stateId (task 1)', () {
    test('matches plain state names', () {
      expect(resolveStateId('Penang, Malaysia'), 'penang');
      expect(resolveStateId('Kuala Lumpur, Malaysia'), 'kuala-lumpur');
      expect(resolveStateId('Sabah'), 'sabah');
    });

    test('matches city/landmark keywords to their state', () {
      expect(resolveStateId('Langkawi, Kedah'), 'kedah');
      expect(resolveStateId('Cameron Highlands, Pahang'), 'pahang');
      expect(resolveStateId('Kota Kinabalu, Sabah'), 'sabah');
      expect(resolveStateId('George Town'), 'penang');
      expect(resolveStateId('Ipoh'), 'perak');
    });

    test('is case-insensitive', () {
      expect(resolveStateId('MALACCA'), 'melaka');
    });

    test('unknown destination falls back to custom (federal-only)', () {
      expect(resolveStateId('Bali, Indonesia'), 'custom');
      expect(resolveStateId(''), 'custom');
    });
  });
}
