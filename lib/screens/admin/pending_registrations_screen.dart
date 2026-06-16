import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';

/// Admin screen that lists business registrations whose `status` is
/// still `pending`, and lets the admin approve or reject them.
class PendingRegistrationsScreen extends StatelessWidget {
  const PendingRegistrationsScreen({super.key});

  // ── Approve ──────────────────────────────────────────────────────────────

  Future<void> _approve(BuildContext context, String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .update({
        'status': 'approved',
        'reviewedAt': FieldValue.serverTimestamp(),
        'rejectionReason': FieldValue.delete(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing approved')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // ── Reject with reason dialog ─────────────────────────────────────────────

  Future<void> _showRejectDialog(BuildContext context, String docId) async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Registration'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Please provide a reason for rejection. '
              'This will be stored and visible to the business owner.',
              style: TextStyle(fontSize: 13, color: kSlate600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'e.g. Incomplete documents, invalid business type…',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text(
              'Reject',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(docId)
          .update({
        'status': 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
        'rejectionReason': ctrl.text.trim(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing rejected')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // ── Owner name lookup ─────────────────────────────────────────────────────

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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('businesses')
        .where('status', isEqualTo: 'pending')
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
              return FutureBuilder<String>(
                future: _resolveOwnerName(ownerId),
                builder: (context, ownerSnap) {
                  return _PendingCard(
                    businessName:
                        (data['businessName'] as String?) ?? 'Unnamed',
                    businessType:
                        (data['businessType'] as String?) ?? 'Other',
                    state: (data['state'] as String?) ?? '-',
                    ownerName: ownerSnap.data ?? '…',
                    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
                    onApprove: () => _approve(context, doc.id),
                    onReject: () => _showRejectDialog(context, doc.id),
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

// ─────────────────────────────────────────────────────────────────────────────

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
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kSlate100),
      ),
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
                    fontWeight: FontWeight.w600,
                    color: kSlate800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          const SizedBox(height: 8),
          _kv(Icons.category, '$businessType · $state'),
          _kv(Icons.person, ownerName),
          if (createdAt != null)
            _kv(Icons.calendar_today, 'Submitted ${_fmtDate(createdAt)}'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onReject,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGreen500,
                    foregroundColor: Colors.white,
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
          Icon(icon, size: 14, color: kSlate500),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: kSlate600),
            ),
          ),
        ],
      ),
    );
  }
}
