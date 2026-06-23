import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../data/malaysia_data.dart';
import '../../models/attraction_candidate.dart';
import '../../models/published_journey.dart';
import '../../services/auth_service.dart';
import '../../services/journey_service.dart';
import '../../widgets/publish_journey_dialog.dart';
import 'attraction_detail_screen.dart';
import 'route_map_screen.dart';
import 'attraction_selection_screen.dart';
import '../../widgets/places_autocomplete_field.dart';
import '../../services/places_service.dart';
import '../../services/weather_service.dart';
import '../../services/holiday_service.dart';
import 'packing_list_screen.dart';
import 'traveler_shell.dart';

/// Day rain probability above which outdoor activities get a warning chip.
const double _kRainWarnThreshold = 60.0;

class ItineraryScreen extends StatefulWidget {
  final TripItinerary itinerary;

  /// When opened from the Community feed, the screen is read-only: no Edit /
  /// Publish (the trip isn't the viewer's own). [journeySource] is the published
  /// journey being previewed, enabling a Clone action instead.
  final bool readOnly;
  final PublishedJourney? journeySource;

  const ItineraryScreen({
    super.key,
    required this.itinerary,
    this.readOnly = false,
    this.journeySource,
  });

  @override
  State<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends State<ItineraryScreen> {
  int _selectedDay = 0;
  int _activeTab = 0;
  int _activeActivity = 0;
  bool _editMode = false;
  final List<bool> _packedClothing = [];
  final List<bool> _packedEssentials = [];

  /// Transport budget (RM) entered by the user on the Transport tab.
  /// Null means no budget set — colors stay neutral, list still sorts cheapest first.
  double? _transportBudget;
  final TextEditingController _transportBudgetCtrl = TextEditingController();

  /// Mutable copy of the itinerary's days so the user can add/remove stops.
  late List<_EditableDay> _days;

  // ── Weather + holiday integration (PR B) ──────────────────────────────────
  final WeatherService _weatherSvc = WeatherService();

  /// Day index (matches `_days`) → max precipitation probability (0–100).
  /// Absent key means "no forecast" (date out of range or fetch failed).
  final Map<int, double?> _dayRainProb = {};

  /// Holidays that fall inside this trip's date range (main's API).
  List<MalaysiaHoliday> _holidays = [];

  static const _tabs = ['Itinerary', 'Transport', 'Docs', 'Packing'];

  @override
  void initState() {
    super.initState();
    _packedClothing.addAll(
      List.filled(widget.itinerary.clothingPacking.length, false),
    );
    _packedEssentials.addAll(
      List.filled(widget.itinerary.essentialsPacking.length, false),
    );
    _days = widget.itinerary.days
        .map(
          (d) => _EditableDay(
            day: d.day,
            date: d.date,
            activities: List<Activity>.from(d.activities),
          ),
        )
        .toList();
    _loadWeatherAndHolidays();
  }

  /// Fetches per-day rain probability from Open-Meteo and the list of MY
  /// holidays that overlap the trip dates. Best-effort: failures silently
  /// degrade (no rain chips, no holiday chips), the rest of the screen works.
  Future<void> _loadWeatherAndHolidays() async {
    // Parse each day's date — old/legacy docs may have non-ISO strings.
    final dates = <int, DateTime>{};
    for (var i = 0; i < _days.length; i++) {
      final parsed = DateTime.tryParse(_days[i].date);
      if (parsed != null) dates[i] = parsed;
    }
    if (dates.isEmpty) return;

    // Pick a representative lat/lng — first activity that has coordinates.
    double? lat;
    double? lng;
    for (final d in _days) {
      for (final a in d.activities) {
        if (a.lat != null && a.lng != null) {
          lat = a.lat;
          lng = a.lng;
          break;
        }
      }
      if (lat != null) break;
    }

    // Holidays don't need lat/lng, just the destination + date range. The
    // service resolves the state from the destination string internally.
    final tripStart = dates.values.reduce((a, b) => a.isBefore(b) ? a : b);
    final tripEnd = dates.values.reduce((a, b) => a.isAfter(b) ? a : b);
    try {
      final result = await HolidayService.checkTripDates(
        destination: _itin.destination,
        startDate: tripStart,
        endDate: tripEnd,
      );
      if (mounted) setState(() => _holidays = result.matchedHolidays);
    } catch (_) {/* silent */}

    // Quota-free fallback: when no activity carried Places coordinates (e.g.
    // the Places API was rate-limited at build time), geocode the destination
    // via Open-Meteo so rain warnings still work.
    if (lat == null || lng == null) {
      final coords = await _weatherSvc.geocode(_itin.destination);
      if (coords == null) return;
      lat = coords.lat;
      lng = coords.lng;
    }

    try {
      final forecast = await _weatherSvc.fetchDailyForecast(
        latitude: lat,
        longitude: lng,
        start: tripStart,
        end: tripEnd,
      );
      final byDate = {for (final f in forecast) _ymd(f.date): f};
      dates.forEach((dayIdx, dt) {
        final f = byDate[_ymd(dt)];
        _dayRainProb[dayIdx] = f?.rainProbPct;
      });
      if (mounted) setState(() {});
    } catch (_) {/* silent */}
  }

  /// Holidays whose date matches `_days[dayIdx]`. Normalizes both the day's
  /// stored date string and the holiday's `DateTime` to `YYYY-MM-DD` so
  /// legacy/non-ISO values still match.
  List<MalaysiaHoliday> _holidaysForDay(int dayIdx) {
    if (dayIdx >= _days.length) return const [];
    final raw = _days[dayIdx].date;
    if (raw.isEmpty) return const [];
    final parsed = DateTime.tryParse(raw);
    final iso = parsed != null ? _ymd(parsed) : raw;
    return _holidays.where((h) => _ymd(h.date) == iso).toList();
  }

  static String _ymd(DateTime d) {
    final dl = d.toLocal();
    final mm = dl.month.toString().padLeft(2, '0');
    final dd = dl.day.toString().padLeft(2, '0');
    return '${dl.year}-$mm-$dd';
  }

  TripItinerary get _itin => widget.itinerary;

  /// Publishes this (own) trip to the Community feed. Re-reads the raw trip doc
  /// so the full generatedPlan + params travel with the published journey.
  Future<void> _publishTrip() async {
    final docId = widget.itinerary.id;
    if (docId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save the trip before publishing.')),
      );
      return;
    }

    final days = widget.itinerary.days.length;
    final city = widget.itinerary.destination.split(',').first.trim();
    final details = await showPublishJourneyDialog(
      context,
      defaultTitle: '$days-Day $city Trip',
    );
    if (details == null || !mounted) return;

    final auth = Provider.of<AuthService>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('trips')
          .doc(docId)
          .get();
      if (!snap.exists) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Trip not found.')),
        );
        return;
      }
      final data = Map<String, dynamic>.from(snap.data()!)..['id'] = docId;
      await JourneyService().publishTrip(
        tripData: data,
        authorId: auth.currentUser?.uid ?? '',
        authorName: auth.currentUser?.name ?? 'Traveler',
        title: details.title,
        description: details.description,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Published to Community 🎉')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Publish failed: $e')));
    }
  }

  /// Clones the previewed shared journey into the viewer's own trips.
  Future<void> _cloneSharedJourney() async {
    final journey = widget.journeySource;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (journey == null || uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await JourneyService().cloneJourney(journey: journey, uid: uid);
      messenger.showSnackBar(
        const SnackBar(content: Text('Cloned to My Trips ✅')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Clone failed: $e')));
    }
  }

  Future<void> _navigateToEditAttractions() async {
    final docId = widget.itinerary.id;
    if (docId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot edit: No saved trip ID associated.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Loading trip details…',
                  style: TextStyle(fontSize: 13, color: kSlate600),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final docSnap = await FirebaseFirestore.instance
          .collection('trips')
          .doc(docId)
          .get();
      if (!mounted) return;
      Navigator.pop(context); // dismiss loading dialog

      if (!docSnap.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip document not found in database.')),
        );
        return;
      }

      final data = docSnap.data()!;
      final origin = data['origin'] as String? ?? '';
      final destination = data['destination'] as String? ?? '';
      final startDate = data['startDate'] as String? ?? '';
      final endDate = data['endDate'] as String? ?? '';
      final travelers = (data['travelers'] as num?)?.toInt() ?? 1;
      final budget = data['budget'] as String? ?? 'moderate';
      final pace = data['pace'] as String? ?? 'balanced';
      final dietary = List<String>.from(data['dietary'] ?? []);
      final interests = List<String>.from(data['interests'] ?? []);
      final endpoint = data['endpoint'] as String? ?? '';
      final accommodation = data['accommodation'] as String? ?? '';
      final arrivalTime = data['arrivalTime'] as String? ?? '';
      final departureTime = data['departureTime'] as String? ?? '';
      final totalBudget = (data['totalBudget'] as num?)?.toDouble();

      // Extract existing attractions from the itinerary
      final candidates = <AttractionCandidate>[];
      for (final day in widget.itinerary.days) {
        for (final act in day.activities) {
          final category = act.type.toLowerCase();
          final title = act.title;
          // Skip transit, return-to-accommodation, meal steps
          if (category.contains('transport') ||
              category.contains('meal') ||
              title.toLowerCase().contains('transit') ||
              title.toLowerCase().contains('return to')) {
            continue;
          }
          if (candidates.any(
            (c) => c.name.toLowerCase() == title.toLowerCase(),
          )) {
            continue;
          }
          // Preserve business-listing identity so a re-generate keeps the
          // owner's address/photos/coords instead of falling back to Google.
          final isListing = act.businessId != null && act.businessId!.isNotEmpty;
          final ownerPhotos = isListing
              ? [act.image, ...act.photos]
                  .where((u) =>
                      u.isNotEmpty && !u.contains('photo-1596422846543'))
                  .toList()
              : const <String>[];
          candidates.add(
            AttractionCandidate(
              name: title,
              location: act.location,
              estimatedCost: 0.0,
              duration: act.duration,
              isCustom: true,
              category: act.type,
              // For listings carry the owner note (feeds the merge); for normal
              // activities keep the AI description.
              description: isListing ? (act.ownerNote ?? '') : act.description,
              isSelected: true,
              lat: act.lat,
              lng: act.lng,
              placeId: act.placeId,
              businessId: act.businessId,
              photoUrls: ownerPhotos,
              image: isListing && ownerPhotos.isNotEmpty
                  ? ownerPhotos.first
                  : null,
              businessType: act.businessType,
              operatingHours: isListing ? act.openingHours : null,
            ),
          );
        }
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AttractionSelectionScreen(
            suggestions: candidates,
            estimatedTransportCostPerTrip: 15.0,
            transportNote: 'Grab is recommended.',
            origin: origin,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            travelers: travelers,
            budget: budget,
            pace: pace,
            dietary: dietary,
            interests: interests,
            userProfile: null,
            endpoint: endpoint,
            accommodation: accommodation,
            arrivalTime: arrivalTime,
            departureTime: departureTime,
            totalBudget: totalBudget,
            existingTripId: docId,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // dismiss loading if not already popped
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load trip: $e')));
      }
    }
  }

  void _removeStop(int dayIdx, int actIdx) {
    setState(() {
      _days[dayIdx].activities.removeAt(actIdx);
      _activeActivity = 0;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Stop removed')));
  }

  /// Opens a bottom sheet listing nearby indoor alternatives for the outdoor
  /// activity at `_days[dayIdx].activities[actIdx]`. Selecting one swaps it
  /// into the day's plan (in-memory only — matches the existing edit flow).
  Future<void> _openIndoorSwapSheet(int dayIdx, int actIdx) async {
    final current = _days[dayIdx].activities[actIdx];

    // Resolve a search center. Older saved stops (built when the Places API
    // was rate-limited) have no lat/lng, so fall back to the quota-free
    // Open-Meteo geocoder using the stop's area, then the trip destination.
    double? lat = current.lat;
    double? lng = current.lng;
    if (lat == null || lng == null) {
      final area =
          current.location.isNotEmpty ? current.location : _itin.destination;
      final coords = await _weatherSvc.geocode(area) ??
          await _weatherSvc.geocode(_itin.destination);
      if (!mounted) return;
      if (coords == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Cannot suggest alternatives — could not locate this stop.')),
        );
        return;
      }
      lat = coords.lat;
      lng = coords.lng;
    }

    final replacement = await showModalBottomSheet<Activity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _IndoorSwapSheet(
        originalActivity: current,
        searchLat: lat!,
        searchLng: lng!,
      ),
    );

    if (replacement != null && mounted) {
      setState(() {
        // Preserve the original scheduled time so the day's flow doesn't break.
        _days[dayIdx].activities[actIdx] = replacement.copyWith(
          time: current.time,
          activityType: 'indoor',
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Swapped to ${replacement.title}.')),
      );
    }
  }

  Future<void> _addStop(int dayIdx) async {
    final result = await showModalBottomSheet<Activity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _AddStopSheet(stateId: _itin.stateId),
    );
    if (result != null) {
      setState(() {
        _days[dayIdx].activities.add(result);
      });
    }
  }

  @override
  void dispose() {
    _transportBudgetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            _buildHero(context),
            if (_buildLiveRainAlert() != null) _buildLiveRainAlert()!,
            _buildTabBar(),
            Expanded(child: _buildTabContent()),
          ],
        ),
      ),
    );
  }

  // ── Hero ───────────────────────────────────────────────────────────────────

  Widget _buildHero(BuildContext context) {
    return SizedBox(
      height: 176,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _netImg(_itin.coverImage),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x4D000000),
                  Colors.transparent,
                  Color(0x99000000),
                ],
                stops: [0, 0.4, 1],
              ),
            ),
          ),
          // back button
          Positioned(
            top: 12,
            left: 12,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(51),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_left,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
          // AI badge and close button
          Positioned(
            top: 12,
            right: 12,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(51),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: kGreen500,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'AI Optimised',
                        style: TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  // Close = leave the itinerary and return to the main page.
                  // popUntil(isFirst) lands back on the shell but keeps whatever
                  // tab was active (e.g. the Plan tab), so rebuild a fresh shell
                  // which always opens on Home.
                  onTap: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const TravelerShell()),
                    (route) => false,
                  ),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(51),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Destination info
          Positioned(
            bottom: 14,
            left: 14,
            right: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _itin.destination,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 11,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _itin.days.isNotEmpty
                          ? _itin.days.first.date
                          : 'Trip dates',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.cloud, size: 11, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text(
                      '${_itin.weatherTemp} · ${_itin.weatherCondition}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Returns a trip-level rain banner only when at least one day's rain
  /// probability exceeds the warning threshold. Returns `null` otherwise so
  /// the build() condition skips it entirely.
  Widget? _buildLiveRainAlert() {
    final rainyEntries = _dayRainProb.entries
        .where((e) => (e.value ?? 0) >= _kRainWarnThreshold)
        .toList();
    if (rainyEntries.isEmpty) return null;

    final dayLabels = rainyEntries
        .map((e) => 'Day ${_days[e.key].day} (${(e.value!).round()}%)')
        .join(', ');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kAmber50,
        border: Border.all(color: kAmber200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.umbrella, color: kAmber500, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rain forecast on outdoor days',
                  style: TextStyle(
                      color: kAmber800,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Heavy rain: $dayLabels — outdoor stops are flagged below.',
                  style: const TextStyle(color: kAmber800, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab bar ────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: kSlate100,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          children: List.generate(_tabs.length, (i) {
            final active = _activeTab == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _activeTab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: active
                        ? const [
                            BoxShadow(color: Color(0x15000000), blurRadius: 4),
                          ]
                        : null,
                  ),
                  child: Text(
                    _tabs[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: active ? kSlate800 : kSlate500,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ── Tab content ────────────────────────────────────────────────────────────

  Widget _buildTabContent() {
    switch (_activeTab) {
      case 0:
        return _buildItineraryTab();
      case 1:
        return _buildTransportTab();
      case 2:
        return _buildDocsTab();
      case 3:
        return _buildPackingTab();
      default:
        return const SizedBox();
    }
  }

  // ── Itinerary tab ──────────────────────────────────────────────────────────

  Widget _buildItineraryTab() {
    if (_days.isEmpty) {
      return const Center(child: Text('No itinerary available.'));
    }
    if (_selectedDay >= _days.length) _selectedDay = 0;
    final day = _days[_selectedDay];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Edit + map toolbar
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('View map'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RouteMapScreen(
                          itinerary: _itin,
                          initialDayIndex: _selectedDay,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Read-only (shared journey from Community): offer Clone instead
              // of Edit, since the viewer doesn't own this trip.
              if (widget.readOnly)
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.copy_all, size: 16),
                    label: const Text('Clone'),
                    style: FilledButton.styleFrom(backgroundColor: kBlue600),
                    onPressed: _cloneSharedJourney,
                  ),
                )
              else
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kBlue700,
                      side: const BorderSide(color: kBlue600),
                    ),
                    onPressed: _navigateToEditAttractions,
                  ),
                ),
            ],
          ),
          // Own trip: Publish to the Community feed.
          if (!widget.readOnly) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.ios_share, size: 16),
                label: const Text('Publish to Community'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kIndigo600,
                  side: const BorderSide(color: kIndigo600),
                ),
                onPressed: _publishTrip,
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Day selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_days.length, (i) {
                final active = _selectedDay == i;
                final d = _days[i];
                final rain = _dayRainProb[i];
                final rainy = rain != null && rain >= _kRainWarnThreshold;
                final hasHoliday = _holidaysForDay(i).isNotEmpty;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedDay = i;
                    _activeActivity = 0;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: active ? kBlue600 : Colors.white,
                      border: Border.all(color: active ? kBlue600 : kSlate200),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: kBlue600.withAlpha(51),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'Day ${d.day}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : kSlate600,
                          ),
                        ),
                        if (d.date.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Text(
                            d.date,
                            style: TextStyle(
                              fontSize: 10,
                              color: active ? Colors.blue[200] : kSlate400,
                            ),
                          ),
                        ],
                        if (rainy) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.water_drop,
                              size: 11,
                              color: active ? Colors.white : kAmber700),
                        ],
                        if (hasHoliday) ...[
                          const SizedBox(width: 4),
                          Text('🎉',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: active ? Colors.white : kSlate600)),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          ..._buildDayInfoBanners(_selectedDay),
          // Activities
          ...List.generate(day.activities.length, (i) {
            final act = day.activities[i];
            final isActive = _activeActivity == i;
            final transport = getActivityTransport('moderate', _itin.stateId, i);
            final dayRain = _dayRainProb[_selectedDay];
            final isOutdoor = act.activityType == 'outdoor';
            final showRainWarn = isOutdoor &&
                dayRain != null &&
                dayRain >= _kRainWarnThreshold;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () {
                  setState(() => _activeActivity = i);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AttractionDetailScreen(
                        activity: act,
                        onRemove: _editMode
                            ? () => _removeStop(_selectedDay, i)
                            : null,
                      ),
                    ),
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                      color: isActive ? kBlue600 : kSlate100,
                      width: isActive ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: isActive
                            ? kBlue600.withAlpha(30)
                            : const Color(0x0A000000),
                        blurRadius: isActive ? 8 : 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                        child: SizedBox(
                          height: 140,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _netImg(act.image),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Color(0x80000000),
                                    ],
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
                                    color: activityTypeBg(act.type),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    act.type.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: activityTypeText(act.type),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withAlpha(102),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    act.time,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              if (isActive)
                                Positioned(
                                  bottom: 10,
                                  right: 10,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: const BoxDecoration(
                                      color: kBlue600,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${i + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (_editMode)
                                Positioned(
                                  bottom: 10,
                                  left: 10,
                                  child: Material(
                                    color: Colors.red,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: () => _removeStop(_selectedDay, i),
                                      child: const SizedBox(
                                        width: 30,
                                        height: 30,
                                        child: Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (showRainWarn && !_editMode)
                                Positioned(
                                  bottom: 10, left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: kAmber500,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.umbrella,
                                            size: 11, color: Colors.white),
                                        const SizedBox(width: 4),
                                        Text(
                                          'RAIN ${dayRain.round()}%',
                                          style: const TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.4,
                                              color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (showRainWarn)
                        InkWell(
                          onTap: () => _openIndoorSwapSheet(_selectedDay, i),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: const BoxDecoration(
                              color: kAmber50,
                              border: Border(
                                  bottom: BorderSide(color: kAmber200)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded,
                                    size: 14, color: kAmber700),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Outdoor stop · ${dayRain.round()}% rain forecast — tap to find an indoor alternative.',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: kAmber800,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ),
                                const Icon(Icons.swap_horiz,
                                    size: 14, color: kAmber700),
                              ],
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              act.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: kSlate800,
                              ),
                            ),
                            if (act.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                act.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: kSlate500,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  size: 11,
                                  color: kSlate400,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    act.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: kSlate500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Icon(
                                  Icons.access_time,
                                  size: 11,
                                  color: kSlate400,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  act.duration,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: kSlate500,
                                  ),
                                ),
                              ],
                            ),
                            if (i < day.activities.length - 1) ...[
                              const Divider(height: 20, color: kSlate100),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kBlue50,
                                      border: Border.all(color: kBlue200),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.navigation,
                                          size: 10,
                                          color: kBlue600,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          transport,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: kBlue700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'to next stop',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: kSlate400,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Icon(
                                    Icons.chevron_right,
                                    size: 14,
                                    color: kSlate300,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          // Optimised note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kGreen50,
              border: Border.all(color: kGreen200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(Icons.check_circle, color: kGreen500, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Route Optimised! 🇲🇾',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF14532D),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'AI saved you 2+ hours by clustering nearby attractions and avoiding peak-hour traffic jams.',
                        style: TextStyle(fontSize: 11, color: kGreen700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// Inline info banners shown above the day's activities — rain forecast for
  /// the selected day, plus any public holidays that fall on that date.
  List<Widget> _buildDayInfoBanners(int dayIdx) {
    final banners = <Widget>[];

    final rain = _dayRainProb[dayIdx];
    if (rain != null && rain >= _kRainWarnThreshold) {
      banners.add(Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: kAmber50,
          border: Border.all(color: kAmber200),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.water_drop, color: kAmber500, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${rain.round()}% rain forecast — outdoor stops are flagged below.',
                style: const TextStyle(
                    color: kAmber800,
                    fontSize: 12,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ));
    }

    final holidays = _holidaysForDay(dayIdx);
    for (final h in holidays) {
      // Main's API marks nationwide days with state 'ALL' (or empty); anything
      // else is a state-specific observance.
      final isNational =
          h.state.isEmpty || h.state.toUpperCase() == 'ALL';
      banners.add(Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isNational ? kBlue50 : const Color(0xFFFFF1F2),
          border: Border.all(
              color: isNational ? kBlue200 : const Color(0xFFFECDD3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Text('🎉', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    h.name,
                    style: TextStyle(
                        color: isNational ? kBlue800 : const Color(0xFF9F1239),
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                  Text(
                    isNational
                        ? 'Public holiday — expect crowds and altered hours.'
                        : 'State holiday in ${_itin.stateId} — some venues may be closed.',
                    style: const TextStyle(
                        fontSize: 11, color: kSlate600, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      ));
    }

    return banners;
  }

  // ── Transport tab ──────────────────────────────────────────────────────────

  Widget _buildTransportTab() {
    final opts = getAllTransportOptions(_itin.stateId)
      ..sort((a, b) => a.avgCost.compareTo(b.avgCost));
    const tips = [
      {
        'icon': '🚗',
        'title': 'Grab',
        'color': kGreen50,
        'border': kGreen200,
        'tip':
            'Malaysia\'s top ride-hailing app. Download the Grab app and add a Malaysian phone number or payment card.',
      },
      {
        'icon': '🚇',
        'title': 'LRT / MRT / Monorail',
        'color': kBlue50,
        'border': kBlue200,
        'tip':
            'Available in KL & Selangor. Use Touch \'n Go card for cashless travel across all lines.',
      },
      {
        'icon': '🚌',
        'title': 'RapidKL / Rapid Penang',
        'color': kAmber50,
        'border': kAmber200,
        'tip':
            'Buses run throughout major cities. Touch \'n Go card accepted. Download the MyRapid app for routes.',
      },
      {
        'icon': '🚙',
        'title': 'Rent-a-Car',
        'color': Color(0xFFFAF5FF),
        'border': Color(0xFFE9D5FF),
        'tip':
            'Best for Cameron Highlands, Langkawi & East Malaysia. Requires valid licence. Drive on the left.',
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🚌', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Transport Comparison',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: kSlate800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: kSlate100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'cheapest first',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: kSlate700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildBudgetInput(),
                const SizedBox(height: 12),
                ..._buildRankedTransportRows(opts),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.info_outline, color: kBlue600, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Malaysia Transport Tips',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kSlate800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...tips.map(
                  (t) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: t['color'] as Color,
                      border: Border.all(color: t['border'] as Color),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              t['icon'] as String,
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              t['title'] as String,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: kSlate800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(left: 24),
                          child: Text(
                            t['tip'] as String,
                            style: const TextStyle(
                              fontSize: 11,
                              color: kSlate600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kBlue600, kIndigo600]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Touch 'n Go eWallet",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Pay for LRT, bus, parking & more',
                        style: TextStyle(color: kBlue200, fontSize: 11),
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
                  child: const Center(
                    child: Text('💳', style: TextStyle(fontSize: 20)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildBudgetInput() {
    final hasBudget = _transportBudget != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: kSlate50,
        border: Border.all(color: kSlate200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Text('💰', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          const Text(
            'Budget',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kSlate700,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'RM',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kSlate500,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _transportBudgetCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                hintText: 'e.g. 10',
                hintStyle: TextStyle(fontSize: 12, color: kSlate400),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: kSlate800,
              ),
              onChanged: (value) {
                final parsed = double.tryParse(value.trim());
                setState(() {
                  _transportBudget = (parsed != null && parsed > 0)
                      ? parsed
                      : null;
                });
              },
            ),
          ),
          if (hasBudget)
            GestureDetector(
              onTap: () {
                _transportBudgetCtrl.clear();
                setState(() => _transportBudget = null);
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close, size: 16, color: kSlate500),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildRankedTransportRows(List<TransportOption> opts) {
    final rows = <Widget>[];
    for (var i = 0; i < opts.length; i++) {
      final o = opts[i];
      final budget = _transportBudget;
      final within = budget != null && o.avgCost <= budget;
      final over = budget != null && o.avgCost > budget;

      final Color bg;
      final Color border;
      final Color text;
      if (within) {
        bg = kGreen50;
        border = kGreen200;
        text = kGreen700;
      } else if (over) {
        bg = kRed50;
        border = kRed200;
        text = kRed700;
      } else {
        bg = o.bgColor;
        border = o.borderColor;
        text = o.textColor;
      }

      final isBestValue = i == 0;
      final avgStr = o.avgCost.toStringAsFixed(o.avgCost >= 10 ? 0 : 2);

      rows.add(
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border, width: isBestValue ? 1.5 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.icon, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                o.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: text,
                                ),
                              ),
                            ),
                            if (isBestValue) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: kAmber500,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '⭐ BEST VALUE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.4,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${o.detail} · avg RM $avgStr',
                          style: TextStyle(
                            fontSize: 11,
                            color: text.withAlpha(190),
                          ),
                        ),
                        if (o.reason.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            o.reason,
                            style: TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: text.withAlpha(170),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (budget != null)
                    Icon(
                      within ? Icons.check_circle : Icons.error_outline,
                      size: 18,
                      color: within ? kGreen600 : kRed600,
                    ),
                ],
              ),
              if (budget != null) ...[
                const SizedBox(height: 8),
                Text(
                  within
                      ? 'Within your RM ${budget.toStringAsFixed(budget >= 10 ? 0 : 2)} ${o.unit} budget'
                      : 'Over budget by RM ${(o.avgCost - budget).toStringAsFixed(2)} ${o.unit}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: within ? kGreen700 : kRed700,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return rows;
  }

  // ── Docs tab ───────────────────────────────────────────────────────────────

  Widget _buildDocsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.description, color: kBlue600, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Travel Documents',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kSlate800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._itin.documents.map(
                  (doc) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kSlate50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: kBlue100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.description,
                            size: 14,
                            color: kBlue600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            doc.name,
                            style: const TextStyle(
                              fontSize: 13,
                              color: kSlate700,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              doc.verified
                                  ? Icons.check_circle
                                  : Icons.info_outline,
                              size: 14,
                              color: doc.verified ? kGreen500 : kAmber500,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              doc.verified ? 'Verified' : 'Pending',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: doc.verified ? kGreen700 : kAmber700,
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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kAmber50,
              border: Border.all(color: kAmber200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🇲🇾 Malaysia Entry Tips',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kAmber900,
                  ),
                ),
                const SizedBox(height: 8),
                ...[
                  'Malaysian citizens: MyKad is sufficient for travel within Malaysia.',
                  'Foreign visitors: Valid passport required. Check visa requirements.',
                  'Sabah & Sarawak: Malaysian citizens need MyKad/passport even for domestic travel.',
                ].map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '• ',
                          style: TextStyle(color: kAmber800, fontSize: 11),
                        ),
                        Expanded(
                          child: Text(
                            tip,
                            style: const TextStyle(
                              color: kAmber800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Packing tab ────────────────────────────────────────────────────────────
  // Replaced with rule-based PackingListScreen (Tasks 1–5)

  Widget _buildPackingTab() {
    final tripId = _itin.id;

    if (tripId == null || tripId.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Save your trip first to use the packing checklist.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kSlate500, fontSize: 14),
          ),
        ),
      );
    }

    // Parse startDate from first day
    DateTime startDate = DateTime.now();
    if (_itin.days.isNotEmpty && _itin.days.first.date.isNotEmpty) {
      try {
        startDate = DateTime.parse(_itin.days.first.date);
      } catch (_) {}
    }

    // Build aiPackingList from clothing + essentials already parsed
    final aiPackingList = <Map<String, dynamic>>[];
    if (_itin.clothingPacking.isNotEmpty) {
      aiPackingList.add({
        'category': 'Clothing',
        'items': _itin.clothingPacking,
      });
    }
    if (_itin.essentialsPacking.isNotEmpty) {
      aiPackingList.add({
        'category': 'Essentials',
        'items': _itin.essentialsPacking,
      });
    }

    return PackingListScreen(
      tripId: tripId,
      stateId: _itin.stateId,
      destination: _itin.destination,
      startDate: startDate,
      durationDays: _itin.days.length,
      dietary: const [],
      aiPackingList: aiPackingList,
      embeddedMode: true,
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: child,
    );
  }
}

// ── Helper ────────────────────────────────────────────────────────────────────

Widget _netImg(String url) {
  if (url.isEmpty || !url.startsWith('http')) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.map_outlined, size: 28, color: Color(0xFF64748B)),
            SizedBox(height: 4),
            Text(
              'Custom Stop',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  return Image.network(
    url,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.image_not_supported_outlined,
              size: 28,
              color: Color(0xFF64748B),
            ),
            SizedBox(height: 4),
            Text(
              'No Photo Available',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    ),
    loadingBuilder: (_, child, p) =>
        p == null ? child : Container(color: kSlate100),
  );
}

const kSlate300 = Color(0xFFCBD5E1);

// ── Edit-mode helpers ────────────────────────────────────────────────────────

class _EditableDay {
  final int day;
  final String date;
  final List<Activity> activities;
  _EditableDay({
    required this.day,
    required this.date,
    required this.activities,
  });
}

class _AddStopSheet extends StatefulWidget {
  final String stateId;
  const _AddStopSheet({required this.stateId});

  @override
  State<_AddStopSheet> createState() => _AddStopSheetState();
}

class _AddStopSheetState extends State<_AddStopSheet> {
  final _titleCtrl = TextEditingController();
  String _location = '';
  final _descCtrl = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  String _duration = '1h';
  String _type = 'sightseeing';
  bool _saving = false;

  static const _types = [
    'sightseeing',
    'food',
    'culture',
    'nature',
    'shopping',
    'rest',
  ];
  static const _durations = ['30min', '1h', '1.5h', '2h', '3h', 'half day'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty || _location.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and location required')),
      );
      return;
    }

    setState(() => _saving = true);

    String image = '';
    double? lat;
    double? lng;
    String? placeId;

    try {
      final placesSvc = PlacesService();
      final placeInfo = await placesSvc.getPlaceInfo(title, widget.stateId);
      if (placeInfo != null) {
        if (placeInfo.photoNames.isNotEmpty) {
          image = placesSvc.photoUrl(placeInfo.photoNames.first, maxWidth: 400);
        }
        lat = placeInfo.lat;
        lng = placeInfo.lng;
        placeId = placesSvc.getCachedPlaceId(title, widget.stateId);
      }
    } catch (_) {}

    if (!mounted) return;

    Navigator.pop(
      context,
      Activity(
        time: _fmtTime(_time),
        title: title,
        location: _location.trim(),
        duration: _duration,
        type: _type,
        image: image,
        description: _descCtrl.text.trim(),
        lat: lat,
        lng: lng,
        placeId: placeId,
        city: widget.stateId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add stop',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kSlate800,
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PlacesAutocompleteField(
                    label: 'Location / Address',
                    hint: 'Search exact address',
                    icon: Icons.location_on,
                    onSelected: (val) {
                      setState(() {
                        _location = val;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.access_time, size: 16),
                          label: Text(_fmtTime(_time)),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _time,
                            );
                            if (picked != null) setState(() => _time = picked);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _duration,
                          items: _durations
                              .map(
                                (d) =>
                                    DropdownMenuItem(value: d, child: Text(d)),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _duration = v ?? _duration),
                          decoration: const InputDecoration(
                            labelText: 'Duration',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    items: _types
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) => setState(() => _type = v ?? _type),
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: _saving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Add to itinerary'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kBlue600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _save,
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Indoor swap sheet ────────────────────────────────────────────────────────

/// Bottom sheet that fetches nearby places via Places API, keeps only ones
/// classified as indoor, and lets the traveler swap a rain-flagged outdoor
/// stop for the nearest indoor alternative.
class _IndoorSwapSheet extends StatefulWidget {
  final Activity originalActivity;

  /// Search center for nearby alternatives. Falls back to a geocoded location
  /// when [originalActivity] itself has no coordinates.
  final double searchLat;
  final double searchLng;

  const _IndoorSwapSheet({
    required this.originalActivity,
    required this.searchLat,
    required this.searchLng,
  });

  @override
  State<_IndoorSwapSheet> createState() => _IndoorSwapSheetState();
}

class _IndoorSwapSheetState extends State<_IndoorSwapSheet> {
  bool _loading = true;
  String? _error;
  List<_RankedAlt> _alternatives = const [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final orig = widget.originalActivity;
    final centerLat = widget.searchLat;
    final centerLng = widget.searchLng;
    try {
      final results = await PlacesService()
              .searchNearbyPlaces(centerLat, centerLng, radius: 5000) ??
          const <Activity>[];

      final ranked = <_RankedAlt>[];
      for (final r in results) {
        if (r.lat == null || r.lng == null) continue;
        if (r.title.trim().toLowerCase() == orig.title.trim().toLowerCase()) {
          continue;
        }
        final classified = classifyActivityType(
          type: r.type,
          title: r.title,
          description: r.description,
        );
        if (classified != 'indoor') continue;

        final km = _haversineKm(centerLat, centerLng, r.lat!, r.lng!);
        ranked.add(_RankedAlt(activity: r, distanceKm: km));
      }
      ranked.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

      if (mounted) {
        setState(() {
          _loading = false;
          _alternatives = ranked.take(5).toList();
          if (_alternatives.isEmpty) {
            _error =
                'No indoor alternatives found within 5 km. Try editing the day manually.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load alternatives: $e';
        });
      }
    }
  }

  static double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
    const earthKm = 6371.0;
    double toRad(double v) => v * math.pi / 180.0;
    final dLat = toRad(lat2 - lat1);
    final dLng = toRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthKm * c;
  }

  @override
  Widget build(BuildContext context) {
    final orig = widget.originalActivity;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kAmber50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.umbrella, color: kAmber700, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Indoor alternatives',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: kSlate800),
                    ),
                    Text(
                      'Nearest sheltered stops to ${orig.title}',
                      style: const TextStyle(
                          fontSize: 11, color: kSlate500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _alternatives.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                _error!,
                style: const TextStyle(color: kSlate500, fontSize: 12),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _alternatives.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final r = _alternatives[i];
                  final a = r.activity;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(context, a),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: i == 0 ? kBlue50 : Colors.white,
                        border: Border.all(
                            color: i == 0 ? kBlue200 : kSlate200,
                            width: i == 0 ? 1.4 : 1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: activityTypeBg(a.type),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.home_work_outlined,
                                size: 20, color: kSlate700),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        a.title,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: kSlate800),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (i == 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: kBlue600,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'CLOSEST',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 8,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  a.location.isEmpty
                                      ? '${r.distanceKm.toStringAsFixed(1)} km away'
                                      : '${a.location} · ${r.distanceKm.toStringAsFixed(1)} km',
                                  style: const TextStyle(
                                      fontSize: 11, color: kSlate500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: kSlate400),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep original stop'),
          ),
        ],
      ),
    );
  }
}

class _RankedAlt {
  final Activity activity;
  final double distanceKm;
  const _RankedAlt({required this.activity, required this.distanceKm});
}
