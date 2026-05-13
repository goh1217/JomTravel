import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';

/// Admin screen: list all registered users, with role filter and a
/// suspend / un-suspend toggle.
class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  String _roleFilter = 'all';

  static const _roles = ['all', 'traveler', 'business_owner', 'admin'];

  Future<void> _toggleSuspend(String uid, bool current) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'isSuspended': !current});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(current ? 'User restored' : 'User suspended')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Query<Map<String, dynamic>> q =
        FirebaseFirestore.instance.collection('users');
    if (_roleFilter != 'all') {
      q = q.where('role', isEqualTo: _roleFilter);
    }

    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(title: const Text('Manage Users'), centerTitle: true),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _roles.map((r) {
                  final active = _roleFilter == r;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r.replaceAll('_', ' ')),
                      selected: active,
                      onSelected: (_) => setState(() => _roleFilter = r),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: q.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('No users found'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final uid = docs[i].id;
                    final suspended = (d['isSuspended'] as bool?) ?? false;
                    final role = (d['role'] as String?) ?? 'traveler';
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _roleColor(role),
                          child: Text(
                            ((d['name'] as String?) ?? '?')
                                .substring(0, 1)
                                .toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text((d['name'] as String?) ?? 'Unnamed'),
                        subtitle: Text(
                          '${(d['email'] as String?) ?? ''}\n$role',
                          style: const TextStyle(fontSize: 11),
                        ),
                        isThreeLine: true,
                        trailing: Switch(
                          value: !suspended,
                          activeThumbColor: kGreen500,
                          onChanged: (_) => _toggleSuspend(uid, suspended),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.purple;
      case 'business_owner':
        return kBlue600;
      default:
        return kGreen500;
    }
  }
}
