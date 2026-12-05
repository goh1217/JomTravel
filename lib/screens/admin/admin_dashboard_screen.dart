import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/malaysia_data.dart';
import '../../services/auth_service.dart';
import '../../widgets/logout_action.dart';
import 'admin_settings_screen.dart';
import 'admin_ui.dart';
import 'manage_business_posts_screen.dart';
import 'manage_users_screen.dart';
import 'pending_registrations_screen.dart';
import 'reports_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  Stream<int> _count(Query q) => q.snapshots().map((s) => s.docs.length);

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final fs = FirebaseFirestore.instance;
    final users = fs.collection('users');
    final biz = fs.collection('businesses');

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        bottom: false,
        child: AdminPage(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Hero(
                greeting: _greeting(),
                name: user?.name ?? 'Admin',
                email: user?.email ?? '',
                kpis: [
                  _Kpi('Users', _count(users), Icons.groups_outlined,
                      const Color(0xFF38BDF8)),
                  _Kpi(
                    'Approved',
                    _count(biz.where('status', isEqualTo: 'approved')),
                    Icons.storefront_outlined,
                    const Color(0xFF34D399),
                  ),
                  _Kpi(
                    'Pending',
                    _count(biz.where('status', isEqualTo: 'pending')),
                    Icons.pending_actions_outlined,
                    const Color(0xFFFBBF24),
                  ),
                  _Kpi(
                    'Suspended',
                    _count(users.where('isSuspended', isEqualTo: true)),
                    Icons.block_outlined,
                    const Color(0xFFFB7185),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _PendingBanner(
                  stream: _count(biz.where('status', isEqualTo: 'pending')),
                ),
              ),
              const SizedBox(height: 22),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: AdminSectionLabel('Console'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    AdminActionRow(
                      icon: Icons.manage_accounts_outlined,
                      color: kGreen700,
                      tint: kGreen50,
                      title: 'Manage Users',
                      subtitle: 'Create, edit, suspend & remove accounts',
                      onTap: () => _go(context, const ManageUsersScreen()),
                    ),
                    const SizedBox(height: 12),
                    _BusinessRow(
                      pending: _count(biz.where('status', isEqualTo: 'pending')),
                      onTap: () =>
                          _go(context, const PendingRegistrationsScreen()),
                    ),
                    const SizedBox(height: 12),
                    AdminActionRow(
                      icon: Icons.dynamic_feed_outlined,
                      color: const Color(0xFF0E7490),
                      tint: const Color(0xFFECFEFF),
                      title: 'Manage Posts',
                      subtitle: 'Moderate live community business posts',
                      onTap: () =>
                          _go(context, const ManageBusinessPostsScreen()),
                    ),
                    const SizedBox(height: 12),
                    AdminActionRow(
                      icon: Icons.insights_outlined,
                      color: kAmber700,
                      tint: kAmber50,
                      title: 'Reports',
                      subtitle: 'Live platform metrics & breakdowns',
                      onTap: () => _go(context, const ReportsScreen()),
                    ),
                    const SizedBox(height: 12),
                    AdminActionRow(
                      icon: Icons.tune,
                      color: kPurple700,
                      tint: const Color(0xFFF5F3FF),
                      title: 'Settings',
                      subtitle: 'Account, security & about',
                      onTap: () => _go(context, const AdminSettingsScreen()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: AdminSectionLabel('Recent Activity'),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: _RecentActivityFeed(),
              ),
              const SizedBox(height: 28),
              const Center(
                child: Text(
                  'JomTravel Admin · v1.0.0',
                  style: TextStyle(fontSize: 11, color: kSlate400),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  void _go(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

// ── Hero header ──────────────────────────────────────────────────────────────

class _Kpi {
  final String label;
  final Stream<int> stream;
  final IconData icon;
  final Color accent;
  _Kpi(this.label, this.stream, this.icon, this.accent);
}

class _Hero extends StatelessWidget {
  final String greeting;
  final String name;
  final String email;
  final List<_Kpi> kpis;

  const _Hero({
    required this.greeting,
    required this.name,
    required this.email,
    required this.kpis,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kAdminPrimary, kAdminPrimaryDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Faint concentric "radar" motif, top-right.
          Positioned(
            right: -40,
            top: -50,
            child: _Rings(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _AdminBadge(),
                  const Spacer(),
                  Theme(
                    // Make the shared red logout icon white on the gradient.
                    data: Theme.of(context).copyWith(
                      iconTheme: const IconThemeData(color: Colors.white),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.32),
                        ),
                      ),
                      child: const _WhiteLogout(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                greeting,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              if (email.isNotEmpty)
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12.5,
                  ),
                ),
              const SizedBox(height: 20),
              // KPI strip — white cards floating on the gradient.
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: kpis.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _KpiCard(kpi: kpis[i]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminBadge extends StatelessWidget {
  const _AdminBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.shield_outlined, size: 14, color: Colors.white),
          SizedBox(width: 6),
          Text(
            'ADMINISTRATOR',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps [LogoutAction] but forces the icon white for the hero.
class _WhiteLogout extends StatelessWidget {
  const _WhiteLogout();
  @override
  Widget build(BuildContext context) {
    return IconTheme.merge(
      data: const IconThemeData(color: Colors.white),
      child: const LogoutAction(),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final _Kpi kpi;
  const _KpiCard({required this.kpi});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A0F172A),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: kpi.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(kpi.icon, size: 17, color: kpi.accent),
          ),
          const Spacer(),
          StreamBuilder<int>(
            stream: kpi.stream,
            builder: (_, snap) => Text(
              snap.hasData ? '${snap.data}' : '—',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: kSlate800,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            kpi.label.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: kSlate400,
            ),
          ),
        ],
      ),
    );
  }
}

class _Rings extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget ring(double size) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
              width: 1.4,
            ),
          ),
        );
    return SizedBox(
      width: 200,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [ring(200), ring(150), ring(100), ring(54)],
      ),
    );
  }
}

// ── Pending banner ───────────────────────────────────────────────────────────

class _PendingBanner extends StatelessWidget {
  final Stream<int> stream;
  const _PendingBanner({required this.stream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: stream,
      builder: (context, snap) {
        final count = snap.data ?? 0;
        final active = count > 0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: active ? kAmber50 : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? kAmber200 : kSlate100),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: active ? kAmber500 : kSlate100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  active ? Icons.notifications_active : Icons.check,
                  color: active ? Colors.white : kSlate400,
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      active
                          ? '$count business${count == 1 ? '' : 'es'} awaiting review'
                          : 'All caught up',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: kSlate800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      active
                          ? 'Approve or reject pending registrations'
                          : 'No pending business registrations',
                      style: const TextStyle(fontSize: 12, color: kSlate500),
                    ),
                  ],
                ),
              ),
              if (active)
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PendingRegistrationsScreen(),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: kAmber700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Review'),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ── Recent activity feed ─────────────────────────────────────────────────────

class _RecentActivityFeed extends StatelessWidget {
  const _RecentActivityFeed();

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('activity')
        .orderBy('timestamp', descending: true)
        .limit(10)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kSlate100),
            ),
            child: const Center(
              child: Text(
                'No activity yet',
                style: TextStyle(fontSize: 13, color: kSlate400),
              ),
            ),
          );
        }
        return Column(
          children: docs.map((doc) {
            final data = doc.data();
            final type = data['type'] as String? ?? '';
            final name = data['businessName'] as String? ?? 'Unknown';
            final reason = data['reason'] as String?;
            final ts = data['timestamp'] as Timestamp?;
            return _ActivityRow(
              type: type,
              businessName: name,
              reason: reason,
              timestamp: ts?.toDate(),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final String type;
  final String businessName;
  final String? reason;
  final DateTime? timestamp;

  const _ActivityRow({
    required this.type,
    required this.businessName,
    this.reason,
    this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (type) {
      'approved' => (
          Icons.check_circle_outline,
          const Color(0xFF22C55E),
          'Approved',
        ),
      'rejected' => (
          Icons.cancel_outlined,
          kRed600,
          'Rejected',
        ),
      _ => (
          Icons.storefront_outlined,
          kAdminPrimary,
          'Registered',
        ),
    };

    final timeStr = _fmt(timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSlate100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                        fontSize: 13.5, color: kSlate800, height: 1.35),
                    children: [
                      TextSpan(
                        text: '$label · ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      TextSpan(text: businessName),
                    ],
                  ),
                ),
                if (reason != null && reason!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Reason: $reason',
                    style: const TextStyle(
                      fontSize: 12,
                      color: kSlate500,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (timeStr.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    timeStr,
                    style: const TextStyle(fontSize: 11, color: kSlate400),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime? d) {
    if (d == null) return '';
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}

/// Manage-businesses row with a live pending count badge.
class _BusinessRow extends StatelessWidget {
  final Stream<int> pending;
  final VoidCallback onTap;
  const _BusinessRow({required this.pending, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AdminActionRow(
      icon: Icons.storefront_outlined,
      color: kBlue700,
      tint: kBlue50,
      title: 'Manage Businesses',
      subtitle: 'Approve or reject new registrations',
      onTap: onTap,
      trailing: StreamBuilder<int>(
        stream: pending,
        builder: (_, snap) {
          final c = snap.data ?? 0;
          if (c == 0) {
            return const Icon(Icons.chevron_right, color: kSlate300, size: 22);
          }
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: kAmber500,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$c',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          );
        },
      ),
    );
  }
}
