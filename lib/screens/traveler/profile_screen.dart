import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/malaysia_data.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';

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
  final List<String> _interests = ['Food & Hawker', 'Heritage & Culture', 'Nature'];

  String? _expandedSection;
  bool _saving = false;
  bool _saved = false;

  static const _nationalities = [
    'Malaysian', 'Indonesian', 'Singaporean', 'Thai', 'Chinese', 'Indian',
    'British', 'American', 'Australian', 'Japanese', 'Korean', 'Filipino',
    'Vietnamese', 'Bangladeshi', 'Pakistani', 'Arab', 'French', 'German', 'Other',
  ];

  static const _dietOptions = ['Halal', 'Vegetarian', 'Vegan', 'Gluten-Free', 'No Restrictions'];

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

  static const _travelHistory = [
    {'dest': 'Penang, Malaysia', 'date': 'Feb 2026', 'rating': 5,
      'img': 'https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200',
      'transport': '🚗 Grab'},
    {'dest': 'Langkawi, Kedah', 'date': 'Nov 2025', 'rating': 5,
      'img': 'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200',
      'transport': '🚙 Rent-a-Car'},
    {'dest': 'Melaka, Malaysia', 'date': 'Aug 2025', 'rating': 4,
      'img': 'https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200',
      'transport': '🚗 Grab'},
    {'dest': 'Cameron Highlands', 'date': 'Apr 2025', 'rating': 5,
      'img': 'https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200',
      'transport': '🚙 Rent-a-Car'},
  ];

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _hometownCtrl = TextEditingController(text: 'Kuala Lumpur');
    _selectedNationality = user?.nationality ?? 'Malaysian';
    _selectedDiet = user?.dietaryPreference ?? 'Halal';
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
          _nameCtrl.text.trim(), _selectedNationality, _selectedDiet);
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
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  void _toggleSection(String key) =>
      setState(() => _expandedSection = _expandedSection == key ? null : key);

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;
    final name = _nameCtrl.text.isNotEmpty ? _nameCtrl.text : (user?.name ?? 'Traveler');

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHero(name, user?.email ?? ''),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _buildStats(),
                    const SizedBox(height: 12),
                    _buildStatesExplored(),
                    const SizedBox(height: 12),
                    _buildTravelHistory(),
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
        ),
      ),
    );
  }

  // ── Hero ───────────────────────────────────────────────────────────────────

  Widget _buildHero(String name, String email) {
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
              const Text('Your Profile',
                  style: TextStyle(color: kSlate400, fontSize: 12)),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.settings, size: 15, color: Colors.white54),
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
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Text(email,
                      style: const TextStyle(color: kSlate400, fontSize: 12)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 11, color: Color(0xFF60A5FA)),
                      const SizedBox(width: 3),
                      const Text('Kuala Lumpur',
                          style: TextStyle(color: kSlate400, fontSize: 11)),
                      const SizedBox(width: 10),
                      const Text('🇲🇾',
                          style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 3),
                      Text(_selectedNationality,
                          style: const TextStyle(color: kSlate500, fontSize: 11)),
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

  Widget _buildStats() {
    const stats = [
      {'icon': '✈️', 'value': '9', 'label': 'Total Trips'},
      {'icon': '🗺️', 'value': '7', 'label': 'States'},
      {'icon': '⏰', 'value': '31h', 'label': 'Time Saved'},
      {'icon': '⭐', 'value': '14', 'label': 'Reviews'},
    ];

    return Row(
      children: stats
          .map((s) => Expanded(
                child: Container(
                  margin: EdgeInsets.only(
                      right: s == stats.last ? 0 : 8),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kSlate100),
                    boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4)],
                  ),
                  child: Column(
                    children: [
                      Text(s['icon']!, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 3),
                      Text(s['value']!,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: kSlate800)),
                      Text(s['label']!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 9, color: kSlate400)),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  // ── States explored ────────────────────────────────────────────────────────

  Widget _buildStatesExplored() {
    const explored = [
      {'name': 'KL', 'emoji': '🏙️'},
      {'name': 'Penang', 'emoji': '🎨'},
      {'name': 'Selangor', 'emoji': '🌆'},
      {'name': 'Kedah', 'emoji': '⛵'},
      {'name': 'Melaka', 'emoji': '🏛️'},
      {'name': 'Pahang', 'emoji': '🌿'},
      {'name': 'Johor', 'emoji': '🦁'},
    ];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('🗺️', style: TextStyle(fontSize: 16)),
              SizedBox(width: 8),
              Text('Malaysia States Explored',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kSlate800)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: explored
                .map((s) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: kBlue50,
                        border: Border.all(color: kBlue200),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s['emoji']!,
                              style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                          Text(s['name']!,
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: kBlue700)),
                        ],
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),
          const Text('9 more states to explore! 🇲🇾',
              style: TextStyle(fontSize: 10, color: kSlate400)),
        ],
      ),
    );
  }

  // ── Travel history ─────────────────────────────────────────────────────────

  Widget _buildTravelHistory() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history, color: kBlue600, size: 16),
              SizedBox(width: 8),
              Text('Recent Malaysia Trips',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kSlate800)),
            ],
          ),
          const SizedBox(height: 10),
          ..._travelHistory.map((trip) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Image.network(
                          trip['img'] as String,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(color: kSlate200),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(trip['dest'] as String,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: kSlate700)),
                          Row(
                            children: [
                              Text(trip['date'] as String,
                                  style: const TextStyle(
                                      fontSize: 11, color: kSlate400)),
                              const SizedBox(width: 8),
                              Text(trip['transport'] as String,
                                  style: const TextStyle(
                                      fontSize: 10, color: kSlate400)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          Icons.star,
                          size: 11,
                          color: i < (trip['rating'] as int)
                              ? const Color(0xFFFBBF24)
                              : kSlate200,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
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
                        color: iconBg, borderRadius: BorderRadius.circular(8)),
                    child: Icon(icon, size: 15, color: iconColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: kSlate800)),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.chevron_right,
                        size: 18, color: kSlate400),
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
            crossFadeState:
                open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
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
      {'id': 'moderate', 'emoji': '💳', 'label': 'Moderate', 'sub': 'RM100–300'},
      {'id': 'luxury', 'emoji': '💎', 'label': 'Luxury', 'sub': '> RM300'},
    ];
    const paces = [
      {'val': 'relaxed', 'emoji': '😌', 'label': 'Relaxed — 1–2 activities/day'},
      {'val': 'balanced', 'emoji': '🚶', 'label': 'Balanced — 3–4 activities/day'},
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
                        color: sel ? kPurple500 : kSlate200, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(b['emoji']!, style: const TextStyle(fontSize: 18)),
                      Text(b['label']!,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: sel ? kPurple700 : kSlate500)),
                      Text(b['sub']!,
                          style: const TextStyle(
                              fontSize: 9, color: kSlate400)),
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
                border: Border.all(
                    color: sel ? kBlue600 : kSlate200, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(p['emoji']!, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Text(p['label']!,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: sel ? kBlue700 : kSlate600)),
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
              onTap: () => setState(() =>
                  sel ? _interests.remove(item['label']) : _interests.add(item['label']!)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFFDF2F8) : kSlate50,
                  border: Border.all(
                      color: sel ? kPink500 : kSlate200, width: 2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Text(item['emoji']!, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(item['label']!,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11,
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
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Icon(_saved ? Icons.check : Icons.save, size: 18),
        label: Text(_saved ? 'Saved!' : 'Save Preferences'),
        style: ElevatedButton.styleFrom(
          backgroundColor: kBlue600,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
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
              borderRadius: BorderRadius.circular(16)),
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
            letterSpacing: 0.8),
      );

  Widget _textField(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: hint,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
    return DropdownButtonFormField<T>(
      value: value,
      onChanged: onChanged,
      items: items
          .map((e) => DropdownMenuItem<T>(value: e, child: Text('$e')))
          .toList(),
      decoration: InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      child: child,
    );
  }
}
