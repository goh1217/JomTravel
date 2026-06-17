import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';
import 'admin_ui.dart';

/// Admin reports — live platform metrics with proportional breakdowns
/// instead of flat count tiles.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: adminAppBar('Reports'),
      body: AdminPage(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: fs.collection('users').snapshots(),
          builder: (context, usersSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: fs.collection('businesses').snapshots(),
              builder: (context, bizSnap) {
                if (usersSnap.connectionState == ConnectionState.waiting ||
                    bizSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = usersSnap.data?.docs ?? [];
                final biz = bizSnap.data?.docs ?? [];

                int u(String role) =>
                    users.where((d) => (d['role']) == role).length;
                final travelers = u('traveler');
                final owners = u('business_owner');
                final admins = u('admin');
                final suspended = users
                    .where((d) => (d['isSuspended'] as bool?) ?? false)
                    .length;
                final totalUsers = users.length;

                int b(String s) =>
                    biz.where((d) => (d['status']) == s).length;
                final pending = b('pending');
                final approved = b('approved');
                final rejected = b('rejected');
                final totalBiz = biz.length;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    // Headline numbers
                    Row(
                      children: [
                        Expanded(
                          child: _HeadlineCard(
                            value: totalUsers,
                            label: 'Total users',
                            icon: Icons.groups_outlined,
                            color: kAdminPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _HeadlineCard(
                            value: totalBiz,
                            label: 'Businesses',
                            icon: Icons.storefront_outlined,
                            color: kGreen600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    const AdminSectionLabel('User composition'),
                    AdminCard(
                      child: Column(
                        children: [
                          _StackBar(
                            segments: [
                              _Seg('Travelers', travelers, kGreen500),
                              _Seg('Business', owners, kBlue600),
                              _Seg('Admins', admins, kPurple500),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _Legend('Travelers', travelers, totalUsers, kGreen500),
                          _Legend('Business owners', owners, totalUsers,
                              kBlue600),
                          _Legend('Admins', admins, totalUsers, kPurple500,
                              last: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    const AdminSectionLabel('Account status'),
                    AdminCard(
                      child: Column(
                        children: [
                          _Meter(
                            label: 'Active',
                            value: totalUsers - suspended,
                            total: totalUsers,
                            color: kGreen600,
                            icon: Icons.check_circle_outline,
                          ),
                          const SizedBox(height: 14),
                          _Meter(
                            label: 'Suspended',
                            value: suspended,
                            total: totalUsers,
                            color: kRed500,
                            icon: Icons.block_outlined,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    const AdminSectionLabel('Business approvals'),
                    AdminCard(
                      child: Column(
                        children: [
                          _Meter(
                            label: 'Pending',
                            value: pending,
                            total: totalBiz,
                            color: kAmber500,
                            icon: Icons.pending_actions_outlined,
                          ),
                          const SizedBox(height: 14),
                          _Meter(
                            label: 'Approved',
                            value: approved,
                            total: totalBiz,
                            color: kGreen600,
                            icon: Icons.verified_outlined,
                          ),
                          const SizedBox(height: 14),
                          _Meter(
                            label: 'Rejected',
                            value: rejected,
                            total: totalBiz,
                            color: kSlate400,
                            icon: Icons.cancel_outlined,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ── Headline ─────────────────────────────────────────────────────────────────

class _HeadlineCard extends StatelessWidget {
  final int value;
  final String label;
  final IconData icon;
  final Color color;
  const _HeadlineCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(height: 14),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: kSlate500,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stacked proportion bar ───────────────────────────────────────────────────

class _Seg {
  final String label;
  final int value;
  final Color color;
  _Seg(this.label, this.value, this.color);
}

class _StackBar extends StatelessWidget {
  final List<_Seg> segments;
  const _StackBar({required this.segments});

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<int>(0, (a, s) => a + s.value);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 16,
        child: total == 0
            ? Container(color: kSlate100)
            : Row(
                children: [
                  for (final s in segments)
                    if (s.value > 0)
                      Expanded(
                        flex: s.value,
                        child: Container(color: s.color),
                      ),
                ],
              ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  final bool last;
  const _Legend(
    this.label,
    this.value,
    this.total,
    this.color, {
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : (value / total * 100).round();
    return Padding(
      padding: EdgeInsets.only(top: 12, bottom: last ? 0 : 0),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: kSlate700),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: kSlate800,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: kSlate100,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$pct%',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: kSlate500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Single labelled meter ────────────────────────────────────────────────────

class _Meter extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  final IconData icon;
  const _Meter({
    required this.label,
    required this.value,
    required this.total,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final frac = total == 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kSlate700,
                ),
              ),
            ),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: frac),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: kSlate100,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}
