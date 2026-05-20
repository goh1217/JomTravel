import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/malaysia_data.dart';
import 'itinerary_screen.dart';
import '../../widgets/places_autocomplete_field.dart';
import '../../services/gemini_trip_service.dart';
import '../../models/app_user.dart';
import '../../services/places_service.dart';

class PlanTripScreen extends StatefulWidget {
  const PlanTripScreen({super.key});

  @override
  State<PlanTripScreen> createState() => _PlanTripScreenState();
}

class _PlanTripScreenState extends State<PlanTripScreen> {
  int _step = 1;
  static const _totalSteps = 4;

  bool _isSaving = false;

  // trip data
  String _origin = '';
  String _destination = '';
  DateTime? _startDate;
  DateTime? _endDate;
  int _travelers = 1;
  final List<String> _dietary = [];
  final List<String> _interests = [];
  String _budget = 'moderate';
  String _pace = 'balanced';

  static const _stepTitles = ['Which State?', 'Travel Details', 'Your Interests', 'Budget & Pace'];

  static const _stepGradients = [
    [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    [Color(0xFFA855F7), Color(0xFF7E22CE)],
    [Color(0xFFEC4899), Color(0xFFE11D48)],
    [Color(0xFF22C55E), Color(0xFF059669)],
  ];

  static const _kInterestOptions = [
    {'label': 'Nature', 'emoji': '🌿'},
    {'label': 'Food & Hawker', 'emoji': '🍜'},
    {'label': 'Heritage & Culture', 'emoji': '🏛️'},
    {'label': 'Beaches & Islands', 'emoji': '🏝️'},
    {'label': 'Shopping', 'emoji': '🛍️'},
    {'label': 'Nightlife', 'emoji': '🌃'},
    {'label': 'Adventure', 'emoji': '🧗'},
    {'label': 'Relaxation', 'emoji': '🧘'},
  ];

  static const _dietOptions = ['Halal', 'Vegetarian', 'Vegan', 'Gluten-Free', 'No Restrictions'];

  bool get _canProceed {
    switch (_step) {
      case 1:
        return _origin.isNotEmpty &&
               _destination.isNotEmpty &&
               _startDate != null &&
               _endDate != null &&
               (!_endDate!.isBefore(_startDate!));
      case 2:
        return _travelers > 0;
      case 3:
        return _interests.isNotEmpty;
      case 4:
        return true;
      default:
        return false;
    }
  }

  Future<void> _next() async {
    if (_step < _totalSteps) {
      setState(() => _step++);
    } else {
      setState(() => _isSaving = true);
      try {
        final userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
        
        AppUser? userProfile;
        if (userId != 'guest') {
          final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
          if (userDoc.exists) {
            userProfile = AppUser.fromFirestore(userDoc);
          }
        }
        
        final startStr = _startDate != null ? '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}' : '';
        final endStr = _endDate != null ? '${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}' : '';

        final generatedPlan = await GeminiTripService.generateTrip(
          origin: _origin,
          destination: _destination,
          startDate: startStr,
          endDate: endStr,
          travelers: _travelers,
          budget: _budget,
          pace: _pace,
          dietary: _dietary,
          interests: _interests,
          userProfile: userProfile,
        );

        await FirebaseFirestore.instance.collection('trips').add({
          'userId': userId,
          'origin': _origin,
          'destination': _destination,
          'startDate': _startDate?.toIso8601String(),
          'endDate': _endDate?.toIso8601String(),
          'travelers': _travelers,
          'dietary': _dietary,
          'interests': _interests,
          'budget': _budget,
          'pace': _pace,
          'generatedPlan': generatedPlan,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        
        // Parse Gemini JSON to TripItinerary
        final tripSummary = generatedPlan['tripSummary'] ?? {};
        final dailyItinerary = generatedPlan['dailyItinerary'] as List<dynamic>? ?? [];
        final requiredDocs = generatedPlan['requiredDocuments'] as List<dynamic>? ?? [];
        final packingList = generatedPlan['packingList'] as List<dynamic>? ?? [];
        
        // Fetch destination photo
        String tripImage = 'https://images.unsplash.com/photo-1596422846543-74c6ca7ca3d2?auto=format&fit=crop&q=80&w=800';
        try {
          final placesSvc = PlacesService();
          final placeInfo = await placesSvc.getPlaceInfo(_destination, '');
          if (placeInfo != null && placeInfo.photoNames.isNotEmpty) {
            tripImage = placesSvc.photoUrl(placeInfo.photoNames.first, maxWidth: 800);
          }
        } catch (e) {
          debugPrint('Failed to load place photo: $e');
        }
        
        List<String> clothing = [];
        List<String> essentials = [];
        for (final p in packingList) {
          final cat = (p['category'] as String?)?.toLowerCase() ?? '';
          final items = List<String>.from(p['items'] ?? []);
          if (cat.contains('cloth')) {
            clothing.addAll(items);
          } else {
            essentials.addAll(items);
          }
        }

        final parsedDays = <DayPlan>[];
        final placesSvc = PlacesService();

        for (final d in dailyItinerary) {
          final dayNum = d['day'] as int? ?? 1;
          final activities = d['activities'] as List<dynamic>? ?? [];
          final parsedActs = <Activity>[];
          
          for (final a in activities) {
            final name = a['name']?.toString() ?? '';
            String actImage = 'https://images.unsplash.com/photo-1596422846543-74c6ca7ca3d2?auto=format&fit=crop&q=80&w=800';
            double? lat;
            double? lng;
            String? placeId;
            try {
              final placeInfo = await placesSvc.getPlaceInfo(name, _destination);
              if (placeInfo != null) {
                if (placeInfo.photoNames.isNotEmpty) {
                  actImage = placesSvc.photoUrl(placeInfo.photoNames.first, maxWidth: 400);
                }
                lat = placeInfo.lat;
                lng = placeInfo.lng;
                placeId = placesSvc.getCachedPlaceId(name, _destination);
              }
            } catch (e) {
              debugPrint('Failed to load activity photo for $name: $e');
            }
            parsedActs.add(Activity(
              time: a['time']?.toString() ?? '',
              title: name,
              location: a['location']?.toString() ?? '',
              duration: '1h - 2h',
              type: 'sightseeing',
              image: actImage,
              description: a['description']?.toString() ?? '',
              lat: lat,
              lng: lng,
              placeId: placeId,
              city: _destination,
            ));
          }
          
          parsedDays.add(DayPlan(
            day: dayNum,
            date: d['date']?.toString() ?? '',
            activities: parsedActs,
          ));
        }

        final parsedDocs = requiredDocs.map((doc) {
          return TripDocument(
            name: doc['name']?.toString() ?? '',
            verified: false,
          );
        }).toList();

        final itinerary = TripItinerary(
          destination: tripSummary['destination']?.toString() ?? _destination,
          stateId: 'custom',
          coverImage: tripImage,
          weatherTemp: '30°C',
          weatherCondition: 'Sunny',
          weatherRain: 20,
          days: parsedDays,
          documents: parsedDocs,
          clothingPacking: clothing,
          essentialsPacking: essentials,
        );

        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ItineraryScreen(itinerary: itinerary)),
        );
      } catch (e) {
        debugPrint('Error saving trip: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to generate plan: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  void _back() {
    if (_step > 1) setState(() => _step--);
  }

  String _monthAbbr(int m) =>
      ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
       'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1];

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: (_startDate != null && _endDate != null)
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: kBlue600),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  String _fmtDate(DateTime? d) =>
      d == null ? 'Select date' : '${d.day} ${_monthAbbr(d.month)} ${d.year}';

  List<Color> get _grad => _stepGradients[_step - 1];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kSlate100),
                    boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8, offset: Offset(0, 4))],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: _buildStepContent(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildNavRow(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: _grad),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(51),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_stepIcon(), color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_stepTitles[_step - 1],
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  Text('Step $_step of $_totalSteps',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(_totalSteps, (i) {
              final active = i == _step - 1;
              final done = i < _step;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 6,
                  width: active ? 32 : 16,
                  decoration: BoxDecoration(
                    color: done ? Colors.white : Colors.white30,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  IconData _stepIcon() {
    switch (_step) {
      case 1: return Icons.location_on;
      case 2: return Icons.people;
      case 3: return Icons.favorite;
      case 4: return Icons.account_balance_wallet;
      default: return Icons.location_on;
    }
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 1: return _buildStep1();
      case 2: return _buildStep2();
      case 3: return _buildStep3();
      case 4: return _buildStep4();
      default: return const SizedBox();
    }
  }

  // ── Step 1: State + Dates ──────────────────────────────────────────────────

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlacesAutocompleteField(
          label: 'Origin',
          hint: 'Where are you starting from?',
          icon: Icons.my_location,
          onSelected: (val) => setState(() => _origin = val),
        ),
        const SizedBox(height: 16),
        PlacesAutocompleteField(
          label: 'Destination',
          hint: 'Where do you want to go?',
          icon: Icons.flight_takeoff,
          onSelected: (val) => setState(() => _destination = val),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _datePicker('Start Date', _startDate, _pickDateRange)),
            const SizedBox(width: 12),
            Expanded(child: _datePicker('End Date', _endDate, _pickDateRange)),
          ],
        ),
        if (_endDate != null && _startDate != null && _endDate!.isBefore(_startDate!)) ...[
          const SizedBox(height: 8),
          const Text(
            'End date must be after start date',
            style: TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ],
    );
  }

  Widget _datePicker(String label, DateTime? date, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: kSlate50,
              border: Border.all(color: date != null ? kBlue600 : kSlate200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: kSlate500),
                const SizedBox(width: 6),
                Text(
                  _fmtDate(date),
                  style: TextStyle(
                      fontSize: 12,
                      color: date != null ? kSlate800 : kSlate400),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 2: Travelers + Dietary ────────────────────────────────────────────

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Number of Travelers'),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: kSlate50,
            border: Border.all(color: kSlate200),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _counterBtn(Icons.remove,
                  () => setState(() => _travelers = (_travelers - 1).clamp(1, 20))),
              Expanded(
                child: Text('$_travelers',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: kSlate800)),
              ),
              _counterBtn(Icons.add,
                  () => setState(() => _travelers = (_travelers + 1).clamp(1, 20))),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _label('Dietary Preferences'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _dietOptions.map((d) {
            final sel = _dietary.contains(d);
            return GestureDetector(
              onTap: () => setState(() =>
                  sel ? _dietary.remove(d) : _dietary.add(d)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: sel ? kGreen50 : Colors.white,
                  border: Border.all(
                      color: sel ? kGreen500 : kSlate200),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(d,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: sel ? kGreen700 : kSlate500)),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text(
          '💡 Most Malaysian hawker food is Halal-friendly. Vegetarian options are widely available.',
          style: const TextStyle(fontSize: 10, color: kSlate400),
        ),
      ],
    );
  }

  Widget _counterBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kSlate200),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 2)],
        ),
        child: Icon(icon, size: 18, color: kSlate600),
      ),
    );
  }

  // ── Step 3: Interests ──────────────────────────────────────────────────────

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('What interests you? (select at least one)'),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 2.4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: _kInterestOptions.length,
          itemBuilder: (_, i) {
            final item = _kInterestOptions[i];
            final sel = _interests.contains(item['label']);
            return GestureDetector(
              onTap: () => setState(() =>
                  sel ? _interests.remove(item['label']) : _interests.add(item['label']!)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFFDF2F8) : kSlate50,
                  border: Border.all(
                      color: sel ? kPink500 : kSlate200, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Text(item['emoji']!, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item['label']!,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel ? kPink500 : kSlate600)),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ── Step 4: Budget + Pace ──────────────────────────────────────────────────

  Widget _buildStep4() {
    final budgetLevels = [
      {'id': 'budget', 'emoji': '💰', 'label': 'Budget', 'sub': '< RM100/day'},
      {'id': 'moderate', 'emoji': '💳', 'label': 'Moderate', 'sub': 'RM100–300/day'},
      {'id': 'luxury', 'emoji': '💎', 'label': 'Luxury', 'sub': '> RM300/day'},
    ];
    final paceOptions = [
      {'value': 'relaxed', 'emoji': '😌', 'title': 'Relaxed Explorer', 'desc': '1–2 activities/day · lots of downtime'},
      {'value': 'balanced', 'emoji': '🚶', 'title': 'Balanced Traveler', 'desc': '3–4 activities/day · moderate pace'},
      {'value': 'packed', 'emoji': '⚡', 'title': 'Action-Packed', 'desc': '5+ activities/day · maximize every moment'},
    ];

    final transportOpts = getTransportOptions(_budget, 'custom');
    final stateLabel = _destination.isEmpty ? 'your destination' : _destination;

    String transportTip = '';
    if (_budget == 'budget') transportTip = '💡 Great choice! Public transport in Malaysia is affordable and covers major attractions.';
    if (_budget == 'moderate') transportTip = '💡 Grab is the most popular ride-hailing app in Malaysia — reliable and widely available.';
    if (_budget == 'luxury') transportTip = '💡 Renting a car gives maximum flexibility, especially for Cameron Highlands, Langkawi & East Malaysia.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Daily Budget Level'),
        const SizedBox(height: 8),
        Row(
          children: budgetLevels.map((l) {
            final sel = _budget == l['id'];
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                    right: l == budgetLevels.last ? 0 : 8),
                child: GestureDetector(
                  onTap: () => setState(() => _budget = l['id']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: sel ? const Color(0xFFFAF5FF) : kSlate50,
                      border: Border.all(
                          color: sel ? kPurple500 : kSlate200, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(l['emoji']!, style: const TextStyle(fontSize: 20)),
                        const SizedBox(height: 2),
                        Text(l['label']!,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: sel ? kPurple700 : kSlate500)),
                        Text(l['sub']!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 9, color: kSlate400)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _label('Suggested Transport for $stateLabel'),
        const SizedBox(height: 8),
        ...transportOpts.map((opt) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: opt.bgColor,
                border: Border.all(color: opt.borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(opt.icon, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(opt.label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: opt.textColor)),
                      Text(opt.detail,
                          style: TextStyle(
                              fontSize: 11, color: opt.textColor.withAlpha(180))),
                    ],
                  ),
                ],
              ),
            )),
        if (transportTip.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _budget == 'budget'
                  ? kGreen50
                  : _budget == 'moderate'
                      ? kBlue50
                      : const Color(0xFFFAF5FF),
              border: Border.all(
                  color: _budget == 'budget'
                      ? kGreen200
                      : _budget == 'moderate'
                          ? kBlue200
                          : const Color(0xFFE9D5FF)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(transportTip,
                style: TextStyle(
                    fontSize: 10,
                    color: _budget == 'budget'
                        ? kGreen700
                        : _budget == 'moderate'
                            ? kBlue700
                            : kPurple700)),
          ),
        ],
        const SizedBox(height: 16),
        _label('Travel Pace'),
        const SizedBox(height: 8),
        ...paceOptions.map((p) {
          final sel = _pace == p['value'];
          return GestureDetector(
            onTap: () => setState(() => _pace = p['value']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sel ? kGreen50 : kSlate50,
                border: Border.all(
                    color: sel ? kGreen500 : kSlate200, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(p['emoji']!, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['title']!,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel ? kGreen700 : kSlate700)),
                      Text(p['desc']!,
                          style: const TextStyle(
                              fontSize: 10, color: kSlate500)),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kBlue50,
            border: Border.all(color: kBlue200),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome, size: 16, color: kBlue600),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ready to generate!',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E3A8A))),
                    const SizedBox(height: 4),
                    Text(
                      'AI will craft a ${_destination.isEmpty ? 'Malaysia' : _destination} itinerary with weather-aware scheduling and '
                      '${_budget == 'budget' ? 'public transport' : _budget == 'moderate' ? 'Grab & LRT' : 'car rental'} routes.',
                      style: const TextStyle(fontSize: 11, color: kBlue700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Nav row ────────────────────────────────────────────────────────────────

  Widget _buildNavRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton.icon(
          onPressed: _step > 1 ? _back : null,
          icon: const Icon(Icons.arrow_back, size: 16),
          label: const Text('Back'),
          style: TextButton.styleFrom(foregroundColor: kSlate500),
        ),
        ElevatedButton.icon(
          onPressed: (_canProceed && !_isSaving) ? _next : null,
          icon: _isSaving 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_step == _totalSteps ? 'Generate' : 'Next'),
          label: const Icon(Icons.arrow_forward, size: 16),
          style: ElevatedButton.styleFrom(
            backgroundColor: _canProceed ? _grad[0] : kSlate200,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            elevation: _canProceed ? 2 : 0,
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Text(
        text.toUpperCase(),
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: kSlate600,
            letterSpacing: 0.8),
      );
}
