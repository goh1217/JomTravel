import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/malaysia_data.dart';
import '../../models/attraction_candidate.dart';
import '../../models/app_user.dart';
import '../../services/gemini_trip_service.dart';
import '../../services/places_service.dart';
import '../../services/holiday_service.dart';
import '../../services/holiday_filter_rules.dart';
import '../../utils/trip_rebuild.dart';
import 'itinerary_screen.dart' hide kSlate300;
import '../../widgets/places_autocomplete_field.dart';
import '../../widgets/dietary_badge.dart';
import '../../widgets/loading_overlay.dart';

/// Maps a free-text place/state string to one of the 16 Malaysian states
/// (display name), or '' when none recognised. Used to default the saved-list
/// filter to the trip's state.
String malaysianStateOf(String input) {
  final l = input.toLowerCase();
  const map = {
    'kuala lumpur': 'Kuala Lumpur',
    ' kl': 'Kuala Lumpur',
    'putrajaya': 'Putrajaya',
    'labuan': 'Labuan',
    'langkawi': 'Kedah',
    'kedah': 'Kedah',
    'pulau pinang': 'Penang',
    'penang': 'Penang',
    'malacca': 'Malacca',
    'melaka': 'Malacca',
    'johor': 'Johor',
    'kota kinabalu': 'Sabah',
    'sabah': 'Sabah',
    'kuching': 'Sarawak',
    'sarawak': 'Sarawak',
    'cameron': 'Pahang',
    'pahang': 'Pahang',
    'ipoh': 'Perak',
    'perak': 'Perak',
    'selangor': 'Selangor',
    'negeri sembilan': 'Negeri Sembilan',
    'terengganu': 'Terengganu',
    'kelantan': 'Kelantan',
    'perlis': 'Perlis',
  };
  for (final e in map.entries) {
    if (l.contains(e.key)) return e.value;
  }
  return '';
}

/// The middle step of the AI planning flow.
///
/// Shows AI-suggested attractions (pre-ticked), lets the user remove or add
/// attractions, validates against [totalBudget], then triggers the final
/// Gemini call to organise the approved list into a structured itinerary.
class AttractionSelectionScreen extends StatefulWidget {
  final List<AttractionCandidate> suggestions;
  final double estimatedTransportCostPerTrip;
  final String transportNote;

  // Trip params passed through for the final Gemini call
  final String origin;
  final String destination;
  final String startDate;
  final String endDate;
  final int travelers;
  final String budget;
  final String pace;
  final List<String> dietary;
  final List<String> interests;
  final AppUser? userProfile;
  final String endpoint;
  final String accommodation;
  final String arrivalTime;
  final String departureTime;
  final double? totalBudget;
  final String? existingTripId;

  const AttractionSelectionScreen({
    super.key,
    required this.suggestions,
    required this.estimatedTransportCostPerTrip,
    required this.transportNote,
    required this.origin,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.travelers,
    required this.budget,
    required this.pace,
    required this.dietary,
    required this.interests,
    required this.userProfile,
    required this.endpoint,
    required this.accommodation,
    required this.arrivalTime,
    required this.departureTime,
    required this.totalBudget,
    this.existingTripId,
  });

  @override
  State<AttractionSelectionScreen> createState() =>
      _AttractionSelectionScreenState();
}

class _AttractionSelectionScreenState extends State<AttractionSelectionScreen> {
  late List<AttractionCandidate> _attractions;
  bool _isGenerating = false;
  bool _showSuccess = false;
  String? _budgetError;

  // ── Holiday awareness (Tasks 1–5) ──────────────────────────────────────────
  HolidayCheckResult? _holidayResult;
  HolidayFilterResult? _holidayFilter;
  bool _holidayLoading = true;
  /// 'all' | 'indoor' | 'outdoor' — filters the visible attraction list.
  /// Selections persist across filter changes (isSelected lives on the model).
  String _activityFilter = 'all';

