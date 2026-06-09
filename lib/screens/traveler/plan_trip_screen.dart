import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../data/malaysia_data.dart';
import '../../models/app_user.dart';
import '../../models/attraction_candidate.dart';
import '../../services/auth_service.dart';
import '../../services/gemini_trip_service.dart';
import '../../widgets/places_autocomplete_field.dart';
import 'attraction_selection_screen.dart';

class PlanTripScreen extends StatefulWidget {
  const PlanTripScreen({super.key});

  @override
  State<PlanTripScreen> createState() => _PlanTripScreenState();
}

class _PlanTripScreenState extends State<PlanTripScreen> {
  int _step = 1;
  static const _totalSteps = 4;
  bool _isSaving = false;

  // ── Trip data ────────────────────────────────────────────────────────────────
  String _origin = '';
  String _destination = '';
  String _endpoint = '';
  String _accommodation = '';
  DateTime? _startDate;
  DateTime? _endDate;
  TimeOfDay _arrivalTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _departureTime = const TimeOfDay(hour: 18, minute: 0);

  int _travelers = 1;
  bool _prefilledFromProfile = false;
  final List<String> _dietary = [];
  final List<String> _interests = [];

  String _budget = 'moderate';
  String _pace = 'balanced';
  final TextEditingController _totalBudgetCtrl = TextEditingController();
  double? get _totalBudget {
    final v = double.tryParse(_totalBudgetCtrl.text.trim());
    return (v != null && v > 0) ? v : null;
  }

  static const _stepTitles = [
    'Trip Details',
    'Travelers & Diet',
    'Your Interests',
    'Budget & Pace',
  ];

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

  static const _dietOptions = [
    'Halal',
    'Vegetarian',
    'Vegan',
    'Gluten-Free',
    'No Restrictions',
  ];

