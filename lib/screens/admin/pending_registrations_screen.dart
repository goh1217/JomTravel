import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';

/// Admin screen — Task 1: Query businesses where status == 'pending'
/// Task 2: Show full review card with all submitted details
/// Task 3: Approve → update status to 'approved'
/// Task 4: Reject → update status to 'rejected' + store rejection reason
/// Task 5: Write notification document to Firestore (triggers FCM via Cloud Functions or is read in-app)
class PendingRegistrationsScreen extends StatelessWidget {
  const PendingRegistrationsScreen({super.key});

  // ── Task 3: Approve ────────────────────────────────────────────────────────
  Future<void> _approve(BuildContext context, String docId, String ownerId, String businessName) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .update({
        'status': 'approved',
        'reviewedAt': FieldValue.serverTimestamp(),
        'rejectionReason': null,
      });

      // Task 5: Write notification to Firestore
      await _sendNotification(
        ownerId: ownerId,
        title: '🎉 Business Approved!',
        body: 'Your business "$businessName" has been approved and is now live on JomTravel.',
        type: 'business_approved',
        businessId: docId,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Business approved!'),
            backgroundColor: kGreen600,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  // ── Task 4: Reject with reason ─────────────────────────────────────────────
  Future<void> _showRejectDialog(BuildContext context, String docId, String ownerId, String businessName) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Business'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rejecting "$businessName"',
              style: const TextStyle(fontSize: 13, color: kSlate600),
            ),
            const SizedBox(height: 12),
            const Text(
              'Reason for rejection',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g. Incomplete documents, invalid business type...',
                hintStyle: const TextStyle(fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: kRed600, foregroundColor: Colors.white),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final reason = reasonCtrl.text.trim();
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .update({
        'status': 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
        'rejectionReason': reason.isEmpty ? 'No reason provided' : reason,
      });

      // Task 5: Write notification to Firestore
      await _sendNotification(
        ownerId: ownerId,
        title: '❌ Business Application Rejected',
        body: 'Your business "$businessName" was not approved. Reason: ${reason.isEmpty ? 'No reason provided' : reason}',
        type: 'business_rejected',
        businessId: docId,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Business rejected.'),
            backgroundColor: kRed600,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  // ── Task 5: Write Firestore notification ───────────────────────────────────
  // Writes to users/{ownerId}/notifications — readable by the business owner in-app.
  // Can also trigger FCM via Firebase Cloud Functions listening to this collection.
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
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .get();
      return snap.data();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Task 1: Query Firestore 'businesses' where status == 'pending'
    final stream = FirebaseFirestore.instance
        .collection('businesses')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: false)
        .snapshots();

    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: const Text('Pending Registrations'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox, size: 48, color: kSlate400),
                    SizedBox(height: 12),
                    Text(
                      'No pending registrations',
                      style: TextStyle(color: kSlate600),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final doc = docs[i];
              final data = doc.data();
              final ownerId = (data['ownerId'] as String?) ?? '';
              final businessName = (data['businessName'] as String?) ?? 'Unnamed';

              return FutureBuilder<Map<String, dynamic>?>(
                future: _resolveOwner(ownerId),
                builder: (context, ownerSnap) {
                  final ownerData = ownerSnap.data;
                  return _PendingCard(
                    docId: doc.id,
                    data: data,
                    ownerData: ownerData,
                    onApprove: () => _approve(context, doc.id, ownerId, businessName),
                    onReject: () => _showRejectDialog(context, doc.id, ownerId, businessName),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ── Task 2: Full review card with all submitted details ─────────────────────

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

    // Additional fields if available
    final description = (data['description'] as String?) ?? '';
    final address = (data['address'] as String?) ?? '';
    final phone = (data['phone'] as String?) ?? '';
    final website = (data['website'] as String?) ?? '';
    final documents = (data['documents'] as List<dynamic>?) ?? [];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kAmber200),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        businessName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: kSlate800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: kAmber50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: kAmber200),
                      ),
                      child: const Text(
                        'PENDING',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: kAmber800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Core details
                _kv(Icons.category_outlined, 'Type', '$businessType · $state'),
                _kv(Icons.person_outline, 'Owner', ownerName),
                _kv(Icons.email_outlined, 'Email', ownerEmail),
                _kv(Icons.calendar_today_outlined, 'Submitted', _fmtDate(createdAt)),

                // Expandable extra details
                if (description.isNotEmpty || address.isNotEmpty || phone.isNotEmpty || documents.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Row(
                      children: [
                        Text(
                          _expanded ? 'Hide details' : 'Show all details',
                          style: const TextStyle(
                            fontSize: 12,
                            color: kBlue600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Icon(
                          _expanded ? Icons.expand_less : Icons.expand_more,
                          size: 16,
                          color: kBlue600,
                        ),
                      ],
                    ),
                  ),
                  if (_expanded) ...[
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: kSlate100),
                    const SizedBox(height: 8),
                    if (description.isNotEmpty)
                      _kv(Icons.description_outlined, 'Description', description),
                    if (address.isNotEmpty)
                      _kv(Icons.location_on_outlined, 'Address', address),
                    if (phone.isNotEmpty)
                      _kv(Icons.phone_outlined, 'Phone', phone),
                    if (website.isNotEmpty)
                      _kv(Icons.language_outlined, 'Website', website),
                    if (documents.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'Uploaded Documents',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: kSlate700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...documents.map((doc) => Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Row(
                              children: [
                                const Icon(Icons.attach_file, size: 13, color: kSlate500),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    doc.toString(),
                                    style: const TextStyle(fontSize: 11, color: kBlue600),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ],
                ],
              ],
            ),
          ),

          const Divider(height: 1, color: kSlate100),

          // ── Action buttons ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onReject,
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kRed600,
                      side: const BorderSide(color: kRed600),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onApprove,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kGreen500,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: kSlate400),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kSlate600,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, color: kSlate700),
            ),
          ),
        ],
      ),
    );
  }
}