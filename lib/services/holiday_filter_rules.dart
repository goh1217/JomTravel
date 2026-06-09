/// holiday_filter_rules.dart
/// Task 3: Rule-based holiday filter table
/// Maps holiday_type / holiday_name → avoid_categories + prioritise_categories

import 'holiday_service.dart';

/// Result of applying holiday filter rules.
class HolidayFilterResult {
  final List<String> avoidCategories;
  final List<String> prioritiseCategories;
  final String bannerMessage; // Task 5: display message

  const HolidayFilterResult({
    required this.avoidCategories,
    required this.prioritiseCategories,
    required this.bannerMessage,
  });

  bool get hasFilter =>
      avoidCategories.isNotEmpty || prioritiseCategories.isNotEmpty;
}

class HolidayFilterRules {
  /// Task 3: Static lookup table
  /// Key: lowercase keyword found in holiday name
  /// Value: { avoid: [], prioritise: [], banner: '' }
  static const List<_HolidayRule> _rules = [
    // ── Hari Raya Aidilfitri ─────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['raya', 'aidilfitri', 'eid'],
      avoid: ['shopping', 'mall'],
      prioritise: ['culture', 'food', 'nature', 'relaxation'],
      banner:
          "🌙 It's Hari Raya Aidilfitri — malls may be packed & some shops closed. Kampung sites, open houses & nature spots prioritised.",
    ),
    // ── Hari Raya Aidiladha ──────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['aidiladha', 'korban', 'qurban'],
      avoid: ['shopping'],
      prioritise: ['culture', 'nature', 'relaxation'],
      banner:
          "🐑 It's Hari Raya Aidiladha — a day for reflection. Nature retreats & cultural sites recommended.",
    ),
    // ── Chinese New Year ─────────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['chinese new year', 'thaipusam', 'cny'],
      avoid: ['shopping'],
      prioritise: ['culture', 'food', 'sightseeing'],
      banner:
          "🧧 It's Chinese New Year — malls are crowded. Celebrate with heritage streets, temples & local food instead.",
    ),
    // ── Thaipusam ────────────────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['thaipusam'],
      avoid: [],
      prioritise: ['culture', 'sightseeing'],
      banner:
          "🪔 It's Thaipusam — Batu Caves and temple areas may be very crowded. Plan early arrivals.",
    ),
    // ── Deepavali ────────────────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['deepavali', 'diwali'],
      avoid: ['shopping'],
      prioritise: ['culture', 'food', 'sightseeing'],
      banner:
          "🪔 It's Deepavali — Little India is festive but packed. Cultural sites & local eateries are great picks.",
    ),
    // ── Christmas ────────────────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['christmas'],
      avoid: [],
      prioritise: ['shopping', 'food', 'sightseeing'],
      banner:
          "🎄 It's Christmas — malls are festively decorated! Great time for shopping & city sightseeing.",
    ),
    // ── Merdeka / Malaysia Day ────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['merdeka', 'malaysia day', 'hari malaysia'],
      avoid: [],
      prioritise: ['culture', 'sightseeing', 'food'],
      banner:
          "🇲🇾 It's a National Day — expect parades & road closures around city centres. Heritage sites are great to visit.",
    ),
    // ── Wesak Day ────────────────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['wesak', 'vesak'],
      avoid: [],
      prioritise: ['culture', 'nature', 'relaxation'],
      banner:
          "☸️ It's Wesak Day — Buddhist temples are lively. A peaceful day for nature and culture.",
    ),
    // ── School Holidays ──────────────────────────────────────────────────────
    _HolidayRule(
      keywords: ['school holiday', 'cuti sekolah'],
      avoid: [],
      prioritise: ['nature', 'adventure', 'relaxation'],
      banner:
          "🏫 It's school holiday season — popular family spots may be busier than usual. Nature & offbeat spots recommended.",
    ),
    // ── Generic Public Holiday fallback ──────────────────────────────────────
    _HolidayRule(
      keywords: ['public holiday', 'holiday'],
      avoid: [],
      prioritise: ['nature', 'relaxation'],
      banner:
          "📅 It's a public holiday — some businesses may be closed. Nature & outdoor spots are great alternatives.",
    ),
  ];

  /// Task 3 & 4: Apply filter rules based on matched holidays.
  /// Returns avoid + prioritise categories + banner message.
  static HolidayFilterResult applyRules(List<MalaysiaHoliday> holidays) {
    if (holidays.isEmpty) {
      return const HolidayFilterResult(
        avoidCategories: [],
        prioritiseCategories: [],
        bannerMessage: '',
      );
    }

    // Use the first (most prominent) holiday
    final primary = holidays.first;
    final nameLower = primary.name.toLowerCase();

    for (final rule in _rules) {
      if (rule.keywords.any((k) => nameLower.contains(k))) {
        return HolidayFilterResult(
          avoidCategories: rule.avoid,
          prioritiseCategories: rule.prioritise,
          bannerMessage: rule.banner,
        );
      }
    }

    // No specific rule matched — generic fallback
    return HolidayFilterResult(
      avoidCategories: const [],
      prioritiseCategories: const ['nature', 'relaxation'],
      bannerMessage:
          "📅 It's ${primary.name} — plan ahead as some places may have adjusted hours.",
    );
  }

  /// Task 4: Filter and sort a list of AttractionCandidates based on rules.
  /// Avoided categories are moved to the bottom & marked.
  /// Prioritised categories are moved to the top.
  static List<T> applyToAttractions<T>({
    required List<T> attractions,
    required String Function(T) categoryOf,
    required HolidayFilterResult filter,
  }) {
    if (!filter.hasFilter) return attractions;

    final prioritised = <T>[];
    final neutral = <T>[];
    final avoided = <T>[];

    for (final a in attractions) {
      final cat = categoryOf(a).toLowerCase();
      if (filter.prioritiseCategories.contains(cat)) {
        prioritised.add(a);
      } else if (filter.avoidCategories.contains(cat)) {
        avoided.add(a);
      } else {
        neutral.add(a);
      }
    }

    return [...prioritised, ...neutral, ...avoided];
  }
}

class _HolidayRule {
  final List<String> keywords;
  final List<String> avoid;
  final List<String> prioritise;
  final String banner;

  const _HolidayRule({
    required this.keywords,
    required this.avoid,
    required this.prioritise,
    required this.banner,
  });
}