  @override
  void initState() {
    super.initState();
    // Deep-copy so mutations don't affect the parent. Preserve business-listing
    // identity (businessId/coords/photos) so re-generation keeps owner data and
    // the saved-picker can show already-added spots as ticked.
    _attractions = widget.suggestions
        .map((a) => AttractionCandidate(
              name: a.name,
              location: a.location,
              estimatedCost: a.estimatedCost,
              duration: a.duration,
              isCustom: a.isCustom,
              category: a.category,
              description: a.description,
              isSelected: true,
              activityType: a.activityType,
              lat: a.lat,
              lng: a.lng,
              placeId: a.placeId,
              businessId: a.businessId,
              photoUrls: a.photoUrls,
              image: a.image,
              businessType: a.businessType,
              operatingHours: a.operatingHours,
            ))
        .toList();

    // Task 1 & 2: Fetch holidays and apply filter rules
    _checkHolidays();
  }

  Future<void> _checkHolidays() async {
    try {
      DateTime start = DateTime.now();
      DateTime end = DateTime.now();
      try {
        start = DateTime.parse(widget.startDate);
        end = DateTime.parse(widget.endDate);
      } catch (_) {}

      final result = await HolidayService.checkTripDates(
        destination: widget.destination,
        startDate: start,
        endDate: end,
      );

      // Task 3: Apply filter rules
      final filter = HolidayFilterRules.applyRules(result.matchedHolidays);

      if (mounted) {
        setState(() {
          _holidayResult = result;
          _holidayFilter = filter;
          _holidayLoading = false;

          // Task 4: Re-sort attractions based on holiday filter
          if (filter.hasFilter) {
            _attractions = HolidayFilterRules.applyToAttractions(
              attractions: _attractions,
              categoryOf: (a) => a.category,
              filter: filter,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _holidayLoading = false);
    }
  }

  // ── Derived values ──────────────────────────────────────────────────────────

  List<AttractionCandidate> get _selected =>
      _attractions.where((a) => a.isSelected).toList();

  double get _attractionCost =>
      _selected.fold(0.0, (acc, a) => acc + a.estimatedCost) * widget.travelers;

  double get _transportCost =>
      _selected.length *
      widget.estimatedTransportCostPerTrip *
      widget.travelers;

  double get _totalEstimated => _attractionCost + _transportCost;

  bool get _overBudget =>
      widget.totalBudget != null && _totalEstimated > widget.totalBudget!;

  double get _overBy =>
      widget.totalBudget != null ? _totalEstimated - widget.totalBudget! : 0;

  // ── Actions ─────────────────────────────────────────────────────────────────

  void _toggleSelection(int index) {
    setState(() {
      _attractions[index].isSelected = !_attractions[index].isSelected;
      _budgetError = null;
    });
  }

  void _removeAttraction(int index) {
    setState(() {
      _attractions.removeAt(index);
      _budgetError = null;
    });
  }

  void _showAddCustomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddCustomSheet(
        onAdd: (candidate) {
          setState(() {
            _attractions.add(candidate);
            _budgetError = null;
          });
        },
      ),
    );
  }

  /// Entry point for the "＋" FAB — lets the traveler pick from their saved
  /// business listings, or fall through to the manual custom form.
  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SavedAttractionsSheet(
        planState: malaysianStateOf(widget.destination),
        addedIds: _attractions
            .where((a) => a.businessId != null)
            .map((a) => a.businessId!)
            .toSet(),
        onPick: (candidate) {
          setState(() {
            _attractions.add(candidate);
            _budgetError = null;
          });
        },
        onUnpick: (listingId) {
          setState(() {
            _attractions.removeWhere((a) => a.businessId == listingId);
            _budgetError = null;
          });
        },
        onAddCustom: () {
          Navigator.pop(context);
          _showAddCustomSheet();
        },
      ),
    );
  }

