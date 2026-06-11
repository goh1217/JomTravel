/// State-specific Malaysian public holidays.
///
/// Nager.Date covers federal/national holidays well but does NOT reliably
/// expose Malaysian state-specific observances (Sultan birthdays, state
/// Thaipusam, Federal Territory Day, Pesta Kaamatan, Gawai Dayak, etc.).
/// We curate them locally and merge with the Nager.Date results inside
/// [HolidayService].
///
/// Maintenance: refresh once per calendar year — most dates are confirmed
/// only in the gazette of the prior year.
library;

/// Maps internal `stateId` (used across the app) to the canonical ISO-3166-2
/// MY subdivision code (e.g. 'kuala-lumpur' → 'MY-KUL').
const Map<String, String> stateIdToIso = {
  'kuala-lumpur': 'MY-KUL',
  'putrajaya': 'MY-PJY',
  'labuan': 'MY-LBN',
  'selangor': 'MY-SGR',
  'penang': 'MY-PNG',
  'johor': 'MY-JHR',
  'melaka': 'MY-MLK',
  'negeri-sembilan': 'MY-NSN',
  'pahang': 'MY-PHG',
  'perak': 'MY-PRK',
  'perlis': 'MY-PLS',
  'kedah': 'MY-KDH',
  'kelantan': 'MY-KTN',
  'terengganu': 'MY-TRG',
  'sabah': 'MY-SBH',
  'sarawak': 'MY-SWK',
};

/// Ordered keyword → `stateId` table for resolving a free-text destination
/// (e.g. `"Cameron Highlands, Pahang"`, `"George Town"`) to the app-level
/// state id. More specific city/landmark keywords come first so they win over
/// broader state-name matches. Used by [resolveStateId].
///
/// Keep keywords lowercase; matching is done on a lowercased destination.
const List<MapEntry<String, String>> _destinationKeywords = [
  // Federal territories
  MapEntry('putrajaya', 'putrajaya'),
  MapEntry('labuan', 'labuan'),
  MapEntry('kuala lumpur', 'kuala-lumpur'),
  // Penang
  MapEntry('george town', 'penang'),
  MapEntry('georgetown', 'penang'),
  MapEntry('butterworth', 'penang'),
  MapEntry('penang', 'penang'),
  MapEntry('pulau pinang', 'penang'),
  // Kedah
  MapEntry('langkawi', 'kedah'),
  MapEntry('alor setar', 'kedah'),
  MapEntry('kedah', 'kedah'),
  // Pahang
  MapEntry('cameron highlands', 'pahang'),
  MapEntry('cameron', 'pahang'),
  MapEntry('genting', 'pahang'),
  MapEntry('kuantan', 'pahang'),
  MapEntry('fraser', 'pahang'),
  MapEntry('tioman', 'pahang'),
  MapEntry('pahang', 'pahang'),
  // Sabah
  MapEntry('kota kinabalu', 'sabah'),
  MapEntry('sandakan', 'sabah'),
  MapEntry('sabah', 'sabah'),
  // Sarawak
  MapEntry('kuching', 'sarawak'),
  MapEntry('miri', 'sarawak'),
  MapEntry('sarawak', 'sarawak'),
  // Melaka
  MapEntry('malacca', 'melaka'),
  MapEntry('melaka', 'melaka'),
  // Johor
  MapEntry('johor bahru', 'johor'),
  MapEntry('desaru', 'johor'),
  MapEntry('johor', 'johor'),
  // Selangor
  MapEntry('shah alam', 'selangor'),
  MapEntry('petaling jaya', 'selangor'),
  MapEntry('subang', 'selangor'),
  MapEntry('klang', 'selangor'),
  MapEntry('selangor', 'selangor'),
  // Negeri Sembilan
  MapEntry('port dickson', 'negeri-sembilan'),
  MapEntry('seremban', 'negeri-sembilan'),
  MapEntry('negeri sembilan', 'negeri-sembilan'),
  // Perak
  MapEntry('ipoh', 'perak'),
  MapEntry('taiping', 'perak'),
  MapEntry('pangkor', 'perak'),
  MapEntry('perak', 'perak'),
  // Perlis
  MapEntry('kangar', 'perlis'),
  MapEntry('perlis', 'perlis'),
  // Kelantan
  MapEntry('kota bharu', 'kelantan'),
  MapEntry('kelantan', 'kelantan'),
  // Terengganu
  MapEntry('kuala terengganu', 'terengganu'),
  MapEntry('redang', 'terengganu'),
  MapEntry('perhentian', 'terengganu'),
  MapEntry('terengganu', 'terengganu'),
];

