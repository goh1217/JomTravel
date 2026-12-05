import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/business_listing.dart';
import '../../services/auth_service.dart';
import '../../widgets/logout_action.dart';
import 'create_listing_screen.dart';

class BusinessDashboardScreen extends StatelessWidget {
  const BusinessDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Business Dashboard'),
        centerTitle: true,
        elevation: 0,
        actions: const [LogoutAction()],
      ),
      floatingActionButton: user == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: const Color(0xFF1B6CA8),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Create Post',
                style: TextStyle(color: Colors.white),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateListingScreen()),
              ),
            ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('businesses')
                  .where('ownerId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final listings = (snapshot.data?.docs ?? [])
                    .map(BusinessListing.fromFirestore)
                    .toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatusBanner(listings: listings),
                      _WelcomeCard(name: user.name, email: user.email),
                      const SizedBox(height: 20),
                      _AnalyticsCard(listings: listings),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'My Business Posts',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${listings.length} total',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (listings.isEmpty)
                        _EmptyListings(
                          onCreate: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CreateListingScreen(),
                            ),
                          ),
                        )
                      else
                        ...listings.map((l) => _ListingCard(listing: l)),
                      const SizedBox(height: 80),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// ── Status banner ──────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final List<BusinessListing> listings;
  const _StatusBanner({required this.listings});

  @override
  Widget build(BuildContext context) {
    final rejected = listings.where((l) => l.status == 'rejected').toList();
    final hasPending = listings.any((l) => l.status == 'pending');
    if (rejected.isEmpty && !hasPending) return const SizedBox.shrink();

    final isRejected = rejected.isNotEmpty;
    // Collect unique rejection reasons across all rejected listings.
    final reasons = rejected
        .map((l) => l.rejectionReason)
        .whereType<String>()
        .where((r) => r.isNotEmpty)
        .toSet()
        .toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRejected ? Colors.red[50] : Colors.orange[50],
          border: Border.all(color: isRejected ? Colors.red : Colors.orange),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isRejected ? Icons.error : Icons.info,
              color: isRejected ? Colors.red[700] : Colors.orange[700],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isRejected
                        ? '${rejected.length} listing${rejected.length == 1 ? '' : 's'} rejected'
                        : 'Pending Approval',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isRejected ? Colors.red : Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isRejected
                        ? 'Edit and resubmit the rejected listing(s) for review.'
                        : 'One or more listings are under review by our admin team.',
                    style: TextStyle(
                      color: isRejected ? Colors.red[700] : Colors.orange[700],
                      fontSize: 12,
                    ),
                  ),
                  if (reasons.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    for (final reason in reasons)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline,
                                size: 13, color: Colors.red[400]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                reason,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red[700],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Welcome ───────────────────────────────────────────────────────────────────

class _WelcomeCard extends StatelessWidget {
  final String name;
  final String email;
  const _WelcomeCard({required this.name, required this.email});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, $name!',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(email, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// ── Analytics ─────────────────────────────────────────────────────────────────

class _AnalyticsCard extends StatelessWidget {
  final List<BusinessListing> listings;
  const _AnalyticsCard({required this.listings});

  @override
  Widget build(BuildContext context) {
    final viewsMonth =
        listings.fold<int>(0, (a, l) => a + l.viewsThisMonth);
    final savesMonth =
        listings.fold<int>(0, (a, l) => a + l.savesThisMonth);
    final viewsAll = listings.fold<int>(0, (a, l) => a + l.viewCount);
    final savesAll = listings.fold<int>(0, (a, l) => a + l.saveCount);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B6CA8), Color(0xFF155A8A)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Text(
                'This Month',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                BusinessListing.monthKey(),
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _metric(
                  Icons.visibility,
                  '$viewsMonth',
                  'Views',
                  'all-time $viewsAll',
                ),
              ),
              Container(width: 1, height: 48, color: Colors.white24),
              Expanded(
                child: _metric(
                  Icons.bookmark,
                  '$savesMonth',
                  'Saves',
                  'all-time $savesAll',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(IconData icon, String value, String label, String sub) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ],
    );
  }
}

// ── Listing card ──────────────────────────────────────────────────────────────

class _ListingCard extends StatelessWidget {
  final BusinessListing listing;
  const _ListingCard({required this.listing});

  Color get _statusColor => switch (listing.status) {
        'approved' => const Color(0xFF27AE60),
        'rejected' => Colors.red,
        _ => Colors.orange,
      };

  @override
  Widget build(BuildContext context) {
    final incomplete = listing.isIncomplete;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: listing.coverPhoto != null
                      ? Image.network(
                          listing.coverPhoto!,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholder(),
                        )
                      : _placeholder(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.name.isEmpty ? 'Untitled listing' : listing.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        incomplete
                            ? 'Tap edit to complete this listing'
                            : '${listing.category} · ${listing.state}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    listing.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            if (listing.status == 'rejected' &&
                listing.rejectionReason != null &&
                listing.rejectionReason!.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        size: 14, color: Colors.red[600]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Rejection reason: ${listing.rejectionReason}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red[700],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                _miniStat(Icons.visibility, '${listing.viewsThisMonth}', ''),
                const SizedBox(width: 14),
                _miniStat(Icons.bookmark, '${listing.savesThisMonth}', ''),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _confirmDelete(context),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateListingScreen(existing: listing),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.edit, size: 16),
                  label: Text(incomplete ? 'Complete' : 'Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final name = listing.name.isEmpty ? 'this listing' : '"${listing.name}"';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete listing?'),
        content: Text(
          'Delete $name permanently? Travelers will no longer discover it, and '
          'its view/save stats will be lost. Trips that already include it are '
          'not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(listing.id)
          .delete();
      messenger.showSnackBar(
        const SnackBar(content: Text('Listing deleted')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  Widget _placeholder() => Container(
        width: 52,
        height: 52,
        color: const Color(0xFFE2E8F0),
        child: const Icon(Icons.storefront, color: Color(0xFF94A3B8)),
      );

  Widget _miniStat(IconData icon, String value, String label) {
    return Row(
      children: [
        Icon(icon, size: 15, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        if (label.isNotEmpty) ...[
          const SizedBox(width: 3),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ],
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyListings extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyListings({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.storefront_outlined,
              size: 40, color: Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          const Text(
          'No business posts yet',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Create your first business post so travelers can discover your '
            'attraction and save it to their wishlist.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Create Post'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1B6CA8),
            ),
          ),
        ],
      ),
    );
  }
}