  @override
  void initState() {
    super.initState();
    // Pre-fill dietary preference from the user's saved profile
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pref = Provider.of<AuthService>(
        context,
        listen: false,
      ).currentUser?.dietaryPreference;
      if (pref != null && pref != 'None' && _dietOptions.contains(pref)) {
        setState(() {
          if (!_dietary.contains(pref)) _dietary.add(pref);
          _prefilledFromProfile = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _totalBudgetCtrl.dispose();
    super.dispose();
  }

  bool get _canProceed {
    switch (_step) {
      case 1:
        return _origin.isNotEmpty &&
            _destination.isNotEmpty &&
            _startDate != null &&
            _endDate != null &&
            !_endDate!.isBefore(_startDate!);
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

  // ── Navigation ───────────────────────────────────────────────────────────────

  Future<void> _next() async {
    if (_step < _totalSteps) {
      setState(() => _step++);
      return;
    }

    // Final step — fetch attraction suggestions then push pre-selection screen
    setState(() => _isSaving = true);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
      AppUser? userProfile;
      if (userId != 'guest') {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        if (userDoc.exists) {
          userProfile = AppUser.fromFirestore(userDoc);
        }
      }

      final startStr = _fmtDateIso(_startDate);
      final endStr = _fmtDateIso(_endDate);
      final arrivalStr = _fmtTime(_arrivalTime);
      final departureStr = _fmtTime(_departureTime);

      // Step A: get attraction suggestions
      final suggestResult = await GeminiTripService.suggestAttractions(
        destination: _destination,
        startDate: startStr,
        endDate: endStr,
        travelers: _travelers,
        budget: _budget,
        interests: _interests,
        dietary: _dietary,
        accommodation: _accommodation,
        userProfile: userProfile,
      );

      final rawAttractions =
          suggestResult['attractions'] as List<dynamic>? ?? [];
      final suggestions = rawAttractions
          .map((a) => AttractionCandidate.fromJson(a as Map<String, dynamic>))
          .toList();

      final transportCostPerTrip =
          (suggestResult['estimatedTransportCostPerTrip'] as num?)
              ?.toDouble() ??
          15.0;
      final transportNote = suggestResult['transportNote']?.toString() ?? '';

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AttractionSelectionScreen(
            suggestions: suggestions,
            estimatedTransportCostPerTrip: transportCostPerTrip,
            transportNote: transportNote,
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
            endpoint: _endpoint,
            accommodation: _accommodation,
            arrivalTime: arrivalStr,
            departureTime: departureStr,
            totalBudget: _totalBudget,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error fetching suggestions: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to fetch suggestions: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _back() {
    if (_step > 1) setState(() => _step--);
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _fmtDateIso(DateTime? d) {
    if (d == null) return '';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _fmtTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _fmtTimeDisplay(TimeOfDay t) => t.format(context);

  String _monthAbbr(int m) => [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][m - 1];

  String _fmtDate(DateTime? d) =>
      d == null ? 'Select date' : '${d.day} ${_monthAbbr(d.month)} ${d.year}';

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
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: const ColorScheme.light(primary: kBlue600)),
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

  Future<void> _pickTime({required bool isArrival}) async {
    final initial = isArrival ? _arrivalTime : _departureTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: const ColorScheme.light(primary: kBlue600)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isArrival) {
          _arrivalTime = picked;
        } else {
          _departureTime = picked;
        }
      });
    }
  }

  List<Color> get _grad => _stepGradients[_step - 1];

  // ── Build ────────────────────────────────────────────────────────────────────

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
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x10000000),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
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
      decoration: BoxDecoration(gradient: LinearGradient(colors: _grad)),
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
                  Text(
                    _stepTitles[_step - 1],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Step $_step of $_totalSteps',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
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
      case 1:
        return Icons.location_on;
      case 2:
        return Icons.people;
      case 3:
        return Icons.favorite;
      case 4:
        return Icons.account_balance_wallet;
      default:
        return Icons.location_on;
    }
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 1:
        return _buildStep1();
      case 2:
        return _buildStep2();
      case 3:
        return _buildStep3();
      case 4:
        return _buildStep4();
      default:
        return const SizedBox();
    }
  }

  // ── Step 1: Trip Details ─────────────────────────────────────────────────────

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlacesAutocompleteField(
          label: 'Starting Point',
          hint: 'Your Day 1 start (airport, bus station, hotel…)',
          icon: Icons.my_location,
          onSelected: (val) => setState(() => _origin = val),
        ),
        // Contextual hint
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 11, color: kSlate400),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Where you physically begin Day 1 — e.g. KLIA, Terminal Bersepadu Selatan, or your hotel if you arrive the night before.',
                  style: const TextStyle(fontSize: 10, color: kSlate400),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PlacesAutocompleteField(
          label: 'Destination',
          hint: 'Where do you want to go?',
          icon: Icons.flight_takeoff,
          onSelected: (val) => setState(() => _destination = val),
        ),
        const SizedBox(height: 16),
        PlacesAutocompleteField(
          label: 'End Point (optional)',
          hint: 'Where do you head after the trip?',
          icon: Icons.flag_outlined,
          onSelected: (val) => setState(() => _endpoint = val),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Text(
            'If empty, the last activity ends at your destination.',
            style: const TextStyle(fontSize: 10, color: kSlate400),
          ),
        ),
        const SizedBox(height: 16),
        PlacesAutocompleteField(
          label: 'Accommodation Address (optional)',
          hint: 'Hotel or Airbnb — your nightly anchor',
          icon: Icons.hotel,
          onSelected: (val) => setState(() => _accommodation = val),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Text(
            'If provided, each day (except last) ends with a return here.',
            style: const TextStyle(fontSize: 10, color: kSlate400),
          ),
        ),
        const SizedBox(height: 24),
        // Dates
        Row(
          children: [
            Expanded(
              child: _datePicker('Start Date', _startDate, _pickDateRange),
            ),
            const SizedBox(width: 12),
            Expanded(child: _datePicker('End Date', _endDate, _pickDateRange)),
          ],
        ),
        if (_endDate != null &&
            _startDate != null &&
            _endDate!.isBefore(_startDate!)) ...[
          const SizedBox(height: 8),
          const Text(
            'End date must be after start date',
            style: TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
        const SizedBox(height: 16),
        // Time pickers
        Row(
          children: [
            Expanded(
              child: _timePicker(
                label: 'Arrive Day 1',
                time: _arrivalTime,
                onTap: () => _pickTime(isArrival: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _timePicker(
                label: 'Leave Last Day',
                time: _departureTime,
                onTap: () => _pickTime(isArrival: false),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Text(
            'Helps AI avoid scheduling activities outside your travel window.',
            style: const TextStyle(fontSize: 10, color: kSlate400),
          ),
        ),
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
                    color: date != null ? kSlate800 : kSlate400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _timePicker({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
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
              border: Border.all(color: kBlue600),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.access_time, size: 14, color: kSlate500),
                const SizedBox(width: 6),
                Text(
                  _fmtTimeDisplay(time),
                  style: const TextStyle(fontSize: 12, color: kSlate800),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 2: Travelers + Dietary ──────────────────────────────────────────────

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
              _counterBtn(
                Icons.remove,
                () =>
                    setState(() => _travelers = (_travelers - 1).clamp(1, 20)),
              ),
              Expanded(
                child: Text(
                  '$_travelers',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: kSlate800,
                  ),
                ),
              ),
              _counterBtn(
                Icons.add,
                () =>
                    setState(() => _travelers = (_travelers + 1).clamp(1, 20)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _label('Dietary Preferences'),
            if (_prefilledFromProfile) ...[  
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: kGreen50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen500),
                ),
                child: const Text(
                  '✓ From your profile',
                  style: TextStyle(
                    fontSize: 9,
                    color: kGreen700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _dietOptions.map((d) {
            final isNoRestrictions = d == 'No Restrictions';
            final noRestrictionsSelected = _dietary.contains('No Restrictions');
            final sel = _dietary.contains(d);
            // Disable other chips when No Restrictions is active
            final disabled = !isNoRestrictions && noRestrictionsSelected;
            return GestureDetector(
              onTap: disabled
                  ? null
                  : () => setState(() {
                        if (isNoRestrictions) {
                          if (sel) {
                            // Tapping again deselects No Restrictions
                            _dietary.remove('No Restrictions');
                          } else {
                            // Selecting No Restrictions clears all others
                            _dietary.clear();
                            _dietary.add('No Restrictions');
                          }
                        } else {
                          // Selecting any other option deselects No Restrictions
                          _dietary.remove('No Restrictions');
                          sel ? _dietary.remove(d) : _dietary.add(d);
                        }
                      }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: disabled
                      ? kSlate100
                      : sel
                          ? kGreen50
                          : Colors.white,
                  border: Border.all(
                    color: disabled
                        ? kSlate200
                        : sel
                            ? kGreen500
                            : kSlate200,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  d,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: disabled
                        ? kSlate300
                        : sel
                            ? kGreen700
                            : kSlate500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        const Text(
          '💡 Most Malaysian hawker food is Halal-friendly. Vegetarian options widely available.',
          style: TextStyle(fontSize: 10, color: kSlate400),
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

  // ── Step 3: Interests ────────────────────────────────────────────────────────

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
              onTap: () => setState(
                () => sel
                    ? _interests.remove(item['label'])
                    : _interests.add(item['label']!),
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFFDF2F8) : kSlate50,
                  border: Border.all(
                    color: sel ? kPink500 : kSlate200,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Text(item['emoji']!, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item['label']!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: sel ? kPink500 : kSlate600,
                        ),
                      ),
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

  // ── Step 4: Budget & Pace ────────────────────────────────────────────────────

  Widget _buildStep4() {
    final hasTotalBudget = _totalBudget != null;
    final budgetLevels = [
      {'id': 'budget', 'emoji': '💰', 'label': 'Budget', 'sub': '< RM100/day'},
      {
        'id': 'moderate',
        'emoji': '💳',
        'label': 'Moderate',
        'sub': 'RM100–300/day',
      },
      {'id': 'luxury', 'emoji': '💎', 'label': 'Luxury', 'sub': '> RM300/day'},
    ];
    final paceOptions = [
      {
        'value': 'relaxed',
        'emoji': '😌',
        'title': 'Relaxed Explorer',
        'desc': '1–2 activities/day · lots of downtime',
      },
      {
        'value': 'balanced',
        'emoji': '🚶',
        'title': 'Balanced Traveler',
        'desc': '3–4 activities/day · moderate pace',
      },
      {
        'value': 'packed',
        'emoji': '⚡',
        'title': 'Action-Packed',
        'desc': '5+ activities/day · maximize every moment',
      },
    ];

    final days = (_startDate != null && _endDate != null)
        ? _endDate!.difference(_startDate!).inDays + 1
        : 3;

    final suggestions = {
      'budget': (100 * days).toDouble(),
      'moderate': (250 * days).toDouble(),
      'luxury': (600 * days).toDouble(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Total Trip Budget (MYR)'),
        const SizedBox(height: 8),
        // Numeric input
        TextField(
          controller: _totalBudgetCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
          ],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Enter total budget (e.g. 1500)',
            hintStyle: const TextStyle(fontSize: 13, color: kSlate400),
            prefixText: 'MYR  ',
            prefixStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: kSlate600,
            ),
            suffixText: _totalBudget != null
                ? '≈ MYR ${(_totalBudget! / days).toStringAsFixed(0)}/day'
                : null,
            suffixStyle: const TextStyle(fontSize: 11, color: kSlate400),
            filled: true,
            fillColor: kSlate50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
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
          style: const TextStyle(fontSize: 15, color: kSlate800),
        ),
        const SizedBox(height: 12),
        // Budget tier presets
        _label(
          'Budget Style${hasTotalBudget ? ' (disabled — total budget set)' : ''}',
        ),
        const SizedBox(height: 8),
        Row(
          children: budgetLevels.map((l) {
            final sel = _budget == l['id'] && !hasTotalBudget;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: l == budgetLevels.last ? 0 : 8),
                child: GestureDetector(
                  onTap: hasTotalBudget
                      ? null
                      : () {
                          setState(() {
                            _budget = l['id']!;
                            // Auto-fill MYR suggestion
                            final sug = suggestions[l['id']]!;
                            _totalBudgetCtrl.text = sug.toStringAsFixed(0);
                          });
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: hasTotalBudget
                          ? kSlate100
                          : sel
                          ? const Color(0xFFFAF5FF)
                          : kSlate50,
                      border: Border.all(
                        color: hasTotalBudget
                            ? kSlate200
                            : sel
                            ? kPurple500
                            : kSlate200,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          l['emoji']!,
                          style: TextStyle(
                            fontSize: 20,
                            color: hasTotalBudget ? kSlate400 : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l['label']!,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: hasTotalBudget
                                ? kSlate400
                                : sel
                                ? kPurple700
                                : kSlate500,
                          ),
                        ),
                        Text(
                          l['sub']!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            color: hasTotalBudget ? kSlate300 : kSlate400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (hasTotalBudget)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '💡 Tap a tier to use a preset and clear the total budget, or clear the field to re-enable tiers.',
              style: const TextStyle(fontSize: 10, color: kSlate400),
            ),
          ),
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
                  color: sel ? kGreen500 : kSlate200,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(p['emoji']!, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p['title']!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: sel ? kGreen700 : kSlate700,
                        ),
                      ),
                      Text(
                        p['desc']!,
                        style: const TextStyle(fontSize: 10, color: kSlate500),
                      ),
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
                    const Text(
                      'Next: Choose Attractions',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'AI will suggest attractions for ${_destination.isEmpty ? 'your destination' : _destination}. '
                      'You can tick/untick or add your own before generating the final plan.',
                      style: const TextStyle(fontSize: 10, color: kBlue700),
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

  // ── Nav row ──────────────────────────────────────────────────────────────────

  Widget _buildNavRow() {
    return Row(
      children: [
        if (_step > 1)
          Expanded(
            child: OutlinedButton(
              onPressed: _back,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: kSlate300),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Back',
                style: TextStyle(
                  color: kSlate600,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (_step > 1) const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: (_canProceed && !_isSaving) ? _next : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _grad.last,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
            child: _isSaving
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Fetching suggestions…',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : Text(
                    _step == _totalSteps ? 'Find Attractions →' : 'Next →',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
      color: kSlate500,
      letterSpacing: 0.8,
    ),
  );
}
