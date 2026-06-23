import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';
import 'admin_ui.dart';

/// Admin screen that lists business registrations whose `status` is still
/// `pending`, and lets the admin approve or reject them.
class PendingRegistrationsScreen extends StatelessWidget {
  const PendingRegistrationsScreen({super.key});

  Future<void> _setStatus(
    BuildContext context,
    String docId,
    String status, {
    String? rejectionReason,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .update({
            'status': status,
            'reviewedAt': FieldValue.serverTimestamp(),
            if (rejectionReason != null && rejectionReason.isNotEmpty)
              'rejectionReason': rejectionReason,
            if (status == 'approved') 'rejectionReason': FieldValue.delete(),
          });
      if (context.mounted) {
        adminToast(
          context,
          status == 'approved' ? 'Business approved' : 'Business rejected',
          good: status == 'approved',
        );
      }
    } catch (e) {
      if (context.mounted) adminToast(context, 'Error: $e', good: false);
    }
  }

  Future<void> _confirmReject(
      BuildContext context, String docId, String name) async {
    final reasonController = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Reject listing?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reject “$name”? The owner will need to re-submit to be listed.',
              style: const TextStyle(color: kSlate600, height: 1.4),
            ),
            const SizedBox(height: 16),
            const Text(
              'Reason for rejection (optional)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: kSlate700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              maxLines: 3,
              maxLength: 300,
              decoration: InputDecoration(
                hintText:
                    'e.g. Missing operating hours, incomplete address...',
                hintStyle:
                    const TextStyle(fontSize: 13, color: kSlate400),
                filled: true,
                fillColor: kSlate50,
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
                  borderSide:
                      BorderSide(color: kRed600.withValues(alpha: 0.6)),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed600),
            onPressed: () =>
                Navigator.pop(ctx, reasonController.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    // result == null means cancelled; result is a String (possibly empty) means confirmed
    if (result != null && context.mounted) {
      await _setStatus(context, docId, 'rejected',
          rejectionReason: result.isNotEmpty ? result : null);
    }
  }

  Future<String> _resolveOwnerName(String ownerId) async {
    if (ownerId.isEmpty) return 'Unknown owner';
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .get();
      return (snap.data()?['name'] as String?) ?? 'Unknown owner';
    } catch (_) {
      return 'Unknown owner';
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('businesses')
        .where('status', isEqualTo: 'pending')
        .snapshots();

    return Scaffold(
      backgroundColor: kSlate50,
      appBar: adminAppBar('Pending Registrations'),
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
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) return const _AllClear();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Row(
                  children: [
                    const Text(
                      'Review queue',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kSlate700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: kAmber500,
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
                  final data = doc.data();
                  final ownerId = (data['ownerId'] as String?) ?? '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FutureBuilder<String>(
                      future: _resolveOwnerName(ownerId),
                      builder: (context, ownerSnap) {
                        final name =
                            (data['businessName'] as String?) ?? 'Unnamed';
                        return _PendingCard(
                          businessName: name,
                          businessType:
                              (data['businessType'] as String?) ?? 'Other',
                          state: (data['state'] as String?) ?? '-',
                          ownerName: ownerSnap.data ?? '…',
                          createdAt:
                              (data['createdAt'] as Timestamp?)?.toDate(),
                          onApprove: () =>
                              _setStatus(context, doc.id, 'approved'),
                          onReject: () => _confirmReject(context, doc.id, name),
                        );
                      },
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
}

IconData _typeIcon(String type) {
  final t = type.toLowerCase();
  if (t.contains('hotel') || t.contains('stay')) return Icons.hotel_outlined;
  if (t.contains('food') || t.contains('restaurant') || t.contains('cafe')) {
    return Icons.restaurant_outlined;
  }
  if (t.contains('tour') || t.contains('travel')) return Icons.tour_outlined;
  if (t.contains('shop') || t.contains('retail')) {
    return Icons.shopping_bag_outlined;
  }
  if (t.contains('transport')) return Icons.directions_car_outlined;
  return Icons.storefront_outlined;
}

class _PendingCard extends StatelessWidget {
  final String businessName;
  final String businessType;
  final String state;
  final String ownerName;
  final DateTime? createdAt;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _PendingCard({
    required this.businessName,
    required this.businessType,
    required this.state,
    required this.ownerName,
    required this.createdAt,
    required this.onApprove,
    required this.onReject,
  });

  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kBlue50,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(_typeIcon(businessType), color: kBlue700, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      businessName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: kSlate800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$businessType · $state',
                      style: const TextStyle(fontSize: 12.5, color: kSlate500),
                    ),
                  ],
                ),
              ),
              const AdminPill(
                icon: Icons.schedule,
                label: 'PENDING',
                fg: kAmber800,
                bg: kAmber50,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: kSlate100),
          const SizedBox(height: 12),
          _kv(Icons.person_outline, ownerName),
          if (createdAt != null)
            _kv(Icons.calendar_today_outlined, 'Submitted ${_fmtDate(createdAt)}'),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onReject,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed600,
                    side: const BorderSide(color: kRed200),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen600,
                    padding: const EdgeInsets.symmetric(vertical: 13),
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

  Widget _kv(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: kSlate400),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, color: kSlate600),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllClear extends StatelessWidget {
  const _AllClear();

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
                color: kGreen50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.task_alt,
                size: 36,
                color: kGreen600,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Inbox zero',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kSlate700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'No business registrations are waiting for review.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: kSlate500),
            ),
          ],
        ),
      ),
    );
  }
}