/// Resolves a free-text [destination] string to an app-level `stateId`
/// (e.g. `"Cameron Highlands, Pahang"` → `'pahang'`).
///
/// Returns `'custom'` when nothing matches — callers degrade to federal-only
/// holidays, which is the previous behaviour. This is what unlocks
/// state-specific holiday detection for Firestore-built trips, whose docs only
/// store a destination string and not a stateId.
String resolveStateId(String destination) {
  final lower = destination.toLowerCase();
  for (final entry in _destinationKeywords) {
    if (lower.contains(entry.key)) return entry.value;
  }
  return 'custom';
}

/// One curated national (federal) Malaysian public holiday.
class NationalHolidayEntry {
  /// ISO date `YYYY-MM-DD` in Asia/Kuala_Lumpur.
  final String date;

  /// Localised display name.
  final String name;

  const NationalHolidayEntry({required this.date, required this.name});
}

/// Hand-curated NATIONWIDE Malaysian public holidays per calendar year.
///
/// Why curated and not from an API: Nager.Date — the only free, key-less
/// holiday API — returns `204 No Content` for every Malaysia year (it has no
/// MY coverage), and most other providers need an API key. Curating the
/// national list keeps the feature free, accurate, offline-capable, and immune
/// to web CORS issues.
///
/// Maintenance: lunar/Islamic dates (Hari Raya, Wesak, Deepavali, Awal
/// Muharram, Maulidur Rasul) shift yearly and are gazette-confirmed — refresh
/// this map once per year against the official JPA calendar.
const Map<int, List<NationalHolidayEntry>> federalHolidaysByYear = {
  2026: [
    NationalHolidayEntry(date: '2026-01-01', name: "New Year's Day"),
    NationalHolidayEntry(date: '2026-02-17', name: 'Chinese New Year'),
    NationalHolidayEntry(date: '2026-02-18', name: 'Chinese New Year (Second Day)'),
    NationalHolidayEntry(date: '2026-03-20', name: 'Hari Raya Aidilfitri'),
    NationalHolidayEntry(date: '2026-03-21', name: 'Hari Raya Aidilfitri (Second Day)'),
    NationalHolidayEntry(date: '2026-05-01', name: 'Labour Day'),
    NationalHolidayEntry(date: '2026-05-27', name: 'Hari Raya Aidiladha'),
    NationalHolidayEntry(date: '2026-05-31', name: 'Wesak Day'),
    NationalHolidayEntry(date: '2026-06-01', name: "Yang di-Pertuan Agong's Birthday"),
    NationalHolidayEntry(date: '2026-06-16', name: 'Awal Muharram (Maal Hijrah)'),
    NationalHolidayEntry(date: '2026-08-25', name: "Maulidur Rasul"),
    NationalHolidayEntry(date: '2026-08-31', name: 'National Day (Merdeka)'),
    NationalHolidayEntry(date: '2026-09-16', name: 'Malaysia Day'),
    NationalHolidayEntry(date: '2026-11-08', name: 'Deepavali'),
    NationalHolidayEntry(date: '2026-12-25', name: 'Christmas Day'),
  ],
};

/// One curated state-specific holiday.
class StateHolidayEntry {
  /// ISO date `YYYY-MM-DD` in Asia/Kuala_Lumpur.
  final String date;

  /// Localised display name.
  final String name;

  /// ISO state codes the day is observed in (e.g. `['MY-KUL', 'MY-PJY']`).
  final List<String> states;

