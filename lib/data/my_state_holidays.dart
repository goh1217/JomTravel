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
