import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/malaysia_data.dart';
import '../../models/business_listing.dart';
import '../../models/published_journey.dart';
import '../../services/auth_service.dart';
import '../../services/journey_service.dart';
import '../../utils/trip_rebuild.dart';
import '../../widgets/publish_journey_dialog.dart';
import 'business_listing_detail_screen.dart';
import 'itinerary_screen.dart' hide kSlate300;

enum _JourneySort { mostCloned, mostLiked, newest }

/// Maps a free-text destination to one of the 16 Malaysian states (display
/// name), or '' when none recognised. Used for the state filter on journeys.
String malaysianStateOf(String destination) {
  final l = destination.toLowerCase();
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

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  int _tab = 0; // 0 = Journeys, 1 = Business Posts

  // Journeys filters
  String _jSearch = '';
  String? _jState;
  _JourneySort _sort = _JourneySort.mostCloned;

  // ── Journeys filtering ───────────────────────────────────────────────────────

  List<PublishedJourney> _applyJourneys(List<PublishedJourney> all) {
    final q = _jSearch.trim().toLowerCase();
    final list = all.where((j) {
      final matchSearch = q.isEmpty ||
          j.title.toLowerCase().contains(q) ||
          j.destination.toLowerCase().contains(q) ||
          j.authorName.toLowerCase().contains(q);
      final matchState =
          _jState == null || malaysianStateOf(j.destination) == _jState;
      return matchSearch && matchState;
    }).toList();

    list.sort((a, b) {
      switch (_sort) {
        case _JourneySort.mostCloned:
          return b.cloneCount.compareTo(a.cloneCount);
        case _JourneySort.mostLiked:
          return b.likeCount.compareTo(a.likeCount);
        case _JourneySort.newest:
          return b.createdAt.compareTo(a.createdAt);
      }
    });
    return list;
  }

  String get _sortLabel => switch (_sort) {
        _JourneySort.mostCloned => 'Most cloned',
        _JourneySort.mostLiked => 'Most liked',
        _JourneySort.newest => 'Newest',
      };

  void _openSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Sort journeys',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: kSlate800)),
              ),
            ),
            _sortTile(_JourneySort.mostCloned, 'Most cloned', Icons.copy_all),
            _sortTile(_JourneySort.mostLiked, 'Most liked', Icons.favorite),
            _sortTile(_JourneySort.newest, 'Newest', Icons.schedule),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _sortTile(_JourneySort mode, String label, IconData icon) {
    final selected = _sort == mode;
    return ListTile(
      leading: Icon(icon, color: selected ? kIndigo600 : kSlate500),
      title: Text(label,
          style: TextStyle(
              color: selected ? kIndigo600 : kSlate800,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      trailing: selected ? const Icon(Icons.check, color: kIndigo600) : null,
      onTap: () {
        setState(() => _sort = mode);
        Navigator.pop(context);
      },
    );
  }

  // ── Publish ─────────────────────────────────────────────────────────────────

  void _openPublishSheet() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PublishPickerSheet(uid: uid),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final stream =
        FirebaseFirestore.instance.collection('publishedJourneys').snapshots();

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snap) {
            final all = (snap.data?.docs ?? [])
                .map(PublishedJourney.fromFirestore)
                .toList();
            final loading = snap.connectionState == ConnectionState.waiting;

            return Column(
              children: [
                _buildHeader(all),
                _buildTabBar(),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [
                      _buildJourneysTab(all, loading),
                      const _LocalSpotsTab(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader(List<PublishedJourney> all) {
    final destinations = <String>{for (final j in all) j.destination}.length;
    final clones = all.fold<int>(0, (a, j) => a + j.cloneCount);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kIndigo600, kBlue700],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Community 🇲🇾',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              _statPill('${all.length}', 'Journeys'),
              const SizedBox(width: 12),
              _statPill('$destinations', 'Destinations'),
              const SizedBox(width: 12),
              _statPill('$clones', 'Clones'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statPill(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(38),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 9)),
          ],
        ),
      ),
    );
  }

  // ── Tab bar ───────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    Widget tab(int i, String label, IconData icon) {
      final sel = _tab == i;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _tab = i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: sel ? kIndigo600 : Colors.transparent,
                  width: 2.5,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: sel ? kIndigo600 : kSlate400),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: sel ? kIndigo600 : kSlate400)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      color: Colors.white,
      child: Row(
        children: [
          tab(0, 'Journeys', Icons.public),
          tab(1, 'Business Posts', Icons.storefront),
        ],
      ),
    );
  }

  // ── Journeys tab ──────────────────────────────────────────────────────────────

  Widget _buildJourneysTab(List<PublishedJourney> all, bool loading) {
    final journeys = _applyJourneys(all);
    final states = <String>{
      for (final j in all)
        if (malaysianStateOf(j.destination).isNotEmpty)
          malaysianStateOf(j.destination)
    }.toList()
      ..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _searchBar(
            'Search destinations or authors...',
            (v) => setState(() => _jSearch = v),
            trailing: GestureDetector(
              onTap: _openSortSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: kIndigo600.withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(children: [
                  Icon(Icons.tune, size: 14, color: kIndigo600),
                  SizedBox(width: 4),
                  Icon(Icons.expand_more, size: 14, color: kIndigo600),
                ]),
              ),
            ),
          ),
          if (states.isNotEmpty) ...[
            const SizedBox(height: 12),
            _filterRow('State', states, _jState,
                (v) => setState(() => _jState = v)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.public, color: kIndigo600, size: 16),
              const SizedBox(width: 6),
              const Text('Shared Journeys',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kSlate800)),
              const Spacer(),
              GestureDetector(
                onTap: _openSortSheet,
                child: Row(children: [
                  Text(_sortLabel,
                      style: const TextStyle(fontSize: 11, color: kSlate500)),
                  const Icon(Icons.expand_more, size: 14, color: kSlate500),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (loading)
            const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()))
          else if (journeys.isEmpty)
            _emptyBox(
              Icons.public_off,
              _jSearch.isNotEmpty || _jState != null
                  ? 'No journeys match your filters.'
                  : 'No shared journeys yet. Be the first to publish one!',
            )
          else
            ...journeys.map((j) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _JourneyCard(journey: j),
                )),
          const SizedBox(height: 12),
          _shareCTA(),
        ],
      ),
    );
  }

  // ── Shared helpers ─────────────────────────────────────────────────────────────

  Widget _searchBar(String hint, ValueChanged<String> onChanged,
      {Widget? trailing}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlate100),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.search, color: kSlate400, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: kSlate400, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13, color: kSlate700),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  /// A labelled horizontal chip filter ("All" + values). [selected] = null → All.
  Widget _filterRow(String label, List<String> values, String? selected,
      ValueChanged<String?> onSelect) {
    Widget chip(String text, String? value) {
      final sel = selected == value;
      return GestureDetector(
        onTap: () => onSelect(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: sel ? kIndigo600 : Colors.white,
            border: Border.all(color: sel ? kIndigo600 : kSlate200),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(text,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: sel ? Colors.white : kSlate500)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: kSlate500,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              chip('All', null),
              ...values.map((v) => chip(v, v)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyBox(IconData icon, String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlate100),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: kSlate400),
          const SizedBox(height: 12),
          Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: kSlate500)),
        ],
      ),
    );
  }

  Widget _shareCTA() {
    return GestureDetector(
      onTap: _openPublishSheet,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kIndigo600, kBlue600]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: kIndigo600.withAlpha(51),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Share Your Malaysia Journey',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Publish a trip so other travellers can clone it',
                      style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 11)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('Publish',
                  style: TextStyle(
                      color: kIndigo600,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Business Posts tab ────────────────────────────────────────────────────────

class _LocalSpotsTab extends StatefulWidget {
  const _LocalSpotsTab();

  @override
  State<_LocalSpotsTab> createState() => _LocalSpotsTabState();
}

class _LocalSpotsTabState extends State<_LocalSpotsTab> {
  String _search = '';
  String? _state;
  String? _bizType;
  String? _type;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('businesses')
        .where('status', isEqualTo: 'approved')
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        final all = (snap.data?.docs ?? [])
            .map(BusinessListing.fromFirestore)
            .where((l) => !l.isIncomplete)
            .toList();

        final states = <String>{
          for (final l in all)
            if (l.state.isNotEmpty) l.state
        }.toList()
          ..sort();
        final bizTypes = <String>{
          for (final l in all)
            if (l.businessType.isNotEmpty) l.businessType
        }.toList()
          ..sort();
        final types = <String>{
          for (final l in all)
            if (l.category.isNotEmpty) l.category
        }.toList()
          ..sort();

        final q = _search.trim().toLowerCase();
        final list = all.where((l) {
          final matchSearch = q.isEmpty ||
              l.name.toLowerCase().contains(q) ||
              l.address.toLowerCase().contains(q);
          final matchState = _state == null || l.state == _state;
          final matchBiz = _bizType == null || l.businessType == _bizType;
          final matchType = _type == null || l.category == _type;
          return matchSearch && matchState && matchBiz && matchType;
        }).toList()
          ..sort((a, b) => b.saveCount.compareTo(a.saveCount));

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _searchField('Search business posts...',
                  (v) => setState(() => _search = v)),
              if (states.isNotEmpty) ...[
                const SizedBox(height: 12),
                _chipRow('State', states, _state,
                    (v) => setState(() => _state = v)),
              ],
              if (bizTypes.isNotEmpty) ...[
                const SizedBox(height: 12),
                _chipRow('Business Type', bizTypes, _bizType,
                    (v) => setState(() => _bizType = v)),
              ],
              if (types.isNotEmpty) ...[
                const SizedBox(height: 12),
                _chipRow('Category', types, _type,
                    (v) => setState(() => _type = v)),
              ],
              const SizedBox(height: 16),
              if (snap.connectionState == ConnectionState.waiting)
                const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()))
              else if (list.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kSlate100),
                  ),
                  child: const Column(children: [
                    Icon(Icons.storefront_outlined, size: 36, color: kSlate400),
                    SizedBox(height: 12),
                    Text('No business posts match your filters.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: kSlate500)),
                  ]),
                )
              else
                ...list.map((l) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _LocalSpotCard(key: ValueKey(l.id), listing: l),
                    )),
            ],
          ),
        );
      },
    );
  }

  Widget _searchField(String hint, ValueChanged<String> onChanged) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlate100),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.search, color: kSlate400, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: kSlate400, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13, color: kSlate700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipRow(String label, List<String> values, String? selected,
      ValueChanged<String?> onSelect) {
    Widget chip(String text, String? value) {
      final sel = selected == value;
      return GestureDetector(
        onTap: () => onSelect(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: sel ? kIndigo600 : Colors.white,
            border: Border.all(color: sel ? kIndigo600 : kSlate200),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(text,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: sel ? Colors.white : kSlate500)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: kSlate500,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              chip('All', null),
              ...values.map((v) => chip(v, v)),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocalSpotCard extends StatefulWidget {
  final BusinessListing listing;
  const _LocalSpotCard({super.key, required this.listing});

  @override
  State<_LocalSpotCard> createState() => _LocalSpotCardState();
}

class _LocalSpotCardState extends State<_LocalSpotCard> {
  bool _saved = false;
  bool _busy = false;

  BusinessListing get listing => widget.listing;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>>? get _savedRef {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('savedAttractions')
        .doc(listing.id);
  }

  DocumentReference<Map<String, dynamic>> get _listingRef =>
      FirebaseFirestore.instance.collection('businesses').doc(listing.id);

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final ref = _savedRef;
    if (ref == null) return;
    try {
      final snap = await ref.get();
      if (mounted) setState(() => _saved = snap.exists);
    } catch (_) {}
  }

  Future<void> _toggleSave() async {
    final ref = _savedRef;
    if (ref == null || _busy) return;

    setState(() => _busy = true);
    final monthField = 'monthlySaves.${BusinessListing.monthKey()}';
    try {
      if (_saved) {
        await ref.delete();
        await _listingRef.update({
          'saveCount': FieldValue.increment(-1),
          monthField: FieldValue.increment(-1),
        });
        if (mounted) setState(() => _saved = false);
      } else {
        await ref.set({
          'listingId': listing.id,
          'name': listing.name,
          'address': listing.address,
          'lat': listing.lat,
          'lng': listing.lng,
          'placeId': listing.placeId,
          'category': listing.category,
          'businessType': listing.businessType,
          'state': listing.state,
          'operatingHours': listing.operatingHours,
          'estimatedCost': listing.estimatedCost,
          'description': listing.description,
          'photoUrl': listing.coverPhoto,
          'photoUrls': listing.photoUrls,
          'savedAt': FieldValue.serverTimestamp(),
        });
        await _listingRef.update({
          'saveCount': FieldValue.increment(1),
          monthField: FieldValue.increment(1),
        });
        if (mounted) setState(() => _saved = true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wishlist update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BusinessListingDetailScreen(listing: listing),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kSlate100),
          boxShadow: const [
            BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
              child: SizedBox(
                width: 96,
                height: 96,
                child: listing.coverPhoto != null
                    ? Image.network(
                        listing.coverPhoto!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: kSlate200,
                          child: const Icon(Icons.image, color: kSlate400),
                        ),
                      )
                    : Container(
                        color: kSlate200,
                        child: const Icon(Icons.storefront, color: kSlate400),
                      ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: kSlate800)),
                    const SizedBox(height: 2),
                    Text('${listing.category} · ${listing.state}',
                        style: const TextStyle(fontSize: 11, color: kSlate500)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.bookmark, size: 12, color: kIndigo600),
                        const SizedBox(width: 3),
                        Text('${listing.saveCount} saved',
                            style: const TextStyle(
                                fontSize: 11, color: kSlate500)),
                        const SizedBox(width: 12),
                        const Icon(Icons.visibility,
                            size: 12, color: kSlate400),
                        const SizedBox(width: 3),
                        Text('${listing.viewCount} views',
                            style: const TextStyle(
                                fontSize: 11, color: kSlate500)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.chevron_right, color: kSlate400),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: _busy ? null : _toggleSave,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _saved ? kBlue600 : kBlue50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _busy
                      ? const Padding(
                          padding: EdgeInsets.all(9),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _saved ? Icons.bookmark : Icons.bookmark_border,
                          size: 18,
                          color: _saved ? Colors.white : kBlue600,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Journey card ────────────────────────────────────────────────────────────────

class _JourneyCard extends StatefulWidget {
  final PublishedJourney journey;
  const _JourneyCard({required this.journey});

  @override
  State<_JourneyCard> createState() => _JourneyCardState();
}

class _JourneyCardState extends State<_JourneyCard> {
  bool _liked = false;
  bool _busy = false;

  PublishedJourney get _j => widget.journey;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> get _journeyRef =>
      FirebaseFirestore.instance.collection('publishedJourneys').doc(_j.id);

  DocumentReference<Map<String, dynamic>>? get _likeRef {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('likedJourneys')
        .doc(_j.id);
  }

  @override
  void initState() {
    super.initState();
    _loadLiked();
  }

  Future<void> _loadLiked() async {
    final ref = _likeRef;
    if (ref == null) return;
    try {
      final s = await ref.get();
      if (mounted) setState(() => _liked = s.exists);
    } catch (_) {}
  }

  Future<void> _toggleLike() async {
    final ref = _likeRef;
    if (ref == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (_liked) {
        await ref.delete();
        await _journeyRef.update({'likeCount': FieldValue.increment(-1)});
        if (mounted) setState(() => _liked = false);
      } else {
        await ref.set(
            {'journeyId': _j.id, 'likedAt': FieldValue.serverTimestamp()});
        await _journeyRef.update({'likeCount': FieldValue.increment(1)});
        if (mounted) setState(() => _liked = true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not update like: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clone() async {
    final uid = _uid;
    if (uid == null || _busy) return;
    setState(() => _busy = true);
    try {
      await JourneyService().cloneJourney(journey: _j, uid: uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cloned to My Trips ✅')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Clone failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _isAuthor => _uid != null && _uid == _j.authorId;

  Future<void> _unpublish() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Unpublish journey?'),
        content: const Text(
          'It will be removed from the Community feed. Your own trip is not '
          'affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Unpublish'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _busy = true);
    try {
      await _journeyRef.delete();
      // The Community stream rebuilds and removes this card automatically.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Journey unpublished')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Unpublish failed: $e')));
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _open() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
            child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator())),
      ),
    );
    try {
      final itinerary =
          await rebuildItineraryFromFirestore(_j.toRawDoc(), fetchPhotos: true);
      if (mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ItineraryScreen(
              itinerary: itinerary,
              readOnly: true,
              journeySource: _j,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to open: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _open,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kSlate100),
          boxShadow: const [
            BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              SizedBox(
                height: 140,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _j.coverImageUrl.isNotEmpty
                        ? Image.network(_j.coverImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Container(color: kSlate200))
                        : Container(color: kSlate200),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0x99000000)],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(230),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${_j.durationDays}d',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: kSlate700)),
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      left: 14,
                      right: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_j.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold)),
                          Text('${_j.destination} · by ${_j.authorName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_j.description.isNotEmpty) ...[
                      Text(
                        _j.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: kSlate600),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        _meta(Icons.thumb_up, '${_j.likeCount}'),
                        const SizedBox(width: 12),
                        _meta(Icons.copy_all, '${_j.cloneCount}'),
                        const SizedBox(width: 12),
                        _meta(Icons.place, '${_j.stopCount} stops'),
                        const Spacer(),
                        if (_isAuthor)
                          GestureDetector(
                            onTap: _busy ? null : _unpublish,
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: kRed50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.delete_outline,
                              size: 16, color: kRed600),
                        ),
                      ),
                    GestureDetector(
                      onTap: _busy ? null : _toggleLike,
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: _liked ? kBlue50 : kSlate100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                              size: 14,
                              color: _liked ? kBlue600 : kSlate600,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _liked ? 'Liked' : 'Like',
                              style: TextStyle(
                                color: _liked ? kBlue600 : kSlate600,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _busy ? null : _clone,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: kIndigo600,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Clone',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                      ),
                    ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 13, color: kSlate400),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 11, color: kSlate500)),
      ],
    );
  }
}

// ── Publish picker (choose a trip to publish) ─────────────────────────────────────

class _PublishPickerSheet extends StatelessWidget {
  final String uid;
  const _PublishPickerSheet({required this.uid});

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('trips')
        .where('userId', isEqualTo: uid)
        .snapshots();

    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Publish a trip',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kSlate800)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Pick one of your trips to share with the community.',
                  style: TextStyle(fontSize: 12, color: kSlate500)),
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()));
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'No trips yet. Plan a trip first, then publish it here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: kSlate500)),
                  );
                }
                final trips = docs
                    .map((d) => TripCardInfo.fromFirestore(d.id, d.data()))
                    .toList();
                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: trips.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _PublishRow(trip: trips[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PublishRow extends StatefulWidget {
  final TripCardInfo trip;
  const _PublishRow({required this.trip});

  @override
  State<_PublishRow> createState() => _PublishRowState();
}

class _PublishRowState extends State<_PublishRow> {
  bool _busy = false;

  Future<void> _publish() async {
    if (_busy) return;
    final t = widget.trip;
    final city = t.destination.split(',').first.trim();
    final details = await showPublishJourneyDialog(
      context,
      defaultTitle: '${t.durationDays}-Day $city Trip',
    );
    if (details == null || !mounted) return;

    setState(() => _busy = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await JourneyService().publishTrip(
        tripData: t.rawDoc,
        authorId: auth.currentUser?.uid ?? '',
        authorName: auth.currentUser?.name ?? 'Traveler',
        title: details.title,
        description: details.description,
      );
      navigator.pop();
      messenger.showSnackBar(
          const SnackBar(content: Text('Journey published to Community 🎉')));
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Publish failed: $e')));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kSlate200),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              t.coverImageUrl,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 48,
                height: 48,
                color: kSlate200,
                child: const Icon(Icons.landscape, size: 18, color: kSlate400),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.destination,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kSlate800)),
                Text('${t.durationDays} days · ${t.travelers} pax',
                    style: const TextStyle(fontSize: 11, color: kSlate500)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : FilledButton(
                  onPressed: _publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: kIndigo600,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Publish', style: TextStyle(fontSize: 12)),
                ),
        ],
      ),
    );
  }
}
