import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';
import 'admin_ui.dart';

/// Admin screen — Task 1: Query businesses where status == 'pending'
/// Task 2: Show full review card with all submitted details
/// Task 3: Approve → update status to 'approved'
/// Task 4: Reject → update status to 'rejected' + store rejection reason
/// Task 5: Write notification document to Firestore (read in-app by owner)
class PendingRegistrationsScreen extends StatelessWidget {
  const PendingRegistrationsScreen({super.key});

  Future<void> _approve(BuildContext context, String docId, String ownerId, String businessName) async {
    try {
      await FirebaseFirestore.instance.collection('businesses').doc(docId).update({
        'status': 'approved',
        'reviewedAt': FieldValue.serverTimestamp(),
        'rejectionReason': null,
      });

      await _sendNotification(
        ownerId: ownerId,
        title: '🎉 Business Approved!',
        body: 'Your business "$businessName" has been approved and is now live on JomTravel.',
        type: 'business_approved',
        businessId: docId,
      );

      if (context.mounted) adminToast(context, 'Business approved', good: true);
    } catch (e) {
      if (context.mounted) adminToast(context, 'Error: $e', good: false);
    }
  }

  Future<void> _confirmReject(BuildContext context, String docId, String ownerId, String businessName) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Reject listing?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reject "$businessName"? The owner will need to re-submit to be listed.',
              style: const TextStyle(color: kSlate600, height: 1.4),
            ),
            const SizedBox(height: 14),
            const Text('Reason for rejection', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g. Incomplete documents, invalid business type...',
                hintStyle: const TextStyle(fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      final reason = reasonCtrl.text.trim();
      await FirebaseFirestore.instance.collection('businesses').doc(docId).update({
        'status': 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
        'rejectionReason': reason.isEmpty ? 'No reason provided' : reason,
      });

      await _sendNotification(
        ownerId: ownerId,
        title: '❌ Business Application Rejected',
        body: 'Your business "$businessName" was not approved. Reason: ${reason.isEmpty ? 'No reason provided' : reason}',
        type: 'business_rejected',
        businessId: docId,
      );

      if (context.mounted) adminToast(context, 'Business rejected', good: false);
    } catch (e) {
      if (context.mounted) adminToast(context, 'Error: $e', good: false);
    }
  }

  Future<void> _sendNotification({
    required String ownerId,
    required String title,
    required String body,
    required String type,
    required String businessId,
  }) async {
    if (ownerId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .collection('notifications')
          .add({
        'title': title,
        'body': body,
        'type': type,
        'businessId': businessId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[PendingRegistrations] Notification error: $e');
    }
  }

  Future<Map<String, dynamic>?> _resolveOwner(String ownerId) async {
    if (ownerId.isEmpty) return null;
    try {
      final snap = await FirebaseFirestore.instance.collection('users').doc(ownerId).get();
      return snap.data();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('businesses')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: false)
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
            if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) return const _AllClear();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Row(
                  children: [
                    const Text('Review queue',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kSlate700)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: kAmber500, borderRadius: BorderRadius.circular(20)),
                      child: Text('${docs.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...docs.map((doc) {
                  final data = doc.data();
                  final ownerId = (data['ownerId'] as String?) ?? '';
                  final businessName = (data['businessName'] as String?) ?? 'Unnamed';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FutureBuilder<Map<String, dynamic>?>(
                      future: _resolveOwner(ownerId),
                      builder: (context, ownerSnap) {
                        return _PendingCard(
                          docId: doc.id,
                          data: data,
                          ownerData: ownerSnap.data,
                          onApprove: () => _approve(context, doc.id, ownerId, businessName),
                          onReject: () => _confirmReject(context, doc.id, ownerId, businessName),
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
  if (t.contains('food') || t.contains('restaurant') || t.contains('cafe')) return Icons.restaurant_outlined;
  if (t.contains('tour') || t.contains('travel')) return Icons.tour_outlined;
  if (t.contains('shop') || t.contains('retail')) return Icons.shopping_bag_outlined;
  if (t.contains('transport')) return Icons.directions_car_outlined;
  return Icons.storefront_outlined;
}

class _PendingCard extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;
  final Map<String, dynamic>? ownerData;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _PendingCard({
    required this.docId,
    required this.data,
    required this.ownerData,
    required this.onApprove,
    required this.onReject,
  });

  @override
  State<_PendingCard> createState() => _PendingCardState();
}

class _PendingCardState extends State<_PendingCard> {
  bool _expanded = false;

  String _fmtDate(DateTime? d) {
    if (d == null) return '—';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final owner = widget.ownerData;

    final businessName = (data['businessName'] as String?) ?? 'Unnamed';
    final businessType = (data['businessType'] as String?) ?? '—';
    final state = (data['state'] as String?) ?? '—';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final ownerName = (owner?['name'] as String?) ?? '—';
    final ownerEmail = (owner?['email'] as String?) ?? '—';

    final description = (data['description'] as String?) ?? '';
    final address = (data['address'] as String?) ?? '';
    final phone = (data['phone'] as String?) ?? '';
    final website = (data['website'] as String?) ?? '';
    final documents = (data['documents'] as List<dynamic>?) ?? [];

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
                decoration: BoxDecoration(color: kBlue50, borderRadius: BorderRadius.circular(13)),
                child: Icon(_typeIcon(businessType), color: kBlue700, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(businessName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kSlate800)),
                    const SizedBox(height: 4),
                    Text('$businessType · $state', style: const TextStyle(fontSize: 12.5, color: kSlate500)),
                  ],
                ),
              ),
              const AdminPill(icon: Icons.schedule, label: 'PENDING', fg: kAmber800, bg: kAmber50),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: kSlate100),
          const SizedBox(height: 12),

          _kv(Icons.person_outline, 'Owner: $ownerName'),
          _kv(Icons.email_outlined, 'Email: $ownerEmail'),
          if (createdAt != null) _kv(Icons.calendar_today_outlined, 'Submitted ${_fmtDate(createdAt)}'),

          if (description.isNotEmpty || address.isNotEmpty || phone.isNotEmpty || documents.isNotEmpty) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Row(
                children: [
                  Text(_expanded ? 'Hide details' : 'Show all details',
                      style: const TextStyle(fontSize: 12, color: kBlue600, fontWeight: FontWeight.w500)),
                  Icon(_expanded ? Icons.expand_less : Icons.expand_more, size: 16, color: kBlue600),
                ],
              ),
            ),
            if (_expanded) ...[
              const SizedBox(height: 8),
              const Divider(height: 1, color: kSlate100),
              const SizedBox(height: 8),
              if (description.isNotEmpty) _kv(Icons.description_outlined, 'Description: $description'),
              if (address.isNotEmpty) _kv(Icons.location_on_outlined, 'Address: $address'),
              if (phone.isNotEmpty) _kv(Icons.phone_outlined, 'Phone: $phone'),
              if (website.isNotEmpty) _kv(Icons.language_outlined, 'Website: $website'),
              if (documents.isNotEmpty) ...[
                const SizedBox(height: 6),
                const Text('Uploaded Documents',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kSlate700)),
                const SizedBox(height: 4),
                ...documents.map((doc) => Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        children: [
                          const Icon(Icons.attach_file, size: 13, color: kSlate500),
                          const SizedBox(width: 4),
                          Expanded(
                              child: Text(doc.toString(),
                                  style: const TextStyle(fontSize: 11, color: kBlue600))),
                        ],
                      ),
                    )),
              ],
            ],
          ],

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onReject,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed600,
                    side: const BorderSide(color: kRed200),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: widget.onApprove,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen600,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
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
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: kSlate400),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: kSlate600))),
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
              decoration: const BoxDecoration(color: kGreen50, shape: BoxShape.circle),
              child: const Icon(Icons.task_alt, size: 36, color: kGreen600),
            ),
            const SizedBox(height: 16),
            const Text('Inbox zero',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kSlate700)),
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