  Future<void> _generatePlan() async {
    if (_selected.isEmpty) {
      _showSnack('Select at least one attraction to continue.');
      return;
    }

    // Budget validation
    if (_overBudget) {
      setState(() {
        _budgetError =
            'Budget exceeded by MYR ${_overBy.toStringAsFixed(0)}. '
            'Remove some attractions or increase your budget.';
      });
      return;
    }

    setState(() {
      _isGenerating = true;
      _budgetError = null;
    });

    try {
      final generatedPlan = await GeminiTripService.generateTrip(
        origin: widget.origin,
        destination: widget.destination,
        startDate: widget.startDate,
        endDate: widget.endDate,
        travelers: widget.travelers,
        budget: widget.budget,
        pace: widget.pace,
        dietary: widget.dietary,
        interests: widget.interests,
        userProfile: widget.userProfile,
        endpoint: widget.endpoint,
        accommodation: widget.accommodation,
        arrivalTime: widget.arrivalTime,
        departureTime: widget.departureTime,
        totalBudget: widget.totalBudget,
        approvedAttractions: _selected,
      );

      // Task 3A: persist an activityType (outdoor/indoor/mixed) on every
      // activity so the tag lives in Firestore, not just derived at read-time.
      // Prefer a valid AI-supplied value; otherwise classify from the activity's
      // category + name + description.
      final days = generatedPlan['dailyItinerary'];
      if (days is List) {
        for (final d in days) {
          if (d is! Map) continue;
          final acts = d['activities'];
          if (acts is! List) continue;
          for (final a in acts) {
            if (a is! Map) continue;
            final raw = (a['activityType']?.toString() ?? '').toLowerCase();
            a['activityType'] =
                (raw == 'outdoor' || raw == 'indoor' || raw == 'mixed')
                    ? raw
                    : classifyActivityType(
                        type: a['category']?.toString() ?? 'sightseeing',
                        title: a['name']?.toString() ?? '',
                        description: a['description']?.toString() ?? '',
                      );
          }
        }
      }

      // Re-attach business-listing identity (owner address + photos + coords)
      // onto the matching generated activities, so the saved spot keeps the
      // owner's authoritative data instead of a Google-by-name lookup.
      final listingCandidates =
          _selected.where((c) => c.businessId != null).toList();
      if (listingCandidates.isNotEmpty && days is List) {
        String norm(String s) => s.toLowerCase().trim();
        for (final d in days) {
          if (d is! Map) continue;
          final acts = d['activities'];
          if (acts is! List) continue;
          for (final a in acts) {
            if (a is! Map) continue;
            final an = norm(a['name']?.toString() ?? '');
            if (an.isEmpty) continue;
            AttractionCandidate? match;
            for (final c in listingCandidates) {
              final cn = norm(c.name);
              if (cn.isNotEmpty &&
                  (an == cn || an.contains(cn) || cn.contains(an))) {
                match = c;
                break;
              }
            }
            if (match == null) continue;
            a['location'] = match.location;
            a['businessId'] = match.businessId;
            // Keep the AI "about"; surface the owner's own words separately.
            if (match.description.trim().isNotEmpty) {
              a['ownerNote'] = match.description;
            }
            if (match.lat != null) a['lat'] = match.lat;
            if (match.lng != null) a['lng'] = match.lng;
            if (match.placeId != null) a['placeId'] = match.placeId;
            if (match.photoUrls.isNotEmpty) a['photoUrls'] = match.photoUrls;
            if ((match.businessType ?? '').isNotEmpty) {
              a['businessType'] = match.businessType;
            }
            if ((match.operatingHours ?? '').isNotEmpty) {
              a['operatingHours'] = match.operatingHours;
            }
          }
        }
      }

      // Fetch cover image
      String coverImageUrl =
          'https://images.unsplash.com/photo-1596422846543-74c6ca7ca3d2?auto=format&fit=crop&q=80&w=800';
      try {
        final placesSvc = PlacesService();
        final placeInfo = await placesSvc.getPlaceInfo(widget.destination, '');
        if (placeInfo != null && placeInfo.photoNames.isNotEmpty) {
          coverImageUrl = placesSvc.photoUrl(
            placeInfo.photoNames.first,
            maxWidth: 800,
          );
        }
      } catch (_) {}

      // Save to Firestore
      final userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
      final tripData = {
        'userId': userId,
        'origin': widget.origin,
        'destination': widget.destination,
        'startDate': widget.startDate,
        'endDate': widget.endDate,
        'travelers': widget.travelers,
        'dietary': widget.dietary,
        'interests': widget.interests,
        'budget': widget.budget,
        'pace': widget.pace,
        'endpoint': widget.endpoint,
        'accommodation': widget.accommodation,
        'arrivalTime': widget.arrivalTime,
        'departureTime': widget.departureTime,
        'totalBudget': widget.totalBudget,
        'coverImageUrl': coverImageUrl,
        'generatedPlan': generatedPlan,
        'createdAt': FieldValue.serverTimestamp(),
      };

      String savedDocId;
      if (widget.existingTripId != null) {
        await FirebaseFirestore.instance
            .collection('trips')
            .doc(widget.existingTripId)
            .set(tripData);
        savedDocId = widget.existingTripId!;
      } else {
        final docRef = await FirebaseFirestore.instance
            .collection('trips')
            .add(tripData);
        savedDocId = docRef.id;
      }

      if (!mounted) return;

      // Rebuild TripItinerary for immediate display
      final rawDoc = {
        'id': savedDocId,
        'destination': widget.destination,
        'coverImageUrl': coverImageUrl,
        'generatedPlan': generatedPlan,
      };
      final itinerary = await rebuildItineraryFromFirestore(
        rawDoc,
        fetchPhotos: true,
      );

      if (!mounted) return;

      // Swap the loading overlay for a celebratory success burst, hold it
      // briefly, then reveal the itinerary.
      setState(() {
        _isGenerating = false;
        _showSuccess = true;
      });
      await Future.delayed(const Duration(milliseconds: 2800));
      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ItineraryScreen(itinerary: itinerary),
        ),
      );
    } catch (e) {
      debugPrint('[AttractionSelectionScreen] Error: $e');
      if (mounted) {
        _showSnack('Failed to generate plan: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _showSuccess = false;
        });
      }
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                if (_budgetError != null) _buildBudgetAlert(),
                if (!_holidayLoading && (_holidayFilter?.bannerMessage.isNotEmpty ?? false))
                  _buildHolidayBanner(),
                _buildBudgetBar(),
                _buildActivityFilter(),
                Expanded(child: _buildAttractionList()),
                _buildFooter(),
              ],
            ),
          ),
          TravelLoadingOverlay(isVisible: _isGenerating),
          TripReadyOverlay(
            isVisible: _showSuccess,
            destination: widget.destination,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_left,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Review Attractions',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.destination,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _isGenerating ? null : _showAddSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, color: Color(0xFF4F46E5), size: 18),
                      SizedBox(width: 4),
                      Text(
                        'Add',
                        style: TextStyle(
                          color: Color(0xFF4F46E5),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_selected.length}/${_attractions.length} selected',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Tick to keep. Untick to remove. Tap Add for more.',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ),
          if (widget.dietary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: widget.dietary
                  .map(
                    (d) => DietaryBadge(dietary: d, compact: true, onDark: true),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ── Task 5: Holiday context banner ─────────────────────────────────────────

  Widget _buildHolidayBanner() {
    final msg = _holidayFilter?.bannerMessage ?? '';
    final hasAvoid = _holidayFilter?.avoidCategories.isNotEmpty ?? false;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        border: Border.all(color: const Color(0xFFFED7AA), width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🗓️', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (hasAvoid) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                const Text('⬇️ Moved down:',
                    style: TextStyle(fontSize: 10, color: Color(0xFFB45309))),
                ..._holidayFilter!.avoidCategories.map(
                  (c) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(c,
                        style: const TextStyle(
                            fontSize: 10, color: Color(0xFF991B1B))),
                  ),
                ),
              ],
            ),
          ],
          if (_holidayFilter!.prioritiseCategories.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                const Text('⬆️ Prioritised:',
                    style: TextStyle(fontSize: 10, color: Color(0xFF065F46))),
                ..._holidayFilter!.prioritiseCategories.map(
                  (c) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(c,
                        style: const TextStyle(
                            fontSize: 10, color: Color(0xFF065F46))),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBudgetAlert() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kRed50,
        border: Border.all(color: kRed200, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_rounded, color: kRed500, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _budgetError!,
              style: const TextStyle(
                color: kRed700,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetBar() {
    final hasBudget = widget.totalBudget != null;
    final pct = hasBudget
        ? (_totalEstimated / widget.totalBudget!).clamp(0.0, 1.2)
        : null;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kSlate100),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Estimated Cost',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: kSlate700,
                ),
              ),
              Text(
                'MYR ${_totalEstimated.toStringAsFixed(0)} for ${widget.travelers} pax',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _overBudget ? kRed600 : kGreen700,
                ),
              ),
            ],
          ),
          if (hasBudget) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct!.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: kSlate100,
                color: _overBudget ? kRed500 : kGreen500,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Budget: MYR ${widget.totalBudget!.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 10, color: kSlate400),
                ),
                Text(
                  _overBudget
                      ? 'Over by MYR ${_overBy.toStringAsFixed(0)}'
                      : 'MYR ${(widget.totalBudget! - _totalEstimated).toStringAsFixed(0)} remaining',
                  style: TextStyle(
                    fontSize: 10,
                    color: _overBudget ? kRed600 : kGreen600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              _costChip(
                '🎟️ Attractions',
                'MYR ${_attractionCost.toStringAsFixed(0)}',
                kBlue50,
                kBlue700,
              ),
              const SizedBox(width: 8),
              _costChip(
                '🚗 Transport',
                'MYR ${_transportCost.toStringAsFixed(0)}',
                kGreen50,
                kGreen700,
              ),
            ],
          ),
          if (widget.transportNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '💡 ${widget.transportNote}',
              style: const TextStyle(fontSize: 10, color: kSlate400),
            ),
          ],
        ],
      ),
    );
  }

  Widget _costChip(String label, String value, Color bg, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: text)),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttractionList() {
    // Pair each candidate with its original index so toggle/remove still
    // mutate the source list correctly when the visible list is filtered.
    final visible = <MapEntry<int, AttractionCandidate>>[];
    for (var i = 0; i < _attractions.length; i++) {
      final a = _attractions[i];
      final match = _activityFilter == 'all' ||
          a.activityType == _activityFilter ||
          (_activityFilter == 'indoor' && a.activityType == 'mixed');
      if (match) visible.add(MapEntry(i, a));
    }

    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.filter_alt_off, color: kSlate400, size: 32),
              const SizedBox(height: 12),
              Text(
                'No ${_activityFilter == 'indoor' ? 'indoor' : 'outdoor'} attractions in the current list.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: kSlate500, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final entry = visible[i];
        final originalIdx = entry.key;
        return _AttractionTile(
          candidate: entry.value,
          onToggle: () => _toggleSelection(originalIdx),
          onRemove:
              entry.value.isCustom ? () => _removeAttraction(originalIdx) : null,
        );
      },
    );
  }

  Widget _buildActivityFilter() {
    Widget chip(String value, String label, IconData icon) {
      final selected = _activityFilter == value;
      // Tally selected (visible after filter) for the user's reference.
      final matchedCount = _attractions.where((a) {
        return value == 'all' ||
            a.activityType == value ||
            (value == 'indoor' && a.activityType == 'mixed');
      }).length;
      return GestureDetector(
        onTap: () => setState(() => _activityFilter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? kBlue600 : Colors.white,
            border: Border.all(color: selected ? kBlue600 : kSlate200),
            borderRadius: BorderRadius.circular(20),
            boxShadow: selected
                ? [BoxShadow(color: kBlue600.withAlpha(40), blurRadius: 6)]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14, color: selected ? Colors.white : kSlate600),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : kSlate700),
              ),
              const SizedBox(width: 6),
              Text(
                '$matchedCount',
                style: TextStyle(
                    fontSize: 10,
                    color: selected ? Colors.blue.shade100 : kSlate400),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          chip('all', 'All', Icons.dashboard_outlined),
          const SizedBox(width: 8),
          chip('indoor', 'Indoor friendly', Icons.home_work_outlined),
          const SizedBox(width: 8),
          chip('outdoor', 'Outdoor', Icons.terrain_outlined),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kSlate100)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isGenerating ? null : _generatePlan,
          style: ElevatedButton.styleFrom(
            backgroundColor: _overBudget ? kRed500 : kBlue600,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 2,
          ),
          child: _isGenerating
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Generating your plan…',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.auto_awesome, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      _overBudget
                          ? 'Budget Exceeded — Fix First'
                          : 'Generate Plan (${_selected.length} attractions)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ── Attraction Tile ─────────────────────────────────────────────────────────────

class _AttractionTile extends StatelessWidget {
  final AttractionCandidate candidate;
  final VoidCallback onToggle;
  final VoidCallback? onRemove;

  const _AttractionTile({
    required this.candidate,
    required this.onToggle,
    this.onRemove,
  });

  Color get _categoryColor {
    switch (candidate.category) {
      case 'food':
        return kOrange100;
      case 'culture':
        return const Color(0xFFF5F3FF);
      case 'shopping':
        return const Color(0xFFFDF2F8);
      case 'nature':
        return kGreen100;
      case 'relaxation':
        return const Color(0xFFEFF6FF);
      default:
        return kBlue100;
    }
  }

  Color get _categoryTextColor {
    switch (candidate.category) {
      case 'food':
        return kOrange700;
      case 'culture':
        return kPurple700;
      case 'shopping':
        return kPink500;
      case 'nature':
        return kGreen700;
      case 'relaxation':
        return kBlue700;
      default:
        return kBlue700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: candidate.isSelected ? kBlue600 : kSlate200,
          width: candidate.isSelected ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: candidate.isSelected
            ? [
                BoxShadow(
                  color: kBlue600.withAlpha(25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                const BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Checkbox
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 22,
                height: 22,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: candidate.isSelected ? kBlue600 : Colors.white,
                  border: Border.all(
                    color: candidate.isSelected ? kBlue600 : kSlate300,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: candidate.isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 14)
                    : null,
              ),
              const SizedBox(width: 12),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            candidate.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: candidate.isSelected
                                  ? kSlate800
                                  : kSlate400,
                            ),
                          ),
                        ),
                        if (candidate.isCustom)
                          Container(
                            margin: const EdgeInsets.only(left: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDF2F8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Custom',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: kPink500,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (candidate.location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 10,
                            color: kSlate400,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              candidate.location,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: kSlate500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (candidate.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        candidate.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: kSlate400),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _pill(
                          candidate.category,
                          _categoryColor,
                          _categoryTextColor,
                        ),
                        const SizedBox(width: 6),
                        _pill('⏱ ${candidate.duration}', kSlate100, kSlate600),
                        const SizedBox(width: 6),
                        _pill(
                          candidate.estimatedCost == 0
                              ? '🎟️ Free'
                              : '🎟️ MYR ${candidate.estimatedCost.toStringAsFixed(0)}/pax',
                          kGreen50,
                          kGreen700,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Remove button for custom entries
              if (onRemove != null)
                GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    margin: const EdgeInsets.only(left: 8),
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: kRed50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 14, color: kRed500),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String label, Color bg, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: text),
      ),
    );
  }
}

