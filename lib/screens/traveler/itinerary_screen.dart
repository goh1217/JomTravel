import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';
import 'attraction_detail_screen.dart';
import 'route_map_screen.dart';

class ItineraryScreen extends StatefulWidget {
  final TripItinerary itinerary;
  const ItineraryScreen({super.key, required this.itinerary});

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

  /// Mutable copy of the itinerary's days so the user can add/remove stops.
  late List<_EditableDay> _days;

  static const _tabs = ['Itinerary', 'Transport', 'Docs', 'Packing'];

  @override
  void initState() {
    super.initState();
    _packedClothing
        .addAll(List.filled(widget.itinerary.clothingPacking.length, false));
    _packedEssentials
        .addAll(List.filled(widget.itinerary.essentialsPacking.length, false));
    _days = widget.itinerary.days
        .map((d) => _EditableDay(
              day: d.day,
              date: d.date,
              activities: List<Activity>.from(d.activities),
            ))
        .toList();
  }

  TripItinerary get _itin => widget.itinerary;

  void _removeStop(int dayIdx, int actIdx) {
    setState(() {
      _days[dayIdx].activities.removeAt(actIdx);
      _activeActivity = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Stop removed')),
    );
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            _buildHero(context),
            if (_itin.weatherRain > 40) _buildRainAlert(),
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
                colors: [Color(0x4D000000), Colors.transparent, Color(0x99000000)],
                stops: [0, 0.4, 1],
              ),
            ),
          ),
          // back button
          Positioned(
            top: 12, left: 12,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(51),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chevron_left, color: Colors.white, size: 22),
              ),
            ),
          ),
          // AI badge and close button
          Positioned(
            top: 12, right: 12,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(51),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6, height: 6,
                        decoration: const BoxDecoration(
                            color: kGreen500, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                      const Text('AI Optimised',
                          style: TextStyle(color: Colors.white, fontSize: 10)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(51),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 22),
                  ),
                ),
              ],
            ),
          ),
          // Destination info
          Positioned(
            bottom: 14, left: 14, right: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_itin.destination,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 11, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text(
                      _itin.days.isNotEmpty ? _itin.days.first.date : 'Trip dates',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.cloud, size: 11, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text('${_itin.weatherTemp} · ${_itin.weatherCondition}',
                        style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRainAlert() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kAmber50,
        border: Border.all(color: kAmber200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.umbrella, color: kAmber500, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_itin.weatherRain}% rain chance — pack a waterproof jacket!',
              style: const TextStyle(color: kAmber800, fontSize: 12),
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
                        ? const [BoxShadow(color: Color(0x15000000), blurRadius: 4)]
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
      case 0: return _buildItineraryTab();
      case 1: return _buildTransportTab();
      case 2: return _buildDocsTab();
      case 3: return _buildPackingTab();
      default: return const SizedBox();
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
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(
                    _editMode ? Icons.check : Icons.edit_outlined,
                    size: 16,
                  ),
                  label: Text(_editMode ? 'Done' : 'Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _editMode ? kGreen700 : kBlue700,
                    side: BorderSide(
                        color: _editMode ? kGreen500 : kBlue600),
                  ),
                  onPressed: () => setState(() => _editMode = !_editMode),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Day selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_days.length, (i) {
                final active = _selectedDay == i;
                final d = _days[i];
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedDay = i;
                    _activeActivity = 0;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? kBlue600 : Colors.white,
                      border: Border.all(
                          color: active ? kBlue600 : kSlate200),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: active
                          ? [BoxShadow(color: kBlue600.withAlpha(51), blurRadius: 6)]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Text('Day ${d.day}',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active ? Colors.white : kSlate600)),
                        if (d.date.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Text(d.date,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: active ? Colors.blue[200] : kSlate400)),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          // Activities
          ...List.generate(day.activities.length, (i) {
            final act = day.activities[i];
            final isActive = _activeActivity == i;
            final transport = getActivityTransport('moderate', _itin.stateId, i);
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
                        width: isActive ? 2 : 1),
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
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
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
                                    colors: [Colors.transparent, Color(0x80000000)],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10, left: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: activityTypeBg(act.type),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(act.type.toUpperCase(),
                                      style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: activityTypeText(act.type))),
                                ),
                              ),
                              Positioned(
                                top: 10, right: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withAlpha(102),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(act.time,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600)),
                                ),
                              ),
                              if (isActive)
                                Positioned(
                                  bottom: 10, right: 10,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: const BoxDecoration(
                                        color: kBlue600, shape: BoxShape.circle),
                                    child: Center(
                                      child: Text('${i + 1}',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ),
                              if (_editMode)
                                Positioned(
                                  bottom: 10, left: 10,
                                  child: Material(
                                    color: Colors.red,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: () =>
                                          _removeStop(_selectedDay, i),
                                      child: const SizedBox(
                                        width: 30,
                                        height: 30,
                                        child: Icon(Icons.delete,
                                            color: Colors.white, size: 16),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(act.title,
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: kSlate800)),
                            if (act.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(act.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11, color: kSlate500)),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 11, color: kSlate400),
                                const SizedBox(width: 4),
                                Text(act.location,
                                    style: const TextStyle(
                                        fontSize: 11, color: kSlate500)),
                                const SizedBox(width: 12),
                                const Icon(Icons.access_time, size: 11, color: kSlate400),
                                const SizedBox(width: 4),
                                Text(act.duration,
                                    style: const TextStyle(
                                        fontSize: 11, color: kSlate500)),
                              ],
                            ),
                            if (i < day.activities.length - 1) ...[
                              const Divider(height: 20, color: kSlate100),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: kBlue50,
                                      border: Border.all(color: kBlue200),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.navigation, size: 10, color: kBlue600),
                                        const SizedBox(width: 4),
                                        Text(transport,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: kBlue700)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text('to next stop',
                                      style: TextStyle(
                                          fontSize: 10, color: kSlate400)),
                                  const Spacer(),
                                  const Icon(Icons.chevron_right,
                                      size: 14, color: kSlate300),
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
          if (_editMode)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add stop'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBlue600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => _addStop(_selectedDay),
                ),
              ),
            ),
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
                      Text('Route Optimised! 🇲🇾',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF14532D))),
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

  // ── Transport tab ──────────────────────────────────────────────────────────

  Widget _buildTransportTab() {
    final opts = getTransportOptions('moderate', _itin.stateId);
    const tips = [
      {'icon': '🚗', 'title': 'Grab', 'color': kGreen50, 'border': kGreen200,
        'tip': 'Malaysia\'s top ride-hailing app. Download the Grab app and add a Malaysian phone number or payment card.'},
      {'icon': '🚇', 'title': 'LRT / MRT / Monorail', 'color': kBlue50, 'border': kBlue200,
        'tip': 'Available in KL & Selangor. Use Touch \'n Go card for cashless travel across all lines.'},
      {'icon': '🚌', 'title': 'RapidKL / Rapid Penang', 'color': kAmber50, 'border': kAmber200,
        'tip': 'Buses run throughout major cities. Touch \'n Go card accepted. Download the MyRapid app for routes.'},
      {'icon': '🚙', 'title': 'Rent-a-Car', 'color': Color(0xFFFAF5FF), 'border': Color(0xFFE9D5FF),
        'tip': 'Best for Cameron Highlands, Langkawi & East Malaysia. Requires valid licence. Drive on the left.'},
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
                      child: Text('Transport Guide',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: kSlate800)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: kBlue100, borderRadius: BorderRadius.circular(8)),
                      child: const Text('moderate',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: kBlue700)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...opts.map((o) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: o.bgColor,
                          border: Border.all(color: o.borderColor),
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          Text(o.icon, style: const TextStyle(fontSize: 24)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(o.label,
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: o.textColor)),
                                Text(o.detail,
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: o.textColor.withAlpha(180))),
                              ],
                            ),
                          ),
                          Icon(Icons.check_circle, size: 16, color: o.textColor.withAlpha(153)),
                        ],
                      ),
                    )),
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
                    Text('Malaysia Transport Tips',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: kSlate800)),
                  ],
                ),
                const SizedBox(height: 12),
                ...tips.map((t) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: t['color'] as Color,
                          border: Border.all(color: t['border'] as Color),
                          borderRadius: BorderRadius.circular(10)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(t['icon'] as String,
                                  style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Text(t['title'] as String,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: kSlate800)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 24),
                            child: Text(t['tip'] as String,
                                style: const TextStyle(
                                    fontSize: 11, color: kSlate600)),
                          ),
                        ],
                      ),
                    )),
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
                      Text("Touch 'n Go eWallet",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('Pay for LRT, bus, parking & more',
                          style: TextStyle(color: kBlue200, fontSize: 11)),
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
                      child: Text('💳', style: TextStyle(fontSize: 20))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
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
                    Text('Travel Documents',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: kSlate800)),
                  ],
                ),
                const SizedBox(height: 12),
                ..._itin.documents.map((doc) => Container(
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
                            child: const Icon(Icons.description,
                                size: 14, color: kBlue600),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(doc.name,
                                style: const TextStyle(
                                    fontSize: 13, color: kSlate700)),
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
                                    color: doc.verified ? kGreen700 : kAmber700),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )),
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
                const Text('🇲🇾 Malaysia Entry Tips',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: kAmber900)),
                const SizedBox(height: 8),
                ...[
                  'Malaysian citizens: MyKad is sufficient for travel within Malaysia.',
                  'Foreign visitors: Valid passport required. Check visa requirements.',
                  'Sabah & Sarawak: Malaysian citizens need MyKad/passport even for domestic travel.',
                ].map((tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ',
                              style: TextStyle(
                                  color: kAmber800, fontSize: 11)),
                          Expanded(
                            child: Text(tip,
                                style: const TextStyle(
                                    color: kAmber800, fontSize: 11)),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Packing tab ────────────────────────────────────────────────────────────

  Widget _buildPackingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _packingSection(
            icon: Icons.checkroom,
            iconColor: kPurple500,
            title: 'Clothing',
            items: _itin.clothingPacking,
            checked: _packedClothing,
            onToggle: (i) => setState(() => _packedClothing[i] = !_packedClothing[i]),
          ),
          const SizedBox(height: 12),
          _packingSection(
            icon: Icons.luggage,
            iconColor: kBlue600,
            title: 'Malaysian Travel Essentials',
            items: _itin.essentialsPacking,
            checked: _packedEssentials,
            onToggle: (i) => setState(() => _packedEssentials[i] = !_packedEssentials[i]),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kBlue50,
              border: Border.all(color: kBlue200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🌴 Malaysia Must-Haves',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E3A8A))),
                const SizedBox(height: 8),
                ...[
                  "🪙 Touch 'n Go card — for LRT, bus, highway tolls",
                  '🦟 Mosquito repellent — especially for outdoor/nature trips',
                  '🔌 No adapter needed — Malaysia uses Type G (3-pin UK)',
                  '💧 Refillable water bottle — stays hydrated in tropical heat',
                ].map((tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(tip,
                          style: const TextStyle(
                              fontSize: 11, color: kBlue700)),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _packingSection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required List<String> items,
    required List<bool> checked,
    required ValueChanged<int> onToggle,
  }) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: kSlate800)),
            ],
          ),
          const SizedBox(height: 10),
          ...List.generate(items.length, (i) => GestureDetector(
                onTap: () => onToggle(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: checked[i] ? kBlue600 : Colors.white,
                          border: Border.all(
                              color: checked[i] ? kBlue600 : kSlate300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: checked[i]
                            ? const Icon(Icons.check, size: 14, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(items[i],
                            style: TextStyle(
                                fontSize: 13,
                                color: checked[i] ? kSlate400 : kSlate700,
                                decoration: checked[i]
                                    ? TextDecoration.lineThrough
                                    : null)),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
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
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: child,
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
  final _locationCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  String _duration = '1h';
  String _type = 'sightseeing';

  static const _types = [
    'sightseeing', 'food', 'culture', 'nature', 'shopping', 'rest'
  ];
  static const _durations = ['30min', '1h', '1.5h', '2h', '3h', 'half day'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _save() {
    if (_titleCtrl.text.trim().isEmpty || _locationCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and location required')),
      );
      return;
    }
    Navigator.pop(
      context,
      Activity(
        time: _fmtTime(_time),
        title: _titleCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        duration: _duration,
        type: _type,
        image: 'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=400',
        description: _descCtrl.text.trim(),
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
          const Text('Add stop',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kSlate800)),
          const SizedBox(height: 16),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _locationCtrl,
            decoration: const InputDecoration(
              labelText: 'Location',
              border: OutlineInputBorder(),
            ),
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
                        context: context, initialTime: _time);
                    if (picked != null) setState(() => _time = picked);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _duration,
                  items: _durations
                      .map((d) =>
                          DropdownMenuItem(value: d, child: Text(d)))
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
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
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
