import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/malaysia_data.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import '../../widgets/logout_action.dart';
import 'admin_settings_screen.dart';
import 'manage_users_screen.dart';
import 'pending_registrations_screen.dart';
import 'reports_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Future<void> _handleLogout() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;
    final db = FirebaseFirestore.instance;

    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        centerTitle: true,
        actions: const [LogoutAction()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Welcome Card ──────────────────────────────────────────────
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, ${user?.name ?? 'Admin'}!',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Email: ${user?.email ?? 'N/A'}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Role: ${user?.role ?? 'N/A'}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Platform Health Stats ─────────────────────────────────────
            const Text(
              'Platform Health',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Row 1: Total Users | Active Listings
            Row(
              children: [
                Expanded(
                  child: _CountStatCard(
                    stream: db.collection('users').snapshots(),
                    label: 'Total Users',
                    icon: Icons.people,
                    color: kBlue600,
                    bgColor: kBlue50,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CountStatCard(
                    stream: db
                        .collection('businesses')
                        .where('status', isEqualTo: 'approved')
                        .snapshots(),
                    label: 'Active Listings',
                    icon: Icons.storefront,
                    color: kGreen600,
                    bgColor: kGreen50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Row 2: Pending Approvals | Total Businesses
            Row(
              children: [
                Expanded(
                  child: _CountStatCard(
                    stream: db
                        .collection('businesses')
                        .where('status', isEqualTo: 'pending')
                        .snapshots(),
                    label: 'Pending Approvals',
                    icon: Icons.pending_actions,
                    color: kAmber700,
                    bgColor: kAmber50,
                    showBadgeIfNonZero: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CountStatCard(
                    stream: db.collection('businesses').snapshots(),
                    label: 'Total Businesses',
                    icon: Icons.business_center,
                    color: kIndigo600,
                    bgColor: kBlue50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Recent Activity ───────────────────────────────────────────
            const Text(
              'Recent Activity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            _RecentActivityFeed(db: db),
            const SizedBox(height: 24),

            // ── Admin Actions ─────────────────────────────────────────────
            const Text(
              'Admin Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Live pending-count tile
            StreamBuilder<QuerySnapshot>(
              stream: db
                  .collection('businesses')
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, snap) {
                final count = snap.data?.docs.length ?? 0;
                return Card(
                  color: count > 0 ? Colors.orange[50] : null,
                  child: ListTile(
                    leading: const Icon(
                      Icons.pending_actions,
                      color: Colors.orange,
                      size: 32,
                    ),
                    title: const Text('Pending Business Registrations'),
                    subtitle: Text('$count awaiting review'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PendingRegistrationsScreen(),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: [
                _buildActionCard(
                  icon: Icons.business_center,
                  title: 'Manage Businesses',
                  color: const Color(0xFF1B6CA8),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PendingRegistrationsScreen(),
                    ),
                  ),
                ),
                _buildActionCard(
                  icon: Icons.people,
                  title: 'Manage Users',
                  color: const Color(0xFF27AE60),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ManageUsersScreen(),
                    ),
                  ),
                ),
                _buildActionCard(
                  icon: Icons.report,
                  title: 'View Reports',
                  color: Colors.orange,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportsScreen()),
                  ),
                ),
                _buildActionCard(
                  icon: Icons.settings,
                  title: 'Settings',
                  color: Colors.purple,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdminSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: _handleLogout,
                child: const Text('Log Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat card backed by a real-time Firestore stream
// ─────────────────────────────────────────────────────────────────────────────

class _CountStatCard extends StatelessWidget {
  final Stream<QuerySnapshot> stream;
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final bool showBadgeIfNonZero;

  const _CountStatCard({
    required this.stream,
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.showBadgeIfNonZero = false,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snap) {
        final count = snap.data?.size ?? 0;
        final badge = showBadgeIfNonZero && count > 0;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: badge ? kAmber200 : kSlate200,
              width: badge ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 20, color: color),
                  ),
                  if (badge)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: kAmber500,
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (snap.connectionState == ConnectionState.waiting)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: kSlate500),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Recent Activity Feed
// ─────────────────────────────────────────────────────────────────────────────

class _ActivityEvent {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final DateTime? time;

  const _ActivityEvent({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.time,
  });
}

class _RecentActivityFeed extends StatelessWidget {
  final FirebaseFirestore db;

  const _RecentActivityFeed({required this.db});

  static String _relativeTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db
          .collection('users')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .snapshots(),
      builder: (ctx, userSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db
              .collection('businesses')
              .orderBy('createdAt', descending: true)
              .limit(3)
              .snapshots(),
          builder: (ctx, bizSnap) {
            final events = <_ActivityEvent>[];

            for (final doc in userSnap.data?.docs ?? []) {
              final d = doc.data();
              events.add(_ActivityEvent(
                icon: Icons.person_add,
                color: kBlue600,
                title: 'New user: ${d['name'] ?? 'Unknown'}',
                subtitle: d['role'] ?? 'traveler',
                time: (d['createdAt'] as Timestamp?)?.toDate(),
              ));
            }
            for (final doc in bizSnap.data?.docs ?? []) {
              final d = doc.data();
              events.add(_ActivityEvent(
                icon: Icons.store,
                color: kAmber700,
                title: 'Business submitted: ${d['businessName'] ?? 'Unnamed'}',
                subtitle: d['status'] ?? 'pending',
                time: (d['createdAt'] as Timestamp?)?.toDate(),
              ));
            }

            // Sort by time descending, show top 5
            events.sort((a, b) {
              if (a.time == null && b.time == null) return 0;
              if (a.time == null) return 1;
              if (b.time == null) return -1;
              return b.time!.compareTo(a.time!);
            });
            final display = events.take(5).toList();

            if (display.isEmpty &&
                userSnap.connectionState != ConnectionState.waiting &&
                bizSnap.connectionState != ConnectionState.waiting) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kSlate200),
                ),
                child: const Center(
                  child: Text(
                    'No recent activity',
                    style: TextStyle(color: kSlate500),
                  ),
                ),
              );
            }

            if (display.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kSlate200),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: display.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: kSlate100),
                itemBuilder: (_, i) {
                  final e = display[i];
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: e.color.withOpacity(0.12),
                      child: Icon(e.icon, size: 18, color: e.color),
                    ),
                    title: Text(
                      e.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      e.subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: kSlate500,
                      ),
                    ),
                    trailing: e.time != null
                        ? Text(
                            _relativeTime(e.time!),
                            style: const TextStyle(
                              fontSize: 11,
                              color: kSlate400,
                            ),
                          )
                        : null,
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
