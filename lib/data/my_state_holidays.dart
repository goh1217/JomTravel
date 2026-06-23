/// Destination → app `stateId` resolution.
///
/// Maps a free-text destination string (e.g. `"Cameron Highlands, Pahang"`,
/// `"George Town"`) to the app-level `stateId` used across the app. Used by
/// `trip_rebuild` so Firestore-built trips — whose docs only store a
/// destination string — still resolve to a state.
///
/// Note: actual public-holiday data now lives in [HolidayService]
/// (`lib/services/holiday_service.dart`); the previously curated federal/state
/// tables here were removed when that service became the single source.
library;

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
