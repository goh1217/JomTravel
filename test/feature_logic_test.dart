// Deterministic unit tests for the weather/holiday/indoor-swap feature logic.
//
// These cover the pure functions behind the 7 tasks without needing a device,
// Firebase, or API keys:
//   - classifyActivityType        (3A: outdoor/indoor tagging)
//   - DayForecast.isRainy          (3B: 60% rain threshold)
//   - Holiday.appliesTo + data     (task 1: state-specific holidays)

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

  group('Holiday.appliesTo (task 1)', () {
    test('federal holidays apply to every state, including unknown/null', () {
      const h = Holiday(date: '2026-08-31', name: 'Merdeka', scope: 'federal');
      expect(h.appliesTo('MY-JHR'), isTrue);
      expect(h.appliesTo('MY-KUL'), isTrue);
      expect(h.appliesTo(null), isTrue);
    });

    test('state holidays apply only to their listed states', () {
      const h = Holiday(
        date: '2026-03-23',
        name: "Sultan of Johor's Birthday",
        scope: 'state',
        states: ['MY-JHR'],
      );
      expect(h.appliesTo('MY-JHR'), isTrue);
      expect(h.appliesTo('MY-KUL'), isFalse);
      expect(h.appliesTo(null), isFalse);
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

    test('every resolved stateId (except custom) maps to a known ISO code', () {
      const samples = [
        'Penang', 'Kuala Lumpur', 'Langkawi', 'Cameron Highlands',
        'Kota Kinabalu', 'Kuching', 'Malacca', 'Johor Bahru', 'Ipoh',
        'Seremban', 'Kangar', 'Kota Bharu', 'Kuala Terengganu', 'Putrajaya',
      ];
      for (final s in samples) {
        final id = resolveStateId(s);
        expect(id, isNot('custom'), reason: '"$s" should resolve');
        expect(stateIdToIso.keys, contains(id),
            reason: '"$s" → "$id" is not a known stateId');
      }
    });
  });

  group('curated national holiday data (task 1)', () {
    test('2026 national holidays exist and include the well-known days', () {
      final names2026 =
          (federalHolidaysByYear[2026] ?? []).map((e) => e.name).toList();
      expect(names2026, isNotEmpty);
      expect(names2026, contains('Wesak Day'));
      expect(names2026.any((n) => n.contains('Agong')), isTrue);
      expect(names2026.any((n) => n.contains('Merdeka')), isTrue);
    });

    test('every national holiday has a parseable ISO date', () {
      for (final entry in federalHolidaysByYear.entries) {
        for (final h in entry.value) {
          expect(DateTime.tryParse(h.date), isNotNull,
              reason: '${h.name} has an unparseable date "${h.date}"');
          expect(h.date.startsWith('${entry.key}'), isTrue,
              reason: '${h.name} date "${h.date}" is not in year ${entry.key}');
        }
      }
    });

    test('a national holiday applies to every state (e.g. Johor Wesak)', () {
      final wesak = (federalHolidaysByYear[2026] ?? [])
          .firstWhere((e) => e.name == 'Wesak Day');
      final h = Holiday(date: wesak.date, name: wesak.name, scope: 'federal');
      expect(h.appliesTo('MY-JHR'), isTrue);
      expect(h.date, '2026-05-31');
    });
  });

  group('curated state holiday data integrity (task 1)', () {
    test('all 16 Malaysian states/territories are mapped to ISO codes', () {
      expect(stateIdToIso.length, 16);
    });

    test('every curated holiday references a known ISO state code', () {
      final knownCodes = stateIdToIso.values.toSet();
      for (final entry in stateHolidaysByYear.entries) {
        for (final holiday in entry.value) {
          expect(holiday.states, isNotEmpty,
              reason: '${holiday.name} (${holiday.date}) has no states');
          for (final code in holiday.states) {
            expect(knownCodes, contains(code),
                reason: '${holiday.name} references unknown code $code');
          }
          expect(DateTime.tryParse(holiday.date), isNotNull,
              reason: '${holiday.name} has an unparseable date "${holiday.date}"');
        }
      }
    });
  });
}
