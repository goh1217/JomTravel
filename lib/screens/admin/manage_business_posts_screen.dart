import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';
import 'admin_ui.dart';

/// Admin moderation for the *live* community business posts — the approved
/// `businesses` docs that appear in the traveler Community → Local Spots tab.
///
/// Pending registrations are handled separately by
/// `PendingRegistrationsScreen`. This screen covers what happens *after*
/// approval: an admin can unpublish a post (send it back to the review queue,
/// removing it from the feed) or delete it permanently.
class ManageBusinessPostsScreen extends StatelessWidget {
  const ManageBusinessPostsScreen({super.key});

  Future<void> _unpublish(
      BuildContext context, String docId, String name) async {
    final ok = await _confirm(
      context,
      title: 'Unpublish post?',
      body:
          '“$name” will be removed from the community feed and returned to the '
          'pending review queue. You can re-approve it anytime.',
      confirmLabel: 'Unpublish',
      danger: false,
    );
    if (ok != true || !context.mounted) return;
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .update({
        'status': 'pending',
        'reviewedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        adminToast(context, 'Post unpublished — back in review queue');
      }
    } catch (e) {
      if (context.mounted) adminToast(context, 'Error: $e', good: false);
    }
  }

  Future<void> _delete(BuildContext context, String docId, String name) async {
    final ok = await _confirm(
      context,
      title: 'Delete post?',
      body: 'Permanently delete “$name”? This cannot be undone.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (ok != true || !context.mounted) return;
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .delete();
      if (context.mounted) adminToast(context, 'Post deleted', good: false);
    } catch (e) {
      if (context.mounted) adminToast(context, 'Error: $e', good: false);
    }
  }

  Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    required bool danger,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title),
        content: Text(body, style: const TextStyle(color: kSlate600, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: danger ? kRed600 : kAmber700,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('businesses')
        .where('status', isEqualTo: 'approved')
        .snapshots();

    return Scaffold(
      backgroundColor: kSlate50,
      appBar: adminAppBar('Manage Posts'),
      body: AdminPage(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }

            // Show exactly what the community feed shows: approved + complete.
            final docs = (snap.data?.docs ?? []).where((d) {
              final m = d.data();
              final name =
                  (m['name'] ?? m['businessName'] ?? '').toString().trim();
              final cat = (m['category'] ?? '').toString().trim();
              final addr =
                  ((m['location'] as Map?)?['address'] ?? '').toString().trim();
              return name.isNotEmpty && cat.isNotEmpty && addr.isNotEmpty;
            }).toList();

            if (docs.isEmpty) return const _Empty();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Row(
                  children: [
                    const Text(
                      'Live community posts',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kSlate700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: kGreen600,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${docs.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...docs.map((doc) {
                  final m = doc.data();
                  final name =
                      (m['name'] ?? m['businessName'] ?? 'Unnamed').toString();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PostCard(
                      name: name,
                      businessType: (m['businessType'] ?? 'Other').toString(),
                      category: (m['category'] ?? '').toString(),
                      state: (m['state'] ?? '-').toString(),
                      address:
                          ((m['location'] as Map?)?['address'] ?? '').toString(),
                      photoUrl: _firstPhoto(m['photoUrls']),
                      saveCount: (m['saveCount'] as num?)?.toInt() ?? 0,
                      viewCount: (m['viewCount'] as num?)?.toInt() ?? 0,
                      onUnpublish: () => _unpublish(context, doc.id, name),
                      onDelete: () => _delete(context, doc.id, name),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  static String? _firstPhoto(dynamic raw) {
    if (raw is List && raw.isNotEmpty) return raw.first.toString();
    return null;
  }
}

class _PostCard extends StatelessWidget {
  final String name;
  final String businessType;
  final String category;
  final String state;
  final String address;
  final String? photoUrl;
  final int saveCount;
  final int viewCount;
  final VoidCallback onUnpublish;
  final VoidCallback onDelete;

  const _PostCard({
    required this.name,
    required this.businessType,
    required this.category,
    required this.state,
    required this.address,
    required this.photoUrl,
    required this.saveCount,
    required this.viewCount,
    required this.onUnpublish,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: photoUrl != null
                      ? Image.network(
                          photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const ColoredBox(
                            color: kSlate100,
                            child: Icon(Icons.storefront, color: kSlate400),
                          ),
                        )
                      : const ColoredBox(
                          color: kSlate100,
                          child: Icon(Icons.storefront, color: kSlate400),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: kSlate800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$businessType · $category · $state',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: kSlate500),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.favorite, size: 12, color: kRed600),
                        const SizedBox(width: 3),
                        Text('$saveCount',
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: kSlate600,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(width: 12),
                        const Icon(Icons.visibility_outlined,
                            size: 13, color: kSlate400),
                        const SizedBox(width: 3),
                        Text('$viewCount',
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: kSlate600,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const AdminPill(
                icon: Icons.public,
                label: 'LIVE',
                fg: kGreen700,
                bg: kGreen50,
              ),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.place_outlined, size: 14, color: kSlate400),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kSlate600),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: kSlate100),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onUnpublish,
                  icon: const Icon(Icons.visibility_off_outlined, size: 18),
                  label: const Text('Unpublish'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kAmber800,
                    side: const BorderSide(color: kAmber200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed600,
                    side: const BorderSide(color: kRed200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: kBlue50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.storefront_outlined,
                  size: 36, color: kBlue700),
            ),
            const SizedBox(height: 16),
            const Text(
              'No live posts yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kSlate700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Approved business posts will appear here once owners are live.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: kSlate500),
            ),
          ],
        ),
      ),
    );
  }
}
