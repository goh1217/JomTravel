import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/malaysia_data.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'admin_ui.dart';

class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  Future<void> _resetPassword(BuildContext context) async {
    final auth = context.read<AuthService>();
    final email = auth.currentUser?.email;
    if (email == null || email.isEmpty) return;
    try {
      await auth.resetPassword(email);
      if (context.mounted) {
        adminToast(context, 'Reset email sent to $email', good: true);
      }
    } catch (e) {
      if (context.mounted) adminToast(context, 'Error: $e', good: false);
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Log out?'),
        content: const Text(
          'You can log back in any time.',
          style: TextStyle(color: kSlate600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final auth = context.read<AuthService>();
    await auth.logout();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  void _about(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'JomTravel Admin',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [kAdminPrimary, kAdminPrimaryDark],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.travel_explore, color: Colors.white),
      ),
      applicationLegalese: 'Malaysia travel planner — admin control panel.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: adminAppBar('Settings'),
      body: AdminPage(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Profile hero
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kAdminPrimary, kAdminPrimaryDark],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [kAdminCardShadow],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (user?.name.isNotEmpty == true ? user!.name : 'A')
                          .substring(0, 1)
                          .toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Admin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'ADMINISTRATOR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const AdminSectionLabel('Account & security'),
            _Tile(
              icon: Icons.lock_reset_outlined,
              color: kAdminPrimary,
              tint: kBlue50,
              title: 'Send password reset email',
              subtitle: 'We’ll email a secure reset link',
              onTap: () => _resetPassword(context),
            ),
            const SizedBox(height: 22),

            const AdminSectionLabel('About'),
            _Tile(
              icon: Icons.info_outline,
              color: kSlate600,
              tint: kSlate100,
              title: 'About JomTravel Admin',
              subtitle: 'Version 1.0.0',
              onTap: () => _about(context),
            ),
            const SizedBox(height: 22),

            const AdminSectionLabel('Session'),
            _Tile(
              icon: Icons.logout,
              color: kRed600,
              tint: kRed50,
              title: 'Log out',
              subtitle: 'End this admin session',
              danger: true,
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;
  const _Tile({
    required this.icon,
    required this.color,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      border: danger ? kRed200 : null,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: danger ? kRed700 : kSlate800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12.5, color: kSlate500),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right,
            color: danger ? kRed200 : kSlate300,
            size: 22,
          ),
        ],
      ),
    );
  }
}
