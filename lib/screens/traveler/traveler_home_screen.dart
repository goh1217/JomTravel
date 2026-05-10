import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/malaysia_data.dart';
import '../../services/auth_service.dart';
import 'itinerary_screen.dart';
import 'plan_trip_screen.dart';

class TravelerHomeScreen extends StatelessWidget {
  const TravelerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userName = authService.currentUser?.name ?? 'Traveler';

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroSection(userName: userName),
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
  const _HeroSection({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF3730A3)],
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
                  Text('Selamat pagi ☀️',
                      style: TextStyle(color: Colors.blue[200], fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Explore Malaysia — 16 states await',
                    style: TextStyle(color: Colors.blue[200], fontSize: 12),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(38),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 12, color: Colors.yellow[300]),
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
          Row(
            children: [
              _StatCard(value: '2', label: 'Upcoming Trips'),
              const SizedBox(width: 12),
              _StatCard(value: '5', label: 'States Visited'),
              const SizedBox(width: 12),
              _StatCard(value: '31', label: 'Hours Saved'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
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
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.blue[200], fontSize: 9)),
          ],
        ),
      ),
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
          _WeatherAlert(),
          const SizedBox(height: 16),
          _TripsSection(),
          const SizedBox(height: 16),
          _TrendingSection(),
          const SizedBox(height: 16),
          _PlanByState(),
          const SizedBox(height: 16),
          _PlanCTA(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ── Weather alert ─────────────────────────────────────────────────────────────

class _WeatherAlert extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kAmber50,
        border: Border.all(color: kAmber200),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))],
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
                  'Kuala Lumpur: 40% chance of afternoon rain on Apr 16–17. Bring a light jacket!',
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

// ── My Trips ──────────────────────────────────────────────────────────────────

class _TripsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Trips 🇲🇾',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.bold, color: kSlate800),
            ),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PlanTripScreen())),
              child: Row(
                children: const [
                  Text('Plan New',
                      style: TextStyle(
                          color: kBlue600,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  Icon(Icons.chevron_right, size: 14, color: kBlue600),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...kMockTrips.map((trip) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TripCard(trip: trip),
            )),
      ],
    );
  }
}

class _TripCard extends StatelessWidget {
  final MockTrip trip;
  const _TripCard({required this.trip});

  TripItinerary get _itinerary => trip.id == '2' ? kPenangItinerary : kKLItinerary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ItineraryScreen(itinerary: _itinerary),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kSlate100),
          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 160,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _netImg(trip.image),
                // gradient overlay
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xA6000000)],
                    ),
                  ),
                ),
                // days away badge
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(230),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${trip.daysUntil}d away',
                      style: const TextStyle(
                          color: kSlate700,
                          fontSize: 10,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                // status badge
                Positioned(
                  top: 10, left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: trip.optimizedRoute
                          ? kGreen500
                          : Colors.white.withAlpha(76),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      trip.optimizedRoute ? '✓ AI Optimized' : 'Planning',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                // destination info
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(trip.destination,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 10, color: Colors.white70),
                            const SizedBox(width: 4),
                            Text(trip.dates,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 10)),
                            const SizedBox(width: 12),
                            Text(trip.transport,
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 10)),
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
            Icon(Icons.trending_up, color: kBlue600, size: 16),
            SizedBox(width: 6),
            Text('Trending in Malaysia',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: kSlate800)),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: kTrendingDestinations
                .map((d) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _TrendingCard(dest: d),
                    ))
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
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))],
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
                    top: 8, right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: kGreen500,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(dest.trending,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold)),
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
                  Text(dest.name,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: kSlate700)),
                  const SizedBox(height: 2),
                  Text(dest.state,
                      style: const TextStyle(fontSize: 10, color: kSlate400)),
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
  static const _states = [
    {'id': 'kuala-lumpur', 'name': 'KL', 'emoji': '🏙️'},
    {'id': 'penang', 'name': 'Penang', 'emoji': '🎨'},
    {'id': 'kedah', 'name': 'Langkawi', 'emoji': '⛵'},
    {'id': 'melaka', 'name': 'Melaka', 'emoji': '🏛️'},
    {'id': 'pahang', 'name': 'Cameron', 'emoji': '🌿'},
    {'id': 'sabah', 'name': 'Sabah', 'emoji': '🏔️'},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Plan by State',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: kSlate800)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.2,
          children: _states
              .map((s) => GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlanTripScreen()),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kSlate100),
                        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4)],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(s['emoji']!, style: const TextStyle(fontSize: 22)),
                          const SizedBox(height: 4),
                          Text(s['name']!,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: kSlate700)),
                        ],
                      ),
                    ),
                  ))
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
          context, MaterialPageRoute(builder: (_) => const PlanTripScreen())),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [kBlue600, kIndigo600],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: kBlue600.withAlpha(51),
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
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'AI builds your perfect itinerary by state',
                    style: TextStyle(color: Color(0xFFBFDBFE), fontSize: 11),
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
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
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
    errorBuilder: (_, __, ___) =>
        Container(color: kSlate200, child: const Icon(Icons.image, color: kSlate400)),
    loadingBuilder: (_, child, p) =>
        p == null ? child : Container(color: kSlate100),
  );
}
