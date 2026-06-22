import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/malaysia_data.dart';
import '../../data/my_state_holidays.dart';
import '../../services/auth_service.dart';
import '../../utils/trip_rebuild.dart';
import '../auth/login_screen.dart';
import 'itinerary_screen.dart' hide kSlate300;
import 'my_trips_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // edit state
  late TextEditingController _nameCtrl;
  late TextEditingController _hometownCtrl;
  String _selectedNationality = 'Malaysian';
  String _selectedDiet = 'Halal';
  String _budget = 'moderate';
  String _pace = 'balanced';
  final List<String> _interests = [
    'Food & Hawker',
    'Heritage & Culture',
    'Nature',
  ];

  String? _expandedSection;
  bool _saving = false;
  bool _saved = false;
  bool _initialized = false;

  static const _nationalities = [
    'Malaysian',
    'Indonesian',
    'Singaporean',
    'Thai',
    'Chinese',
    'Indian',
    'British',
    'American',
    'Australian',
    'Japanese',
    'Korean',
    'Filipino',
    'Vietnamese',
    'Bangladeshi',
    'Pakistani',
    'Arab',
    'French',
    'German',
    'Other',
  ];

  static const _dietOptions = [
    'Halal',
    'Vegetarian',
    'Vegan',
    'Gluten-Free',
    'None',
  ];

  static const _interestOptions = [
    {'label': 'Nature', 'emoji': '🌿'},
    {'label': 'Food & Hawker', 'emoji': '🍜'},
    {'label': 'Heritage & Culture', 'emoji': '🏛️'},
    {'label': 'Beaches & Islands', 'emoji': '🏝️'},
    {'label': 'Shopping', 'emoji': '🛍️'},
    {'label': 'Nightlife', 'emoji': '🌃'},
    {'label': 'Adventure', 'emoji': '🧗'},
    {'label': 'Relaxation', 'emoji': '🧘'},
  ];

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _hometownCtrl = TextEditingController(text: user?.hometown ?? '');
    _selectedNationality = user?.nationality ?? 'Malaysian';
    final rawDiet = user?.dietaryPreference ?? 'None';
    _selectedDiet = rawDiet == 'No Restrictions'
        ? 'None'
        : (_dietOptions.contains(rawDiet) ? rawDiet : 'None');
    _budget = user?.budget ?? 'moderate';
    _pace = user?.pace ?? 'balanced';
    if (user?.interests != null) {
      _interests.clear();
      _interests.addAll(user!.interests!);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hometownCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnack('Name cannot be empty');
      return;
    }
    setState(() => _saving = true);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      await auth.updateTravelerProfile(
        _nameCtrl.text.trim(),
        _selectedNationality,
        _selectedDiet,
        hometown: _hometownCtrl.text.trim(),
        budget: _budget,
        pace: _pace,
        interests: _interests,
      );
      setState(() => _saved = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _saved = false);
      });
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _handleLogout() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _toggleSection(String key) =>
      setState(() => _expandedSection = _expandedSection == key ? null : key);

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;
    
    // Asynchronously loaded AppUser initialization once
    if (user != null && !_initialized) {
      _nameCtrl.text = user.name;
      _hometownCtrl.text = user.hometown ?? '';
      _selectedNationality = user.nationality ?? 'Malaysian';
      final rawDiet = user.dietaryPreference ?? 'None';
      _selectedDiet = rawDiet == 'No Restrictions'
          ? 'None'
          : (_dietOptions.contains(rawDiet) ? rawDiet : 'None');
      _budget = user.budget ?? 'moderate';
      _pace = user.pace ?? 'balanced';
      if (user.interests != null) {
        _interests.clear();
        _interests.addAll(user.interests!);
      }
      _initialized = true;
    }

    final name = _nameCtrl.text.isNotEmpty
        ? _nameCtrl.text
        : (user?.name ?? 'Traveler');
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: uid == null
              ? const Stream.empty()
              : FirebaseFirestore.instance
                  .collection('trips')
                  .where('userId', isEqualTo: uid)
                  .snapshots(),
          builder: (context, tripsSnapshot) {
            final tripsDocs = tripsSnapshot.data?.docs ?? [];
            
            // Calculate stats
            final totalTrips = tripsDocs.length;
            final exploredStates = <MalaysiaState>{};
            for (final doc in tripsDocs) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data == null) continue;
              final dest = data['destination']?.toString() ?? '';
              final stateId = resolveStateId(dest);
              if (stateId != 'custom' && stateId.isNotEmpty) {
                final match = kMalaysiaStates.firstWhere(
                  (s) => s.id == stateId,
                  orElse: () => MalaysiaState(stateId, stateId, '📍', '', ''),
                );
                exploredStates.add(match);
              }
            }

            return SingleChildScrollView(
              child: Column(
                children: [
                  _buildHero(name, user?.email ?? '', _hometownCtrl.text),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        _buildStats(totalTrips, exploredStates.length),
                        const SizedBox(height: 12),
                        _buildStatesExplored(exploredStates.toList()),
                        const SizedBox(height: 12),
                        _buildTravelHistory(tripsSnapshot),
                        const SizedBox(height: 12),
                        _buildExpandable(
                          key: 'info',
                          icon: Icons.person,
                          iconColor: kBlue600,
                          iconBg: kBlue100,
                          title: 'Basic Information',
                          child: _buildBasicInfo(),
                        ),
                        const SizedBox(height: 8),
                        _buildExpandable(
                          key: 'prefs',
                          icon: Icons.account_balance_wallet,
                          iconColor: kPurple500,
                          iconBg: const Color(0xFFF3E8FF),
                          title: 'Travel Preferences',
                          child: _buildPrefs(),
                        ),
                        const SizedBox(height: 8),
                        _buildExpandable(
                          key: 'taste',
                          icon: Icons.restaurant,
                          iconColor: kGreen500,
                          iconBg: kGreen100,
                          title: 'Dietary & Interests',
                          child: _buildTaste(),
                        ),
                        const SizedBox(height: 16),
                        _buildSaveButton(),
                        const SizedBox(height: 8),
                        _buildLogoutButton(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Hero ───────────────────────────────────────────────────────────────────

  Widget _buildHero(String name, String email, String hometown) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF1E3A8A)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Your Profile',
                style: TextStyle(color: kSlate400, fontSize: 12),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.settings,
                  size: 15,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF60A5FA), kIndigo600],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.person, size: 32, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    email,
                    style: const TextStyle(color: kSlate400, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (hometown.isNotEmpty) ...[
                        const Icon(
                          Icons.location_on,
                          size: 11,
                          color: Color(0xFF60A5FA),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          hometown,
                          style: const TextStyle(color: kSlate400, fontSize: 11),
                        ),
                        const SizedBox(width: 10),
                      ],
                      const Text('🇲🇾', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 3),
                      Text(
                        _selectedNationality,
                        style: const TextStyle(color: kSlate500, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Stats ──────────────────────────────────────────────────────────────────

  Widget _buildStats(int totalTrips, int statesCount) {
    final stats = [
      {'icon': '✈️', 'value': '$totalTrips', 'label': 'Total Trips'},
      {'icon': '🗺️', 'value': '$statesCount', 'label': 'States'},
      {'icon': '⭐', 'value': '0', 'label': 'Reviews'},
    ];

    return Row(
      children: stats
          .map(
            (s) => Expanded(
              child: Container(
                margin: EdgeInsets.only(right: s == stats.last ? 0 : 8),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kSlate100),
                  boxShadow: const [
                    BoxShadow(color: Color(0x0A000000), blurRadius: 4),
                  ],
                ),
                child: Column(
                  children: [
                    Text(s['icon']!, style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 3),
                    Text(
                      s['value']!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: kSlate800,
                      ),
                    ),
                    Text(
                      s['label']!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 9, color: kSlate400),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ── States explored ────────────────────────────────────────────────────────

  Widget _buildStatesExplored(List<MalaysiaState> explored) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('🗺️', style: TextStyle(fontSize: 16)),
              SizedBox(width: 8),
              Text(
                'Malaysia States Explored',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: kSlate800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (explored.isEmpty)
            const Text(
              'No states explored yet. Plan your first trip!',
              style: TextStyle(fontSize: 11, color: kSlate400),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: explored
                  .map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: kBlue50,
                        border: Border.all(color: kBlue200),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.emoji, style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: kBlue700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 8),
          Text(
            '${kMalaysiaStates.length - explored.length} more states to explore! 🇲🇾',
            style: const TextStyle(fontSize: 10, color: kSlate400),
          ),
        ],
      ),
    );
  }

  // ── Travel history ──────────────────────────────────────────────────

  Widget _buildTravelHistory(AsyncSnapshot<QuerySnapshot> snap) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: kBlue600, size: 16),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recent Malaysia Trips',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: kSlate800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyTripsScreen()),
                ),
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: kBlue600,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (uid == null)
            const Text(
              'Sign in to view your trips',
              style: TextStyle(fontSize: 12, color: kSlate400),
            )
          else ...[
            if (snap.hasError)
              const Text(
                'Error loading trips',
                style: TextStyle(fontSize: 12, color: kSlate400),
              )
            else if (snap.connectionState == ConnectionState.waiting)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              _buildTravelHistoryList(snap.data?.docs ?? []),
          ],
        ],
      ),
    );
  }

  Widget _buildTravelHistoryList(List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) {
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyTripsScreen()),
        ),
        child: const Text(
          'No trips yet. Tap to plan your first!',
          style: TextStyle(fontSize: 12, color: kSlate400),
        ),
      );
    }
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
    final limitedDocs = sortedDocs.take(4).toList();
    return Column(
      children: limitedDocs.map((d) {
        final info = TripCardInfo.fromFirestore(
          d.id,
          d.data() as Map<String, dynamic>,
        );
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
              if (mounted) {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ItineraryScreen(itinerary: itinerary),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to load trip: $e'),
                  ),
                );
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Image.network(
                      info.coverImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, stack) =>
                          Container(color: kSlate200),
                      loadingBuilder: (ctx, child, progress) => progress == null
                          ? child
                          : Container(color: kSlate100),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info.destination,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: kSlate700,
                        ),
                      ),
                      Text(
                        '${info.startDate} – ${info.endDate}  •  ${info.travelers} pax',
                        style: const TextStyle(
                          fontSize: 11,
                          color: kSlate400,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: kGreen50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${info.durationDays}d',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: kGreen700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: kSlate300,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Expandable sections ────────────────────────────────────────────────────

  Widget _buildExpandable({
    required String key,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required Widget child,
  }) {
    final open = _expandedSection == key;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlate100),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4)],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleSection(key),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 15, color: iconColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kSlate800,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: kSlate400,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(height: 0),
            secondChild: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: kSlate100)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: child,
              ),
            ),
            crossFadeState: open
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }

  // ── Basic Info ─────────────────────────────────────────────────────────────

  Widget _buildBasicInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Full Name'),
        const SizedBox(height: 6),
        _textField(_nameCtrl, 'Full Name'),
        const SizedBox(height: 12),
        _fieldLabel('Hometown'),
        const SizedBox(height: 6),
        _textField(_hometownCtrl, 'Hometown'),
        const SizedBox(height: 12),
        _fieldLabel('Nationality'),
        const SizedBox(height: 6),
        _dropdown<String>(
          value: _selectedNationality,
          items: _nationalities,
          onChanged: (v) => setState(() => _selectedNationality = v!),
        ),
      ],
    );
  }

  // ── Travel preferences ─────────────────────────────────────────────────────

  Widget _buildPrefs() {
    const budgets = [
      {'id': 'budget', 'emoji': '💰', 'label': 'Budget', 'sub': '< RM100'},
      {
        'id': 'moderate',
        'emoji': '💳',
        'label': 'Moderate',
        'sub': 'RM100–300',
      },
      {'id': 'luxury', 'emoji': '💎', 'label': 'Luxury', 'sub': '> RM300'},
    ];
    const paces = [
      {
        'val': 'relaxed',
        'emoji': '😌',
        'label': 'Relaxed — 1–2 activities/day',
      },
      {
        'val': 'balanced',
        'emoji': '🚶',
        'label': 'Balanced — 3–4 activities/day',
      },
      {'val': 'packed', 'emoji': '⚡', 'label': 'Packed — 5+ activities/day'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Daily Budget'),
        const SizedBox(height: 8),
        Row(
          children: budgets.map((b) {
            final sel = _budget == b['id'];
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _budget = b['id']!),
                child: Container(
                  margin: EdgeInsets.only(right: b == budgets.last ? 0 : 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFFFAF5FF) : kSlate50,
                    border: Border.all(
                      color: sel ? kPurple500 : kSlate200,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(b['emoji']!, style: const TextStyle(fontSize: 18)),
                      Text(
                        b['label']!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: sel ? kPurple700 : kSlate500,
                        ),
                      ),
                      Text(
                        b['sub']!,
                        style: const TextStyle(fontSize: 9, color: kSlate400),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _fieldLabel('Travel Pace'),
        const SizedBox(height: 8),
        ...paces.map((p) {
          final sel = _pace == p['val'];
          return GestureDetector(
            onTap: () => setState(() => _pace = p['val']!),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: sel ? kBlue50 : kSlate50,
                border: Border.all(color: sel ? kBlue600 : kSlate200, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(p['emoji']!, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Text(
                    p['label']!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: sel ? kBlue700 : kSlate600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ── Dietary & interests ────────────────────────────────────────────────────

  Widget _buildTaste() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Dietary Preferences'),
        const SizedBox(height: 8),
        _dropdown<String>(
          value: _selectedDiet,
          items: _dietOptions,
          onChanged: (v) => setState(() => _selectedDiet = v!),
        ),
        const SizedBox(height: 16),
        _fieldLabel('Travel Interests'),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 2.8,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: _interestOptions.length,
          itemBuilder: (_, i) {
            final item = _interestOptions[i];
            final sel = _interests.contains(item['label']);
            return GestureDetector(
              onTap: () => setState(
                () => sel
                    ? _interests.remove(item['label'])
                    : _interests.add(item['label']!),
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFFDF2F8) : kSlate50,
                  border: Border.all(
                    color: sel ? kPink500 : kSlate200,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Text(item['emoji']!, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item['label']!,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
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

  // ── Save / Logout ──────────────────────────────────────────────────────────

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _saving ? null : _handleSave,
        icon: _saving
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(_saved ? Icons.check : Icons.save, size: 18),
        label: Text(_saved ? 'Saved!' : 'Save Preferences'),
        style: ElevatedButton.styleFrom(
          backgroundColor: kBlue600,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 2,
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _handleLogout,
        icon: const Icon(Icons.logout, size: 18),
        label: const Text('Log Out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red[600],
          side: BorderSide(color: Colors.red[300]!),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _fieldLabel(String text) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      color: kSlate500,
      letterSpacing: 0.8,
    ),
  );

  Widget _textField(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: hint,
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
        filled: true,
        fillColor: kSlate50,
      ),
      style: const TextStyle(fontSize: 13, color: kSlate800),
    );
  }

  Widget _dropdown<T>({
    required T value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
  }) {
    final List<T> uniqueItems = items.toSet().toList();
    if (uniqueItems.isEmpty) {
      return const SizedBox();
    }
    final T safeValue = uniqueItems.contains(value) ? value : uniqueItems.first;
    return DropdownButtonFormField<T>(
      initialValue: safeValue,
      onChanged: onChanged,
      items: uniqueItems
          .map((e) => DropdownMenuItem<T>(value: e, child: Text('$e')))
          .toList(),
      decoration: InputDecoration(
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
        filled: true,
        fillColor: kSlate50,
      ),
      style: const TextStyle(fontSize: 13, color: kSlate800),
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
