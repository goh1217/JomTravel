import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/malaysia_data.dart';
import '../../utils/trip_rebuild.dart';
import 'itinerary_screen.dart' hide kSlate300;
import 'packing_list_screen.dart';
import 'plan_trip_screen.dart';

/// Full list of AI-generated trips saved to Firestore for the current user.
class MyTripsScreen extends StatelessWidget {
  const MyTripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: uid == null
                  ? _emptyState(context)
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('trips')
                          .where('userId', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snap.hasError) {
                          return Center(
                            child: Text(
                              'Error: ${snap.error}',
                              style: const TextStyle(color: kSlate500),
                            ),
                          );
                        }
                        final docs = snap.data?.docs ?? [];
                        if (docs.isEmpty) return _emptyState(context);

                        // Sort by createdAt descending in memory
                        final sortedDocs =
                            List<QueryDocumentSnapshot>.from(docs)..sort((
                              a,
                              b,
                            ) {
                              final aTime =
                                  (a.data()
                                          as Map<String, dynamic>)['createdAt']
                                      as Timestamp?;
                              final bTime =
                                  (b.data()
                                          as Map<String, dynamic>)['createdAt']
                                      as Timestamp?;
                              if (aTime == null && bTime == null) return 0;
                              if (aTime == null) return 1;
                              if (bTime == null) return -1;
                              return bTime.compareTo(aTime);
                            });

                        final trips = sortedDocs
                            .map(
                              (d) => TripCardInfo.fromFirestore(
                                d.id,
                                d.data() as Map<String, dynamic>,
                              ),
                            )
                            .toList();

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          itemCount: trips.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, i) =>
                              _TripHistoryCard(info: trips[i]),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF1E3A8A)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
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
                    color: Colors.white.withAlpha(30),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Trips 🇲🇾',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Your AI-generated itineraries',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PlanTripScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: kBlue600,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Plan New',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: kBlue50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.flight_takeoff,
                size: 36,
                color: kBlue600,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No trips yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: kSlate800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create your first AI-powered Malaysia itinerary!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: kSlate500),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlanTripScreen()),
              ),
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Plan your first trip'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helper: extract state ID from destination string ──────────────────────────

String _extractStateId(String destination) {
  final lower = destination.toLowerCase();
  if (lower.contains('kelantan')) return 'kelantan';
  if (lower.contains('terengganu')) return 'terengganu';
  if (lower.contains('pahang') || lower.contains('cameron')) return 'pahang';
  if (lower.contains('johor')) return 'johor';
  if (lower.contains('sabah') || lower.contains('kota kinabalu'))
    return 'sabah';
  if (lower.contains('sarawak') || lower.contains('kuching')) return 'sarawak';
  if (lower.contains('penang') || lower.contains('pulau pinang'))
    return 'penang';
  if (lower.contains('melaka') || lower.contains('malacca')) return 'melaka';
  if (lower.contains('kedah') || lower.contains('langkawi')) return 'kedah';
  if (lower.contains('perlis')) return 'perlis';
  if (lower.contains('perak') || lower.contains('ipoh')) return 'perak';
  if (lower.contains('selangor')) return 'selangor';
  if (lower.contains('kuala lumpur') || lower.contains(' kl')) return 'kl';
  return 'kl';
}

// ── Trip History Card ─────────────────────────────────────────────────────────

class _TripHistoryCard extends StatelessWidget {
  final TripCardInfo info;
  const _TripHistoryCard({required this.info});

  String get _budgetLabel {
    switch (info.budget) {
      case 'budget':
        return '💰 Budget';
      case 'luxury':
        return '💎 Luxury';
      default:
        return '💳 Moderate';
    }
  }

  Color get _budgetBg {
    switch (info.budget) {
      case 'budget':
        return kGreen50;
      case 'luxury':
        return const Color(0xFFFAF5FF);
      default:
        return kBlue50;
    }
  }

  Color get _budgetText {
    switch (info.budget) {
      case 'budget':
        return kGreen700;
      case 'luxury':
        return kPurple700;
      default:
        return kBlue700;
    }
  }

  // ── Navigate to PackingListScreen ─────────────────────────────────────────

  void _openPackingList(BuildContext context) {
    // Parse startDate
    DateTime start;
    try {
      start = DateTime.parse(
        (info.rawDoc['startDate'] as String?) ??
            DateTime.now().toIso8601String(),
      );
    } catch (_) {
      start = DateTime.now();
    }

    // AI-generated packing list from generatedPlan
    final generatedPlan =
        info.rawDoc['generatedPlan'] as Map<String, dynamic>? ?? {};
    final aiPackingList =
        (generatedPlan['packingList'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];

    // Dietary preferences
    final dietary =
        (info.rawDoc['dietary'] as List<dynamic>?)?.cast<String>() ?? [];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PackingListScreen(
          tripId: info.id,
          stateId: _extractStateId(info.destination),
          destination: info.destination,
          startDate: start,
          durationDays: info.durationDays,
          dietary: dietary,
          aiPackingList: aiPackingList,
        ),
      ),
    );
  }

  // ── Navigate to ItineraryScreen ───────────────────────────────────────────

  Future<void> _openItinerary(BuildContext context) async {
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
                  'Loading your trip…',
                  style: TextStyle(fontSize: 13, color: kSlate600),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final itinerary = await rebuildItineraryFromFirestore(
        info.rawDoc,
        fetchPhotos: true,
      );
      if (context.mounted) {
        Navigator.pop(context); // dismiss dialog
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ItineraryScreen(itinerary: itinerary),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load trip: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openItinerary(context),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kSlate100),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Cover image ──────────────────────────────────────────────
              SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      info.coverImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: kSlate200,
                        child: const Icon(
                          Icons.landscape,
                          color: kSlate400,
                          size: 36,
                        ),
                      ),
                      loadingBuilder: (_, child, p) =>
                          p == null ? child : Container(color: kSlate100),
                    ),
                    // Gradient overlay
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xB3000000)],
                        ),
                      ),
                    ),
                    // Delete button (top-left)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: GestureDetector(
                        onTap: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Trip'),
                              content: const Text(
                                'Are you sure you want to delete this trip itinerary?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text(
                                    'Delete',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            try {
                              await FirebaseFirestore.instance
                                  .collection('trips')
                                  .doc(info.id)
                                  .delete();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Trip deleted successfully'),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to delete trip: $e'),
                                  ),
                                );
                              }
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    // Budget badge (top-right)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _budgetBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _budgetLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _budgetText,
                          ),
                        ),
                      ),
                    ),
                    // Destination info (bottom)
                    Positioned(
                      bottom: 12,
                      left: 14,
                      right: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.destination,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                size: 10,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${info.startDate} – ${info.endDate}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.people,
                                size: 10,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${info.travelers} pax',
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

              // ── Footer ───────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Row(
                  children: [
                    // Duration badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kBlue50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 11,
                            color: kBlue600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${info.durationDays} days',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: kBlue700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // ── Packing List button ───────────────────────────────
                    GestureDetector(
                      onTap: () => _openPackingList(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kGreen50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: kGreen200),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.luggage, size: 11, color: kGreen600),
                            SizedBox(width: 4),
                            Text(
                              'Packing',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: kGreen700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Spacer(),
                    Text(
                      _fmtRelative(info.createdAt),
                      style: const TextStyle(fontSize: 10, color: kSlate400),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 16, color: kSlate400),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmtRelative(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    return 'Just now';
  }
}
