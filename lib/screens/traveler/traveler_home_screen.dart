import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/malaysia_data.dart';
import '../../data/my_state_holidays.dart';
import '../../services/auth_service.dart';
import '../../services/places_service.dart';
import '../../services/weather_service.dart';
import '../../utils/trip_rebuild.dart';
import '../../widgets/dietary_badge.dart';
import '../../widgets/shimmer.dart';
import '../../widgets/entrance.dart';
import 'itinerary_screen.dart';
import 'my_trips_screen.dart';
import 'plan_trip_screen.dart';

/// Rain-probability threshold above which the home screen surfaces a per-trip
/// weather alert. Lower than the itinerary screen's 60% so travellers see
/// "moderate" rain warnings earlier in the planning flow.
const double _kHomeRainAdvisoryThreshold = 40.0;

// Sunset-over-Langkawi palette — shared with the login screen so the whole app
// reads as one cohesive product instead of two designs bolted together.
const _ink = Color(0xFF0B1F1E);
const _deepTeal = Color(0xFF0F3D3A);
const _teal = Color(0xFF115E59);
const _sun = Color(0xFFF6A12B);
const _coral = Color(0xFFEF6F4E);
const _cream = Color(0xFFFFF8EF);

class TravelerHomeScreen extends StatelessWidget {
  const TravelerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userName = authService.currentUser?.name ?? 'Traveler';
    final dietaryPreference = authService.currentUser?.dietaryPreference;

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroSection(userName: userName, dietaryPreference: dietaryPreference),
              _ContentSection(userName: userName),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  final String userName;
  final String? dietaryPreference;
  const _HeroSection({required this.userName, this.dietaryPreference});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_ink, _deepTeal, _teal, _coral],
          stops: [0.0, 0.4, 0.72, 1.0],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selamat pagi ☀️',
                    style: TextStyle(color: _sun, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    userName,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Explore Malaysia — 16 states await',
                    style: TextStyle(color: _cream.withAlpha(180), fontSize: 12),
                  ),
                  // Dietary preference badge
                  if (dietaryPreference != null &&
                      dietaryPreference != 'None') ...[  
                    const SizedBox(height: 8),
                    DietaryBadge(
                      dietary: dietaryPreference!,
                      compact: true,
                      onDark: true,
                    ),
                  ],
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(38),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 12,
                      color: _sun,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'AI Ready',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _HomeStats(),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  /// Live count, or null while the underlying query is still loading (shows a
  /// shimmer placeholder instead of a number).
  final int? value;
  final String label;
  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(38),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 26,
              child: Center(
                child: value == null
                    ? const ShimmerBox(width: 28, height: 22, radius: 6)
                    : TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: value!),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => Text(
                          '$v',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(color: _cream.withAlpha(170), fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Home stats (real) ───────────────────────────────────────────────────────

/// Live traveler stats: upcoming trips, distinct states visited, and saved
/// spots (bookmarked business listings).
class _HomeStats extends StatefulWidget {
  const _HomeStats();

  @override
  State<_HomeStats> createState() => _HomeStatsState();
}

class _HomeStatsState extends State<_HomeStats> {
  int _upcoming = 0;
  int _states = 0;
  int _saved = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final fs = FirebaseFirestore.instance;
      final tripsSnap =
          await fs.collection('trips').where('userId', isEqualTo: uid).get();

      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      var upcoming = 0;
      final stateSet = <String>{};
      for (final doc in tripsSnap.docs) {
        final data = doc.data();
        final end = DateTime.tryParse(data['endDate']?.toString() ?? '');
        if (end != null && !end.isBefore(todayDate)) upcoming++;
        final dest = data['destination']?.toString() ?? '';
        final sid = resolveStateId(dest);
        if (sid.isNotEmpty && sid != 'custom') stateSet.add(sid);
      }

      final savedSnap = await fs
          .collection('users')
          .doc(uid)
          .collection('savedAttractions')
          .get();

      if (mounted) {
        setState(() {
          _upcoming = upcoming;
          _states = stateSet.length;
          _saved = savedSnap.docs.length;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(value: _loading ? null : _upcoming, label: 'Upcoming Trips'),
        const SizedBox(width: 12),
        _StatCard(value: _loading ? null : _states, label: 'States Visited'),
        const SizedBox(width: 12),
        _StatCard(value: _loading ? null : _saved, label: 'Saved Spots'),
      ],
    );
  }
}

// ── Content ───────────────────────────────────────────────────────────────────

class _ContentSection extends StatelessWidget {
  final String userName;
  const _ContentSection({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          FadeSlideIn(delay: const Duration(milliseconds: 60), child: _WeatherAlert()),
          const SizedBox(height: 16),
          FadeSlideIn(delay: const Duration(milliseconds: 140), child: _TripsSection()),
          const SizedBox(height: 16),
          FadeSlideIn(delay: const Duration(milliseconds: 220), child: _TrendingSection()),
          const SizedBox(height: 16),
          FadeSlideIn(delay: const Duration(milliseconds: 300), child: _PlanByState()),
          const SizedBox(height: 16),
          FadeSlideIn(delay: const Duration(milliseconds: 380), child: _PlanCTA()),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ── Weather alert ─────────────────────────────────────────────────────────────

/// Surfaces a real, per-trip rain advisory on the home dashboard.
///
/// Picks the nearest upcoming (or in-progress) trip for the signed-in user,
/// geocodes its destination via Places API, fetches the daily forecast from
/// Open-Meteo, and renders an amber banner when any day in the trip exceeds
/// [_kHomeRainAdvisoryThreshold]. Renders nothing when there is no upcoming
/// trip, no coordinates, or no concerning rain in the forecast horizon.
class _WeatherAlert extends StatefulWidget {
  @override
  State<_WeatherAlert> createState() => _WeatherAlertState();
}

class _WeatherAlertState extends State<_WeatherAlert> {
  bool _loading = true;
  _HomeRainAdvisory? _advisory;

  @override
  void initState() {
    super.initState();
    _loadAdvisory();
  }

  Future<void> _loadAdvisory() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      debugPrint('[WeatherAlert] No signed-in user — skipping.');
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final query = await FirebaseFirestore.instance
          .collection('trips')
          .where('userId', isEqualTo: uid)
          .get();
      debugPrint('[WeatherAlert] Loaded ${query.docs.length} trips for user.');

      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      // Find the nearest upcoming or in-progress trip.
      QueryDocumentSnapshot<Map<String, dynamic>>? nearest;
      DateTime? nearestStart;
      DateTime? nearestEnd;
      for (final doc in query.docs) {
        final data = doc.data();
        final start = DateTime.tryParse(data['startDate']?.toString() ?? '');
        final end = DateTime.tryParse(data['endDate']?.toString() ?? '');
        if (start == null || end == null) continue;
        if (end.isBefore(todayDate)) continue; // already finished
        if (nearestStart == null || start.isBefore(nearestStart)) {
          nearest = doc;
          nearestStart = start;
          nearestEnd = end;
        }
      }

      if (nearest == null || nearestStart == null || nearestEnd == null) {
        debugPrint('[WeatherAlert] No upcoming or in-progress trip found.');
        if (mounted) setState(() => _loading = false);
        return;
      }

      final data = nearest.data();
      final destination = (data['destination'] as String?) ?? '';
      debugPrint(
          '[WeatherAlert] Nearest trip: "$destination" ${_iso(nearestStart)}..${_iso(nearestEnd)}');
      if (destination.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      // Resolve coords from the destination string. PlacesService caches IDs
      // so repeated home-screen visits are cheap.
      final weatherSvc = WeatherService();
      double? lat;
      double? lng;
      final info = await PlacesService().getPlaceInfo(destination, '');
      if (info?.lat != null && info?.lng != null) {
        lat = info!.lat;
        lng = info.lng;
        debugPrint('[WeatherAlert] Coords resolved via Places: $lat, $lng.');
      } else {
        // Quota-free fallback so the advisory survives a Places 429.
        final coords = await weatherSvc.geocode(destination);
        if (coords != null) {
          lat = coords.lat;
          lng = coords.lng;
          debugPrint('[WeatherAlert] Coords resolved via geocoding: $lat, $lng.');
        }
      }
      if (lat == null || lng == null) {
        debugPrint('[WeatherAlert] No coords for "$destination".');
        if (mounted) setState(() => _loading = false);
        return;
      }

      // Clamp the forecast window to today..endDate so we never query past
      // dates Open-Meteo cannot return.
      final fetchStart = nearestStart.isBefore(todayDate)
          ? todayDate
          : nearestStart;
      final forecast = await weatherSvc.fetchDailyForecast(
        latitude: lat,
        longitude: lng,
        start: fetchStart,
        end: nearestEnd,
      );
      debugPrint(
          '[WeatherAlert] Forecast rows: ${forecast.length}. Probs: ${forecast.map((f) => f.rainProbPct?.round()).toList()}');

      // Pick the highest-rain day in the window.
      DayForecast? peak;
      for (final f in forecast) {
        if (f.rainProbPct == null) continue;
        if (peak == null || (f.rainProbPct! > (peak.rainProbPct ?? 0))) {
          peak = f;
        }
      }

      if (peak == null ||
          peak.rainProbPct == null ||
          peak.rainProbPct! < _kHomeRainAdvisoryThreshold) {
        debugPrint(
            '[WeatherAlert] Peak rain ${peak?.rainProbPct?.round()}% below threshold ${_kHomeRainAdvisoryThreshold.toInt()}% — hiding banner.');
        if (mounted) setState(() => _loading = false);
        return;
      }

      debugPrint(
          '[WeatherAlert] Showing advisory: $destination ${peak.rainProbPct!.round()}% on ${_iso(peak.date)}.');

      if (mounted) {
        setState(() {
          _loading = false;
          _advisory = _HomeRainAdvisory(
            destination: destination,
            rainPct: peak!.rainProbPct!.round(),
            date: peak.date,
          );
        });
      }
    } catch (e) {
      debugPrint('[WeatherAlert] Unexpected error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (_loading || _advisory == null) return const SizedBox.shrink();

    final adv = _advisory!;
    return Container(
      decoration: BoxDecoration(
        color: kAmber50,
        border: Border.all(color: kAmber200),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: kAmber500, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Weather Alert 🌦️',
                  style: TextStyle(
                    color: kAmber900,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${adv.destination}: ${adv.rainPct}% rain forecast on ${adv.dateLabel}. Bring a light jacket!',
                  style: TextStyle(color: kAmber700, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// In-memory record returned by the home-screen weather lookup.
class _HomeRainAdvisory {
  final String destination;
  final int rainPct;
  final DateTime date;
  const _HomeRainAdvisory({
    required this.destination,
    required this.rainPct,
    required this.date,
  });

  String get dateLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }
}

// ── My Trips ──────────────────────────────────────────────────────────────────

class _TripsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Trips 🇲🇾',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyTripsScreen()),
                  ),
                  child: const Row(
                    children: [
                      Text(
                        'See All',
                        style: TextStyle(
                          color: kSlate500,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 14, color: kSlate500),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PlanTripScreen()),
                  ),
                  child: const Row(
                    children: [
                      Text(
                        'Plan New',
                        style: TextStyle(
                          color: _teal,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 14, color: _teal),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (uid == null)
          _buildEmptyTrips(context)
        else
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('trips')
                .where('userId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const ShimmerBox(
                  width: double.infinity,
                  height: 160,
                  radius: 16,
                );
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) return _buildEmptyTrips(context);

              // Sort by createdAt descending in memory
              final sortedDocs = List<QueryDocumentSnapshot>.from(docs)
                ..sort((a, b) {
                  final aTime =
                      (a.data() as Map<String, dynamic>)['createdAt']
                          as Timestamp?;
                  final bTime =
                      (b.data() as Map<String, dynamic>)['createdAt']
                          as Timestamp?;
                  if (aTime == null && bTime == null) return 0;
                  if (aTime == null) return 1;
                  if (bTime == null) return -1;
                  return bTime.compareTo(aTime);
                });
              final limitedDocs = sortedDocs.take(3).toList();

              return Column(
                children: limitedDocs.map((d) {
                  final info = TripCardInfo.fromFirestore(
                    d.id,
                    d.data() as Map<String, dynamic>,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _FirebaseTripCard(info: info),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _buildEmptyTrips(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PlanTripScreen()),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kSlate100),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            Icon(Icons.add_circle_outline, color: kBlue600, size: 28),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No trips yet',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kSlate700,
                  ),
                ),
                Text(
                  'Tap to plan your first trip!',
                  style: TextStyle(fontSize: 11, color: kSlate400),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FirebaseTripCard extends StatelessWidget {
  final TripCardInfo info;
  const _FirebaseTripCard({required this.info});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            ),
          ),
        );
        try {
          final itinerary = await rebuildItineraryFromFirestore(
            info.rawDoc,
            fetchPhotos: true,
          );
          if (context.mounted) {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ItineraryScreen(itinerary: itinerary),
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Failed to load trip: $e')));
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kSlate100),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 160,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  info.coverImageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => Container(
                    color: kSlate200,
                    child: const Icon(Icons.image, color: kSlate400),
                  ),
                  loadingBuilder: (ctx, child, progress) =>
                      progress == null ? child : Container(color: kSlate100),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xA6000000)],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(230),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${info.durationDays}d trip',
                      style: const TextStyle(
                        color: kSlate700,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: kGreen500,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '✓ AI Generated',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info.destination,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              size: 10,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${info.startDate} – ${info.endDate}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.people,
                              size: 10,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${info.travelers} pax',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Trending ──────────────────────────────────────────────────────────────────

class _TrendingSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.trending_up, color: _coral, size: 16),
            SizedBox(width: 6),
            Text(
              'Trending in Malaysia',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: kTrendingDestinations
                .map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _TrendingCard(dest: d),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _TrendingCard extends StatelessWidget {
  final TrendingDestination dest;
  const _TrendingCard({required this.dest});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 136,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlate100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 90,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _netImg(dest.image),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: kGreen500,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        dest.trending,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dest.name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kSlate700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dest.state,
                    style: const TextStyle(fontSize: 10, color: kSlate400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Plan by State ─────────────────────────────────────────────────────────────

class _PlanByState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final displayStates = kMalaysiaStates.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Plan by State',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _ink,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.2,
          children: displayStates
              .map(
                (s) => GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PlanTripScreen()),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kSlate100),
                      boxShadow: const [
                        BoxShadow(color: Color(0x0A000000), blurRadius: 4),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(s.emoji, style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 4),
                        Text(
                          s.name,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: kSlate700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

// ── Plan CTA ──────────────────────────────────────────────────────────────────

class _PlanCTA extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PlanTripScreen()),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_deepTeal, _ink]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _ink.withAlpha(51),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Plan Your Malaysia Adventure',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'AI builds your perfect itinerary by state',
                    style: TextStyle(color: Color(0xFFFDE8C8), fontSize: 11),
                  ),
                ],
              ),
            ),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(51),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helper ────────────────────────────────────────────────────────────────────

Widget _netImg(String url) {
  return Image.network(
    url,
    fit: BoxFit.cover,
    errorBuilder: (ctx, err, stack) => Container(
      color: kSlate200,
      child: const Icon(Icons.image, color: kSlate400),
    ),
    loadingBuilder: (ctx, child, progress) =>
        progress == null ? child : Container(color: kSlate100),
  );
}
