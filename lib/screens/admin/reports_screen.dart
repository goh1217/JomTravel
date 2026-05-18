import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';

/// Admin reports — high-level counts pulled live from Firestore.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  Stream<int> _count(Query q) =>
      q.snapshots().map((s) => s.docs.length);

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final users = fs.collection('users');
    final biz = fs.collection('businesses');

    final tiles = <_ReportTile>[
      _ReportTile(
        title: 'Total Users',
        stream: _count(users),
        color: kBlue600,
        icon: Icons.people,
      ),
      _ReportTile(
        title: 'Travelers',
        stream: _count(users.where('role', isEqualTo: 'traveler')),
        color: kGreen500,
        icon: Icons.flight_takeoff,
      ),
      _ReportTile(
        title: 'Business Owners',
        stream:
            _count(users.where('role', isEqualTo: 'business_owner')),
        color: Colors.indigo,
        icon: Icons.business_center,
      ),
      _ReportTile(
        title: 'Suspended Users',
        stream: _count(users.where('isSuspended', isEqualTo: true)),
        color: Colors.red,
        icon: Icons.block,
      ),
      _ReportTile(
        title: 'Pending Businesses',
        stream: _count(biz.where('status', isEqualTo: 'pending')),
        color: Colors.orange,
        icon: Icons.pending_actions,
      ),
      _ReportTile(
        title: 'Approved Businesses',
        stream: _count(biz.where('status', isEqualTo: 'approved')),
        color: kGreen700,
        icon: Icons.check_circle,
      ),
      _ReportTile(
        title: 'Rejected Businesses',
        stream: _count(biz.where('status', isEqualTo: 'rejected')),
        color: Colors.grey,
        icon: Icons.cancel,
      ),
    ];

    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(title: const Text('Reports'), centerTitle: true),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1,
        children: tiles.map((t) => _buildCard(t)).toList(),
      ),
    );
  }

  Widget _buildCard(_ReportTile t) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kSlate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(t.icon, color: t.color, size: 26),
          const Spacer(),
          StreamBuilder<int>(
            stream: t.stream,
            builder: (_, snap) {
              final v = snap.data;
              return Text(
                v == null ? '…' : '$v',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: t.color,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            t.title,
            style: const TextStyle(
                fontSize: 12,
                color: kSlate600,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _ReportTile {
  final String title;
  final Stream<int> stream;
  final Color color;
  final IconData icon;
  _ReportTile({
    required this.title,
    required this.stream,
    required this.color,
    required this.icon,
  });
}