// ── Add Custom Attraction Sheet ─────────────────────────────────────────────────

class _AddCustomSheet extends StatefulWidget {
  final ValueChanged<AttractionCandidate> onAdd;
  const _AddCustomSheet({required this.onAdd});

  @override
  State<_AddCustomSheet> createState() => _AddCustomSheetState();
}

class _AddCustomSheetState extends State<_AddCustomSheet> {
  final _nameCtrl = TextEditingController();
  String _location = '';
  final _costCtrl = TextEditingController();
  String _duration = '1h';
  String _category = 'sightseeing';
  String? _nameError;
  String? _locationError;

  static const _durations = [
    '30min',
    '1h',
    '1.5h',
    '2h',
    '2.5h',
    '3h',
    'Half Day',
    'Full Day',
  ];
  static const _categories = [
    'sightseeing',
    'food',
    'culture',
    'nature',
    'shopping',
    'relaxation',
  ];

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter a name');
      return;
    }

    if (_location.trim().isEmpty) {
      setState(() => _locationError = 'Please select a location/address');
      return;
    }

    final cost = double.tryParse(_costCtrl.text.trim()) ?? 0.0;
    if (cost < 0) {
      setState(() => _nameError = 'Cost cannot be negative');
      return;
    }

    widget.onAdd(AttractionCandidate(
      name: name,
      location: _location.trim(),
      estimatedCost: cost,
      duration: _duration,
      isCustom: true,
      category: _category,
      activityType: classifyActivityType(type: _category, title: name),
    ));

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Add Custom Attraction',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kSlate800,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, size: 20, color: kSlate400),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _label('Attraction Name *'),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              onChanged: (_) => setState(() => _nameError = null),
              decoration: InputDecoration(
                hintText: 'e.g. Batu Caves, or AEON Mall',
                errorText: _nameError,
                prefixIcon: const Icon(Icons.place, size: 18, color: kSlate400),
                filled: true,
                fillColor: kSlate50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kSlate200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kSlate200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kBlue600, width: 2),
                ),
              ),
              style: const TextStyle(fontSize: 13, color: kSlate800),
            ),
            const SizedBox(height: 14),
            PlacesAutocompleteField(
              label: 'Location / Address *',
              hint: 'Search exact address',
              icon: Icons.location_on,
              onSelected: (val) {
                setState(() {
                  _location = val;
                  _locationError = null;
                });
              },
            ),
            if (_locationError != null) ...[
              const SizedBox(height: 4),
              Text(
                _locationError!,
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Entry Cost (MYR/pax)'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d{0,2}'),
                          ),
                        ],
                        decoration: InputDecoration(
                          hintText: '0',
                          prefixText: 'MYR ',
                          filled: true,
                          fillColor: kSlate50,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kSlate200),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kSlate200),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: kBlue600,
                              width: 2,
                            ),
                          ),
                        ),
                        style: const TextStyle(fontSize: 13, color: kSlate800),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Duration'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _duration,
                        onChanged: (v) => setState(() => _duration = v!),
                        items: _durations
                            .map(
                              (d) => DropdownMenuItem<String>(
                                value: d,
                                child: Text(d),
                              ),
                            )
                            .toList(),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: kSlate50,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kSlate200),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kSlate200),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: kBlue600,
                              width: 2,
                            ),
                          ),
                        ),
                        style: const TextStyle(fontSize: 13, color: kSlate800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _label('Category'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final sel = _category == cat;
                return GestureDetector(
                  onTap: () => setState(() => _category = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: sel ? kBlue600 : kSlate50,
                      border: Border.all(color: sel ? kBlue600 : kSlate200),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: sel ? Colors.white : kSlate600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kBlue600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Add to List',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      color: kSlate500,
      letterSpacing: 0.8,
    ),
  );

  @override
  void dispose() {
    _nameCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }
}

// ── Saved Attractions Sheet ─────────────────────────────────────────────────────

/// Lets the traveler add attractions they previously saved from business
/// listings (`users/{uid}/savedAttractions`). Picking one appends an
/// [AttractionCandidate] so the existing budget/route logic includes it.
class _SavedAttractionsSheet extends StatefulWidget {
  final ValueChanged<AttractionCandidate> onPick;

  /// Called with a listing id when the user unticks a previously-added spot.
  final ValueChanged<String> onUnpick;
  final VoidCallback onAddCustom;

  /// The trip's state (display name) — saved list defaults to this state.
  final String planState;

  /// Listing ids already in the attraction list (shown pre-ticked).
  final Set<String> addedIds;

  const _SavedAttractionsSheet({
    required this.onPick,
    required this.onUnpick,
    required this.onAddCustom,
    required this.planState,
    required this.addedIds,
  });

  @override
  State<_SavedAttractionsSheet> createState() => _SavedAttractionsSheetState();
}

class _SavedAttractionsSheetState extends State<_SavedAttractionsSheet> {
  late final Set<String> _added = {...widget.addedIds};
  bool _showAll = false;

  // Memoised availability check per listing id (so it runs once per id).
  final Map<String, Future<bool>> _availFutures = {};

  String _savedState(Map<String, dynamic> data) {
    final st = (data['state'] as String?) ?? '';
    final addr = (data['address'] as String?) ?? '';
    return malaysianStateOf(st.isNotEmpty ? st : addr);
  }

  /// A saved listing is addable only if it still exists and is approved. A get
  /// on a deleted (or no-longer-approved) listing throws permission-denied,
  /// which we treat as unavailable.
  Future<bool> _isAvailable(String id) async {
    if (id.isEmpty) return true;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('businesses')
          .doc(id)
          .get();
      return doc.exists && doc.data()?['status'] == 'approved';
    } catch (_) {
      return false;
    }
  }

  /// Removes a stale bookmark (listing deleted/unapproved) from the user's
  /// saved list and from the plan if it was added.
  Future<void> _removeStaleBookmark(String id) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    widget.onUnpick(id);
    if (mounted) setState(() => _added.remove(id));
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('savedAttractions')
          .doc(id)
          .delete();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final stream = uid == null
        ? null
        : FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('savedAttractions')
            .snapshots();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add Attraction',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: kSlate800,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, size: 20, color: kSlate400),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'FROM YOUR SAVED LISTINGS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: kSlate500,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: stream == null
                  ? _empty('Sign in to use saved attractions.')
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: stream,
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final all = snap.data?.docs ?? [];
                        if (all.isEmpty) {
                          return _empty(
                            'No saved attractions yet. Discover and save '
                            'businesses from the Community tab.',
                          );
                        }
                        final ps = widget.planState;
                        final docs = (ps.isEmpty || _showAll)
                            ? all
                            : all
                                .where((d) => _savedState(d.data()) == ps)
                                .toList();
                        return Column(
                          children: [
                            if (ps.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _showAll
                                            ? 'Showing all states'
                                            : 'Showing $ps only',
                                        style: const TextStyle(
                                            fontSize: 11, color: kSlate500),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () =>
                                          setState(() => _showAll = !_showAll),
                                      child: Text(
                                        _showAll
                                            ? 'Show $ps only'
                                            : 'Show all states',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: kBlue600,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Expanded(
                              child: docs.isEmpty
                                  ? _empty(
                                      'No saved spots in $ps. Tap "Show all '
                                      'states" to see others.')
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
                                      itemCount: docs.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 8),
                                      itemBuilder: (_, i) =>
                                          _savedTile(docs[i].data()),
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const Divider(height: 1, color: kSlate100),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onAddCustom,
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                  label: const Text('Add a custom attraction instead'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kBlue600,
                    side: const BorderSide(color: kBlue600),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(String msg) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          children: [
            const Icon(Icons.bookmark_border, color: kSlate400, size: 30),
            const SizedBox(height: 8),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: kSlate500),
            ),
          ],
        ),
      );

  Widget _savedTile(Map<String, dynamic> data) {
    final listingId = data['listingId'] as String? ?? '';
    final name = data['name'] as String? ?? 'Saved attraction';
    final address = data['address'] as String? ?? '';
    final category = data['category'] as String? ?? 'sightseeing';
    final bizType = data['businessType'] as String? ?? '';
    final hours = data['operatingHours'] as String? ?? '';
    final cost = (data['estimatedCost'] as num?)?.toDouble() ?? 0;
    final desc = data['description'] as String? ?? '';
    final photo = data['photoUrl'] as String?;
    final photoUrls = (data['photoUrls'] as List<dynamic>?)?.cast<String>() ??
        (photo != null && photo.isNotEmpty ? [photo] : <String>[]);
    final lat = (data['lat'] as num?)?.toDouble();
    final lng = (data['lng'] as num?)?.toDouble();
    final placeId = data['placeId'] as String?;
    final added = _added.contains(listingId);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: added ? kBlue600 : kSlate200),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: photo != null && photo.isNotEmpty
                ? Image.network(
                    photo,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _thumb(),
                  )
                : _thumb(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kSlate800,
                  ),
                ),
                if (address.isNotEmpty)
                  Text(
                    address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: kSlate500),
                  ),
                const SizedBox(height: 2),
                Text(
                  cost == 0 ? '🎟️ Free' : '🎟️ MYR ${cost.toStringAsFixed(0)}/pax',
                  style: const TextStyle(fontSize: 10, color: kGreen700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FutureBuilder<bool>(
            future:
                _availFutures.putIfAbsent(listingId, () => _isAvailable(listingId)),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const SizedBox(
                  width: 24,
                  height: 24,
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              // Listing was deleted or is no longer approved → not addable.
              if (snap.data == false) {
                return TextButton.icon(
                  onPressed: () => _removeStaleBookmark(listingId),
                  style: TextButton.styleFrom(foregroundColor: kRed500),
                  icon: const Icon(Icons.block, size: 14),
                  label: const Text('Unavailable',
                      style: TextStyle(fontSize: 10)),
                );
              }
              if (added) {
                return IconButton(
                  icon: const Icon(Icons.check_circle, color: kGreen600),
                  tooltip: 'Remove from list',
                  onPressed: () {
                    widget.onUnpick(listingId);
                    setState(() => _added.remove(listingId));
                  },
                );
              }
              return IconButton(
                icon: const Icon(Icons.add_circle, color: kBlue600),
                onPressed: () {
                  widget.onPick(AttractionCandidate(
                    name: name,
                    location: address,
                    estimatedCost: cost,
                    duration: '1h',
                    isCustom: true,
                    category: category,
                    description: desc,
                    activityType:
                        classifyActivityType(type: category, title: name),
                    lat: lat,
                    lng: lng,
                    placeId: placeId,
                    businessId: listingId,
                    photoUrls: photoUrls,
                    image: photoUrls.isNotEmpty ? photoUrls.first : null,
                    businessType: bizType,
                    operatingHours: hours,
                  ));
                  setState(() => _added.add(listingId));
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _thumb() => Container(
        width: 44,
        height: 44,
        color: kSlate100,
        child: const Icon(Icons.storefront, size: 20, color: kSlate400),
      );
}
