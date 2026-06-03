import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  String _search = '';
  String? _selectedTag;
  final Set<int> _likedIds = {};

  static final _allTags = kCommunityItineraries
      .expand((it) => it.tags)
      .toSet()
      .toList();

  List<CommunityItinerary> get _filtered => kCommunityItineraries.where((it) {
    final matchSearch =
        it.destination.toLowerCase().contains(_search.toLowerCase()) ||
        it.state.toLowerCase().contains(_search.toLowerCase());
    final matchTag = _selectedTag == null || it.tags.contains(_selectedTag);
    return matchSearch && matchTag;
  }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildSearchBar(),
                    const SizedBox(height: 12),
                    _buildTagFilter(),
                    const SizedBox(height: 12),
                    _buildTopContributors(),
                    const SizedBox(height: 12),
                    ..._buildItineraryCards(),
                    if (_filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Text(
                            'No itineraries found for "$_search".',
                            style: const TextStyle(
                              color: kSlate400,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    _buildShareCTA(),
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

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kIndigo600, kBlue700],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Community 🇲🇾',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Explore AI-optimised Malaysia itineraries by fellow travellers',
            style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statPill('4.2k', 'MY Itineraries'),
              const SizedBox(width: 12),
              _statPill('16', 'States Covered'),
              const SizedBox(width: 12),
              _statPill('96%', 'Satisfaction'),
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
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  // ── Search ─────────────────────────────────────────────────────────────────

  Widget _buildSearchBar() {
    return Container(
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.search, color: kSlate400, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search states or destinations...',
                hintStyle: TextStyle(color: kSlate400, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13, color: kSlate700),
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: kSlate100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.tune, size: 14, color: kSlate500),
          ),
        ],
      ),
    );
  }

  // ── Tags ───────────────────────────────────────────────────────────────────

  Widget _buildTagFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _tagChip('All', null),
          ..._allTags.map((tag) => _tagChip(tag, tag)),
        ],
      ),
    );
  }

  Widget _tagChip(String label, String? value) {
    final sel = _selectedTag == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedTag = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? kIndigo600 : Colors.white,
          border: Border.all(color: sel ? kIndigo600 : kSlate200),
          borderRadius: BorderRadius.circular(20),
          boxShadow: sel
              ? [BoxShadow(color: kIndigo600.withAlpha(51), blurRadius: 4)]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: sel ? Colors.white : kSlate500,
          ),
        ),
      ),
    );
  }

  // ── Top Contributors ───────────────────────────────────────────────────────

  Widget _buildTopContributors() {
    const contributors = [
      {
        'name': 'Mei Ling Tan',
        'avatar': 'ML',
        'state': 'Penang',
        'rating': '5.0',
      },
      {'name': 'Ahmad Farid', 'avatar': 'AF', 'state': 'KL', 'rating': '4.9'},
      {
        'name': 'Siti Rahayu',
        'avatar': 'SR',
        'state': 'Melaka',
        'rating': '4.9',
      },
    ];

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: kIndigo600, size: 16),
              SizedBox(width: 8),
              Text(
                'Top Malaysia Travel Guides',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: kSlate800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: contributors
                .map(
                  (c) => Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF818CF8), kBlue600],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              c['avatar']!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          c['name']!.split(' ').first,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: kSlate700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c['state']!,
                          style: const TextStyle(fontSize: 9, color: kSlate400),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star,
                              size: 11,
                              color: Color(0xFFFBBF24),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              c['rating']!,
                              style: const TextStyle(
                                fontSize: 9,
                                color: kSlate500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  // ── Itinerary cards ────────────────────────────────────────────────────────

  List<Widget> _buildItineraryCards() {
    return _filtered
        .map(
          (it) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ItineraryCard(
              item: it,
              liked: _likedIds.contains(it.id),
              onLike: () => setState(
                () => _likedIds.contains(it.id)
                    ? _likedIds.remove(it.id)
                    : _likedIds.add(it.id),
              ),
            ),
          ),
        )
        .toList();
  }

  // ── Share CTA ──────────────────────────────────────────────────────────────

  Widget _buildShareCTA() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kIndigo600, kBlue600]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: kIndigo600.withAlpha(51),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Share Your Malaysia Journey',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Help other Malaysians explore their own backyard',
                  style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Publish',
              style: TextStyle(
                color: kIndigo600,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Itinerary card ────────────────────────────────────────────────────────────

class _ItineraryCard extends StatelessWidget {
  final CommunityItinerary item;
  final bool liked;
  final VoidCallback onLike;
  const _ItineraryCard({
    required this.item,
    required this.liked,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
          children: [
            SizedBox(
              height: 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    item.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: kSlate200),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x99000000)],
                      ),
                    ),
                  ),
                  // rating
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(230),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star,
                            size: 11,
                            color: Color(0xFFFBBF24),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            item.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: kSlate700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // like button
                  Positioned(
                    top: 10,
                    left: 10,
                    child: GestureDetector(
                      onTap: onLike,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(51),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          liked ? Icons.favorite : Icons.favorite_border,
                          size: 16,
                          color: liked ? const Color(0xFFFC8181) : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  // destination info
                  Positioned(
                    bottom: 10,
                    left: 14,
                    right: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.destination,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              'by ${item.author}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                            const Text(
                              ' · ',
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 10,
                              ),
                            ),
                            const Icon(
                              Icons.location_on,
                              size: 9,
                              color: Colors.white60,
                            ),
                            Text(
                              item.state,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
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
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kSlate600),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: kSlate100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.transport,
                      style: const TextStyle(fontSize: 10, color: kSlate600),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: item.tags
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: kIndigo600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _meta(Icons.access_time, item.duration),
                      const SizedBox(width: 12),
                      _meta(Icons.group, '${item.reviews}'),
                      const SizedBox(width: 12),
                      _meta(
                        Icons.thumb_up,
                        '${liked ? item.likes + 1 : item.likes}',
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: kIndigo600,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Clone',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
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
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 11, color: kSlate400),
        const SizedBox(width: 3),
        Text(text, style: const TextStyle(fontSize: 11, color: kSlate400)),
      ],
    );
  }
}
