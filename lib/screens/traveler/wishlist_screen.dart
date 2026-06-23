import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';
import '../../models/business_listing.dart';
import 'business_listing_detail_screen.dart';
import 'plan_trip_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: uid == null
            ? const Center(child: Text('Sign in to view your wishlist'))
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('savedAttractions')
                    .orderBy('savedAt', descending: true)
                    .snapshots(),
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? [];
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Header(count: docs.length),
                      Expanded(
                        child: docs.isEmpty
                            ? const _EmptyWishlist()
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 16, 16, 28),
                                itemCount: docs.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, i) =>
                                    _WishlistCard(doc: docs[i]),
                              ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int count;
  const _Header({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kBlue600, kIndigo600]),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Wishlist',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$count saved attraction${count == 1 ? '' : 's'} ready for trip planning',
            style: const TextStyle(color: Color(0xFFDCEBFF), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _EmptyWishlist extends StatelessWidget {
  const _EmptyWishlist();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bookmark_border, size: 44, color: kSlate400),
            const SizedBox(height: 12),
            const Text(
              'No saved attractions yet',
              style: TextStyle(
                color: kSlate800,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Save business posts from Community, then add them as stops when planning.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kSlate500, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlanTripScreen()),
              ),
              style: FilledButton.styleFrom(backgroundColor: kBlue600),
              icon: const Icon(Icons.add_location_alt),
              label: const Text('Plan a Trip'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WishlistCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _WishlistCard({required this.doc});

  Future<void> _open(BuildContext context) async {
    final listingId = (doc.data()['listingId'] as String?) ?? doc.id;
    try {
      final listingDoc = await FirebaseFirestore.instance
          .collection('businesses')
          .doc(listingId)
          .get();
      if (!context.mounted) return;
      if (!listingDoc.exists || listingDoc.data()?['status'] != 'approved') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This attraction is no longer available')),
        );
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BusinessListingDetailScreen(
            listing: BusinessListing.fromFirestore(listingDoc),
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open attraction: $e')),
        );
      }
    }
  }

  Future<void> _remove(BuildContext context) async {
    try {
      await doc.reference.delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Removed from wishlist')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Remove failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final photo = data['photoUrl'] as String?;
    final name = (data['name'] as String?) ?? 'Saved attraction';
    final state = (data['state'] as String?) ?? '';
    final category = (data['category'] as String?) ?? '';
    final address = (data['address'] as String?) ?? '';

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _open(context),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kSlate100),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Color(0x0A000000), blurRadius: 4),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: SizedBox(
                width: 96,
                height: 104,
                child: photo == null || photo.isEmpty
                    ? Container(
                        color: kSlate200,
                        child: const Icon(Icons.place, color: kSlate400),
                      )
                    : Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: kSlate200,
                          child: const Icon(Icons.image, color: kSlate400),
                        ),
                      ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kSlate800,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [category, state].where((v) => v.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kSlate500, fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      address.isEmpty ? 'Tap to view details' : address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kSlate500, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              onPressed: () => _remove(context),
              icon: const Icon(Icons.bookmark_remove, color: kBlue600),
            ),
          ],
        ),
      ),
    );
  }
}
