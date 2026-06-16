import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/malaysia_data.dart';
import '../../services/auth_service.dart';
import '../../widgets/logout_action.dart';
import '../auth/login_screen.dart';

class BusinessDashboardScreen extends StatefulWidget {
  const BusinessDashboardScreen({super.key});

  @override
  State<BusinessDashboardScreen> createState() =>
      _BusinessDashboardScreenState();
}

class _BusinessDashboardScreenState extends State<BusinessDashboardScreen> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _statusSub;
  String? _lastKnownStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _listenToStatus());
  }

  void _listenToStatus() {
    final uid =
        Provider.of<AuthService>(context, listen: false).currentUser?.uid;
    if (uid == null) return;

    _statusSub = FirebaseFirestore.instance
        .collection('businesses')
        .where('ownerId', isEqualTo: uid)
        .limit(1)
        .snapshots()
        .listen((snap) {
      if (snap.docs.isEmpty) return;
      final data = snap.docs.first.data();
      final status = data['status'] as String? ?? 'pending';

      // First snapshot — record without showing dialog
      if (_lastKnownStatus == null) {
        _lastKnownStatus = status;
        return;
      }

      // Status changed → show dialog
      if (status != _lastKnownStatus) {
        _lastKnownStatus = status;
        if (status == 'approved' || status == 'rejected') {
          final reason = data['rejectionReason'] as String?;
          _showStatusDialog(status, reason);
        }
      }
    });
  }

  void _showStatusDialog(String status, String? rejectionReason) {
    if (!mounted) return;
    final approved = status == 'approved';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              approved ? Icons.check_circle : Icons.cancel,
              color: approved ? kGreen600 : kRed600,
              size: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                approved ? 'Registration Approved!' : 'Registration Rejected',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              approved
                  ? 'Congratulations! Your business has been approved. You can now manage your listing.'
                  : 'Unfortunately, your business registration was not approved.',
              style: const TextStyle(fontSize: 13),
            ),
            if (!approved && rejectionReason != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kRed50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: kRed200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reason:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: kRed700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rejectionReason,
                      style: const TextStyle(fontSize: 12, color: kRed700),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approved ? kGreen600 : kRed600,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Dashboard'),
        centerTitle: true,
        elevation: 0,
        actions: const [LogoutAction()],
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Status Banner ──────────────────────────────────────
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('businesses')
                          .where('ownerId', isEqualTo: user.uid)
                          .limit(1)
                          .snapshots(),
                      builder: (context, snap) {
                        if (!snap.hasData || snap.data!.docs.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final data = snap.data!.docs.first.data();
                        final status = data['status'] as String? ?? 'pending';
                        if (status == 'approved') return const SizedBox.shrink();

                        final isRejected = status == 'rejected';
                        final reason = data['rejectionReason'] as String?;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isRejected ? kRed50 : kAmber50,
                                border: Border.all(
                                  color: isRejected ? kRed500 : kAmber500,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        isRejected
                                            ? Icons.error
                                            : Icons.hourglass_top,
                                        color: isRejected ? kRed700 : kAmber700,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        isRejected
                                            ? 'Registration Rejected'
                                            : 'Pending Approval',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color:
                                              isRejected ? kRed700 : kAmber700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    isRejected
                                        ? 'Your business registration was not approved.'
                                        : 'Your business is under review by the admin team.',
                                    style: TextStyle(
                                      color: isRejected ? kRed700 : kAmber700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (isRejected && reason != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Reason: $reason',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: kRed700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        );
                      },
                    ),

                    // ── Welcome Card ───────────────────────────────────────
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${user.name}!',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Email: ${user.email}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Stats Grid ─────────────────────────────────────────
                    const Text(
                      'Dashboard',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      children: [
                        _buildStatCard(
                          icon: Icons.business,
                          title: 'Manage Listings',
                          count: '0',
                          color: const Color(0xFF1B6CA8),
                        ),
                        _buildStatCard(
                          icon: Icons.calendar_today,
                          title: 'Bookings',
                          count: '0',
                          color: const Color(0xFF27AE60),
                        ),
                        _buildStatCard(
                          icon: Icons.star,
                          title: 'Reviews',
                          count: '0',
                          color: Colors.amber,
                        ),
                        _buildStatCard(
                          icon: Icons.trending_up,
                          title: 'Revenue',
                          count: 'RM0',
                          color: Colors.purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── Logout ─────────────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style:
                            ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () async {
                          final auth =
                              Provider.of<AuthService>(context, listen: false);
                          final nav = Navigator.of(context);
                          await auth.logout();
                          if (!mounted) return;
                          nav.pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                        child: const Text('Log Out'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String count,
    required Color color,
  }) {
    return Card(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 8),
          Text(count,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}