  const StateHolidayEntry({
    required this.date,
    required this.name,
    required this.states,
  });
}

/// Hand-curated state-specific holidays per calendar year.
///
/// Numbers are based on the latest gazetted MY public holiday calendar at the
/// time of authoring. Federal/national holidays (Hari Raya, CNY, Deepavali,
/// Wesak, Merdeka, Malaysia Day, etc.) are intentionally omitted — they come
/// from Nager.Date so we don't double-count.
const Map<int, List<StateHolidayEntry>> stateHolidaysByYear = {
  2026: [
    StateHolidayEntry(
      date: '2026-02-01',
      name: 'Federal Territory Day',
      states: ['MY-KUL', 'MY-PJY', 'MY-LBN'],
    ),
    StateHolidayEntry(
      date: '2026-02-01',
      name: 'Thaipusam',
      states: [
        'MY-KUL', 'MY-PJY', 'MY-SGR', 'MY-NSN', 'MY-PRK', 'MY-PNG', 'MY-JHR',
      ],
    ),
    StateHolidayEntry(
      date: '2026-03-23',
      name: "Sultan of Johor's Birthday",
      states: ['MY-JHR'],
    ),
    StateHolidayEntry(
      date: '2026-04-15',
      name: 'Declaration of Malacca as a Historical City',
      states: ['MY-MLK'],
    ),
    StateHolidayEntry(
      date: '2026-04-26',
      name: "Sultan of Terengganu's Birthday",
      states: ['MY-TRG'],
    ),
    StateHolidayEntry(
      date: '2026-05-07',
      name: 'Hari Hol Pahang',
      states: ['MY-PHG'],
    ),
    StateHolidayEntry(
      date: '2026-05-17',
      name: 'Raja Perlis Birthday',
      states: ['MY-PLS'],
    ),
    StateHolidayEntry(
      date: '2026-05-30',
      name: 'Pesta Kaamatan',
      states: ['MY-SBH', 'MY-LBN'],
    ),
    StateHolidayEntry(
      date: '2026-05-31',
      name: 'Pesta Kaamatan (Day 2)',
      states: ['MY-SBH', 'MY-LBN'],
    ),
    StateHolidayEntry(
      date: '2026-06-01',
      name: 'Gawai Dayak',
      states: ['MY-SWK'],
    ),
    StateHolidayEntry(
      date: '2026-06-02',
      name: 'Gawai Dayak (Day 2)',
      states: ['MY-SWK'],
    ),
    StateHolidayEntry(
      date: '2026-07-07',
      name: 'Georgetown World Heritage City Day',
      states: ['MY-PNG'],
    ),
    StateHolidayEntry(
      date: '2026-07-12',
      name: 'Penang Governor Birthday',
      states: ['MY-PNG'],
    ),
    StateHolidayEntry(
      date: '2026-07-22',
      name: 'Sarawak Day',
      states: ['MY-SWK'],
    ),
    StateHolidayEntry(
      date: '2026-07-30',
      name: 'Sultan of Pahang Birthday',
      states: ['MY-PHG'],
    ),
    StateHolidayEntry(
      date: '2026-09-04',
      name: 'Sarawak Head of State Birthday',
      states: ['MY-SWK'],
    ),
    StateHolidayEntry(
      date: '2026-10-03',
      name: 'Sabah Head of State Birthday',
      states: ['MY-SBH'],
    ),
    StateHolidayEntry(
      date: '2026-10-11',
      name: "Sultan of Perak's Birthday",
      states: ['MY-PRK'],
    ),
    StateHolidayEntry(
      date: '2026-11-07',
      name: 'Sultan of Kelantan Birthday',
      states: ['MY-KTN'],
    ),
    StateHolidayEntry(
      date: '2026-12-11',
      name: "Sultan of Selangor's Birthday",
      states: ['MY-SGR'],
    ),
    StateHolidayEntry(
      date: '2026-12-24',
      name: 'Christmas Eve',
      states: ['MY-SBH'],
    ),
  ],
};
