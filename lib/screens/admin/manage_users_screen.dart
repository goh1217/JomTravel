import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/malaysia_data.dart';
import '../../services/auth_error_messages.dart';
import '../../services/auth_service.dart';

/// Admin "Manage Users" console.
///
/// Full CRUD over the `users` collection: create accounts, edit profiles &
/// roles, suspend / restore access, and delete profiles — on top of live search,
/// role + status filtering and at-a-glance population stats.
class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  // Filters are ValueNotifiers (not setState) so typing in the search box never
  // rebuilds the StreamBuilder/toolbar subtree — that rebuild was dropping the
  // text field's focus after every keystroke on web.
  final _roleFilter = ValueNotifier<String>('all');
  final _statusFilter = ValueNotifier<String>('all'); // all | active | suspended
  final _search = ValueNotifier<String>('');
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _roleFilter.dispose();
    _statusFilter.dispose();
    _search.dispose();
    super.dispose();
  }

  String get _adminUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  // ── Mutations ──────────────────────────────────────────────────────────────

  AuthService get _auth => context.read<AuthService>();

  Future<void> _toggleSuspend(String uid, bool currentlySuspended) async {
    try {
      await _auth.adminSetSuspended(uid, !currentlySuspended);
      _toast(
        currentlySuspended ? 'Access restored' : 'User suspended',
        good: currentlySuspended,
      );
    } catch (e) {
      _toast(authErrorMessage(e), good: false);
    }
  }

  Future<void> _delete(_UserRow u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete user?'),
        content: Text(
          'This permanently removes ${u.name.isEmpty ? 'this user' : u.name}\'s '
          'profile. They will no longer be able to use the app. This cannot be '
          'undone.',
          style: const TextStyle(color: kSlate600, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _auth.adminDeleteUser(u.uid);
      _toast('User deleted', good: true);
    } catch (e) {
      _toast(authErrorMessage(e), good: false);
    }
  }

  Future<void> _openForm({_UserRow? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UserFormSheet(existing: existing),
    );
    if (saved == true && mounted) {
      _toast(existing == null ? 'User created' : 'Changes saved', good: true);
    }
  }

  void _openDetails(_UserRow u) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UserDetailSheet(
        user: u,
        isSelf: u.uid == _adminUid,
        onEdit: () {
          Navigator.pop(context);
          _openForm(existing: u);
        },
        onToggleSuspend: () {
          Navigator.pop(context);
          _toggleSuspend(u.uid, u.suspended);
        },
        onDelete: () {
          Navigator.pop(context);
          _delete(u);
        },
      ),
    );
  }

  void _toast(String msg, {required bool good}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: good ? kGreen600 : kRed600,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              Icon(
                good ? Icons.check_circle_outline : Icons.error_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(msg)),
            ],
          ),
        ),
      );
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: const Text('Manage Users'),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: kSlate800,
        elevation: 0,
        shape: const Border(bottom: BorderSide(color: kSlate200)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: const Color(0xFF1B6CA8),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('New user'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _ErrorState(message: '${snap.error}');
          }

          final rows = (snap.data?.docs ?? [])
              .map(_UserRow.fromDoc)
              .toList()
            ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

          final stats = _Stats.from(rows);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                children: [
                  _Toolbar(
                    stats: stats,
                    searchCtrl: _searchCtrl,
                    roleFilter: _roleFilter,
                    statusFilter: _statusFilter,
                    onSearch: (v) => _search.value = v,
                  ),
                  Expanded(
                    // Only this list rebuilds when filters change — the search
                    // field above stays mounted and keeps focus while typing.
                    child: AnimatedBuilder(
                      animation: Listenable.merge(
                        [_search, _roleFilter, _statusFilter],
                      ),
                      builder: (context, _) {
                        final visible = rows.where(_matches).toList();
                        final filtering = _search.value.trim().isNotEmpty ||
                            _roleFilter.value != 'all' ||
                            _statusFilter.value != 'all';

                        final body = visible.isEmpty
                            ? _EmptyState(filtered: rows.isNotEmpty)
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 96),
                                itemCount: visible.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final u = visible[i];
                                  return _UserCard(
                                    user: u,
                                    isSelf: u.uid == _adminUid,
                                    onTap: () => _openDetails(u),
                                    onEdit: () => _openForm(existing: u),
                                    onToggleSuspend: () =>
                                        _toggleSuspend(u.uid, u.suspended),
                                    onDelete: () => _delete(u),
                                  );
                                },
                              );

                        if (!filtering) return body;
                        return Column(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 0, 20, 8),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${visible.length} of ${rows.length} '
                                  '${rows.length == 1 ? 'user' : 'users'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: kSlate500,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(child: body),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  bool _matches(_UserRow u) {
    final role = _roleFilter.value;
    final status = _statusFilter.value;
    final query = _search.value.trim().toLowerCase();
    if (role != 'all' && u.role != role) return false;
    if (status == 'active' && u.suspended) return false;
    if (status == 'suspended' && !u.suspended) return false;
    if (query.isNotEmpty) {
      if (!u.name.toLowerCase().contains(query) &&
          !u.email.toLowerCase().contains(query)) {
        return false;
      }
    }
    return true;
  }
}

// ── Model row ────────────────────────────────────────────────────────────────

class _UserRow {
  final String uid;
  final String name;
  final String email;
  final String role;
  final bool suspended;
  final String? nationality;
  final String? dietaryPreference;
  final DateTime? createdAt;

  _UserRow({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.suspended,
    this.nationality,
    this.dietaryPreference,
    this.createdAt,
  });

  factory _UserRow.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return _UserRow(
      uid: d.id,
      name: (m['name'] as String?)?.trim() ?? '',
      email: (m['email'] as String?) ?? '',
      role: (m['role'] as String?) ?? 'traveler',
      suspended: (m['isSuspended'] as bool?) ?? false,
      nationality: m['nationality'] as String?,
      dietaryPreference: m['dietaryPreference'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  String get initials {
    final n = name.isNotEmpty ? name : email;
    return n.isEmpty ? '?' : n.substring(0, 1).toUpperCase();
  }
}

class _Stats {
  final int total, travelers, businesses, admins, suspended;
  const _Stats(
    this.total,
    this.travelers,
    this.businesses,
    this.admins,
    this.suspended,
  );

  factory _Stats.from(List<_UserRow> rows) {
    var t = 0, b = 0, a = 0, s = 0;
    for (final r in rows) {
      switch (r.role) {
        case 'traveler':
          t++;
          break;
        case 'business_owner':
          b++;
          break;
        case 'admin':
          a++;
          break;
      }
      if (r.suspended) s++;
    }
    return _Stats(rows.length, t, b, a, s);
  }
}

// ── Role / status visual meta ────────────────────────────────────────────────

class _RoleMeta {
  final String label;
  final Color fg;
  final Color bg;
  final IconData icon;
  const _RoleMeta(this.label, this.fg, this.bg, this.icon);
}

_RoleMeta _roleMeta(String role) {
  switch (role) {
    case 'admin':
      return const _RoleMeta(
        'Admin',
        kPurple700,
        Color(0xFFF5F3FF),
        Icons.shield_outlined,
      );
    case 'business_owner':
      return const _RoleMeta(
        'Business',
        kBlue700,
        kBlue50,
        Icons.storefront_outlined,
      );
    default:
      return const _RoleMeta(
        'Traveler',
        kGreen700,
        kGreen50,
        Icons.luggage_outlined,
      );
  }
}

// ── Toolbar (stats + search + filters) ───────────────────────────────────────

class _Toolbar extends StatelessWidget {
  final _Stats stats;
  final TextEditingController searchCtrl;
  final ValueNotifier<String> roleFilter;
  final ValueNotifier<String> statusFilter;
  final ValueChanged<String> onSearch;

  const _Toolbar({
    required this.stats,
    required this.searchCtrl,
    required this.roleFilter,
    required this.statusFilter,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kSlate100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StatPill('Total', stats.total, kSlate700, Icons.groups_outlined),
                _StatPill(
                  'Travelers',
                  stats.travelers,
                  kGreen700,
                  Icons.luggage_outlined,
                ),
                _StatPill(
                  'Businesses',
                  stats.businesses,
                  kBlue700,
                  Icons.storefront_outlined,
                ),
                _StatPill(
                  'Admins',
                  stats.admins,
                  kPurple700,
                  Icons.shield_outlined,
                ),
                _StatPill(
                  'Suspended',
                  stats.suspended,
                  kRed600,
                  Icons.block_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Search — own widget so keystrokes never rebuild this toolbar.
          _SearchField(controller: searchCtrl, onChanged: onSearch),
          const SizedBox(height: 12),
          // Role segmented
          ValueListenableBuilder<String>(
            valueListenable: roleFilter,
            builder: (_, role, _) => _SegBar(
              value: role,
              onChanged: (v) => roleFilter.value = v,
              items: const [
                (value: 'all', label: 'All', icon: null),
                (
                  value: 'traveler',
                  label: 'Travelers',
                  icon: Icons.luggage_outlined,
                ),
                (
                  value: 'business_owner',
                  label: 'Business',
                  icon: Icons.storefront_outlined,
                ),
                (value: 'admin', label: 'Admins', icon: Icons.shield_outlined),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Status segmented
          ValueListenableBuilder<String>(
            valueListenable: statusFilter,
            builder: (_, status, _) => _SegBar(
              value: status,
              onChanged: (v) => statusFilter.value = v,
              items: const [
                (value: 'all', label: 'Any status', icon: null),
                (
                  value: 'active',
                  label: 'Active',
                  icon: Icons.check_circle_outline,
                ),
                (
                  value: 'suspended',
                  label: 'Suspended',
                  icon: Icons.block_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Search input isolated from the toolbar/list rebuilds. The text field widget
/// is built once and kept mounted (preserving focus while typing); only the
/// trailing clear button reacts to the controller via [ValueListenableBuilder].
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _SearchField({required this.controller, required this.onChanged});

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search by name or email',
        hintStyle: const TextStyle(color: kSlate400),
        prefixIcon: const Icon(Icons.search, color: kSlate400),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  icon: const Icon(Icons.close, size: 18, color: kSlate400),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
        filled: true,
        fillColor: kSlate50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: _border(kSlate200),
        enabledBorder: _border(kSlate200),
        focusedBorder: _border(const Color(0xFF1B6CA8), 1.5),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  const _StatPill(this.label, this.value, this.color, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: kSlate50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kSlate100),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: kSlate500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegBar extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final List<({String value, String label, IconData? icon})> items;
  const _SegBar({
    required this.value,
    required this.onChanged,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kSlate100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: items.map((it) {
          final active = it.value == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(it.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: active
                      ? const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (it.icon != null) ...[
                      Icon(
                        it.icon,
                        size: 15,
                        color: active ? const Color(0xFF1B6CA8) : kSlate500,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        it.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? kSlate800 : kSlate500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── User card ────────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  final _UserRow user;
  final bool isSelf;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onToggleSuspend;
  final VoidCallback onDelete;

  const _UserCard({
    required this.user,
    required this.isSelf,
    required this.onTap,
    required this.onEdit,
    required this.onToggleSuspend,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final meta = _roleMeta(user.role);
    final dim = user.suspended;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: dim ? kRed200 : kSlate100),
          ),
          child: Row(
            children: [
              // Avatar
              Stack(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: meta.bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      user.initials,
                      style: TextStyle(
                        color: meta.fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  if (dim)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        decoration: BoxDecoration(
                          color: kRed600,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        padding: const EdgeInsets.all(2),
                        child: const Icon(
                          Icons.block,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              // Identity
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.name.isEmpty ? 'Unnamed' : user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: kSlate800,
                            ),
                          ),
                        ),
                        if (isSelf) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: kSlate100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'YOU',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: kSlate500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email.isEmpty ? 'No email' : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: kSlate500),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _Pill(
                          icon: meta.icon,
                          label: meta.label,
                          fg: meta.fg,
                          bg: meta.bg,
                        ),
                        const SizedBox(width: 6),
                        _Pill(
                          icon: dim
                              ? Icons.block
                              : Icons.check_circle_outline,
                          label: dim ? 'Suspended' : 'Active',
                          fg: dim ? kRed700 : kGreen700,
                          bg: dim ? kRed50 : kGreen50,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Overflow menu
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: kSlate400),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (v) {
                  switch (v) {
                    case 'view':
                      onTap();
                      break;
                    case 'edit':
                      onEdit();
                      break;
                    case 'suspend':
                      onToggleSuspend();
                      break;
                    case 'delete':
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'view',
                    child: _MenuRow(Icons.visibility_outlined, 'View details'),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: _MenuRow(Icons.edit_outlined, 'Edit'),
                  ),
                  PopupMenuItem(
                    value: 'suspend',
                    enabled: !isSelf,
                    child: _MenuRow(
                      dim ? Icons.lock_open_outlined : Icons.block_outlined,
                      dim ? 'Restore access' : 'Suspend',
                      color: isSelf ? kSlate300 : (dim ? kGreen700 : kAmber700),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    enabled: !isSelf,
                    child: _MenuRow(
                      Icons.delete_outline,
                      'Delete',
                      color: isSelf ? kSlate300 : kRed600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  const _MenuRow(this.icon, this.label, {this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color ?? kSlate600),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: color ?? kSlate700)),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color fg;
  final Color bg;
  const _Pill({
    required this.icon,
    required this.label,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Detail sheet ─────────────────────────────────────────────────────────────

class _UserDetailSheet extends StatelessWidget {
  final _UserRow user;
  final bool isSelf;
  final VoidCallback onEdit;
  final VoidCallback onToggleSuspend;
  final VoidCallback onDelete;

  const _UserDetailSheet({
    required this.user,
    required this.isSelf,
    required this.onEdit,
    required this.onToggleSuspend,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final meta = _roleMeta(user.role);
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: meta.bg,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.initials,
                  style: TextStyle(
                    color: meta.fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name.isEmpty ? 'Unnamed' : user.name,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: kSlate800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _Pill(
                          icon: meta.icon,
                          label: meta.label,
                          fg: meta.fg,
                          bg: meta.bg,
                        ),
                        const SizedBox(width: 6),
                        _Pill(
                          icon: user.suspended
                              ? Icons.block
                              : Icons.check_circle_outline,
                          label: user.suspended ? 'Suspended' : 'Active',
                          fg: user.suspended ? kRed700 : kGreen700,
                          bg: user.suspended ? kRed50 : kGreen50,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _DetailRow(Icons.email_outlined, 'Email', user.email),
          _DetailRow(
            Icons.public,
            'Nationality',
            user.nationality?.isNotEmpty == true ? user.nationality! : '—',
          ),
          _DetailRow(
            Icons.restaurant_outlined,
            'Dietary',
            user.dietaryPreference?.isNotEmpty == true
                ? user.dietaryPreference!
                : '—',
          ),
          _DetailRow(
            Icons.calendar_today_outlined,
            'Joined',
            user.createdAt == null ? '—' : _fmtDate(user.createdAt!),
          ),
          _DetailRow(Icons.tag, 'User ID', user.uid, copyable: true),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1B6CA8),
                    side: const BorderSide(color: kSlate200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSelf ? null : onToggleSuspend,
                  icon: Icon(
                    user.suspended
                        ? Icons.lock_open_outlined
                        : Icons.block_outlined,
                    size: 18,
                  ),
                  label: Text(user.suspended ? 'Restore' : 'Suspend'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: user.suspended ? kGreen700 : kAmber700,
                    side: BorderSide(
                      color: user.suspended ? kGreen200 : kAmber200,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: isSelf ? null : onDelete,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete user'),
              style: TextButton.styleFrom(
                foregroundColor: kRed600,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool copyable;
  const _DetailRow(
    this.icon,
    this.label,
    this.value, {
    this.copyable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: kSlate400),
          const SizedBox(width: 12),
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: kSlate500,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                color: kSlate800,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (copyable)
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 1),
                    content: Text('Copied'),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(Icons.copy, size: 14, color: kSlate400),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Create / Edit form sheet ─────────────────────────────────────────────────

class _UserFormSheet extends StatefulWidget {
  final _UserRow? existing;
  const _UserFormSheet({this.existing});

  @override
  State<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends State<_UserFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  final _password = TextEditingController();

  late String _role;
  late String _nationality;
  late String _diet;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;
  bool get _isTraveler => _role == 'traveler';

  static const _roles = ['traveler', 'business_owner', 'admin'];
  static const _diets = ['None', 'Halal', 'Vegan', 'Vegetarian'];
  static const _nationalities = [
    'Malaysian',
    'Indonesian',
    'Singaporean',
    'Thai',
    'Chinese',
    'Indian',
    'British',
    'American',
    'Australian',
    'Japanese',
    'Korean',
    'Filipino',
    'Vietnamese',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _role = e?.role ?? 'traveler';
    _nationality = (e?.nationality != null && _nationalities.contains(e!.nationality))
        ? e.nationality!
        : 'Malaysian';
    _diet = (e?.dietaryPreference != null && _diets.contains(e!.dietaryPreference))
        ? e.dietaryPreference!
        : 'None';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final auth = context.read<AuthService>();
    try {
      if (_isEdit) {
        await auth.adminUpdateUser(
          widget.existing!.uid,
          name: _name.text.trim(),
          role: _role,
          nationality: _isTraveler ? _nationality : null,
          dietaryPreference: _isTraveler ? _diet : null,
        );
      } else {
        await auth.adminCreateUser(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          role: _role,
          nationality: _isTraveler ? _nationality : null,
          dietaryPreference: _isTraveler ? _diet : null,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: kRed600,
            content: Text(authErrorMessage(e)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit user' : 'New user',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: kSlate800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _isEdit
                  ? 'Update profile details and role.'
                  : 'Create an account and assign a role.',
              style: const TextStyle(fontSize: 13, color: kSlate500),
            ),
            const SizedBox(height: 20),

            _label('Full name'),
            _field(
              controller: _name,
              hint: 'e.g. Aisyah Rahman',
              icon: Icons.person_outline,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 14),

            _label('Email'),
            _field(
              controller: _email,
              hint: 'name@example.com',
              icon: Icons.email_outlined,
              enabled: !_isEdit,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (_isEdit) return null;
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'Email is required';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
            if (_isEdit)
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Email cannot be changed after creation.',
                  style: TextStyle(fontSize: 11, color: kSlate400),
                ),
              ),

            if (!_isEdit) ...[
              const SizedBox(height: 14),
              _label('Temporary password'),
              _field(
                controller: _password,
                hint: 'At least 6 characters',
                icon: Icons.lock_outline,
                obscure: true,
                validator: (v) => (v == null || v.length < 6)
                    ? 'Use at least 6 characters'
                    : null,
              ),
            ],
            const SizedBox(height: 14),

            _label('Role'),
            _RolePicker(
              value: _role,
              onChanged: (r) => setState(() => _role = r),
              roles: _roles,
            ),

            // Traveler-only preferences
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: _isTraveler
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('Nationality'),
                                  _dropdown(
                                    value: _nationality,
                                    items: _nationalities,
                                    onChanged: (v) =>
                                        setState(() => _nationality = v!),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('Dietary'),
                                  _dropdown(
                                    value: _diet,
                                    items: _diets,
                                    onChanged: (v) =>
                                        setState(() => _diet = v!),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kSlate600,
                      side: const BorderSide(color: kSlate200),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1B6CA8),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEdit ? 'Save changes' : 'Create user'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: kSlate500,
          ),
        ),
      );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool enabled = true,
    bool obscure = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: kSlate800),
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: const TextStyle(color: kSlate400),
        prefixIcon: Icon(icon, size: 19, color: kSlate400),
        filled: true,
        fillColor: enabled ? kSlate50 : kSlate100,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kSlate200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kSlate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF1B6CA8), width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kSlate200),
        ),
      ),
    );
  }

  Widget _dropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14, color: kSlate800),
      items: items
          .map((i) => DropdownMenuItem(value: i, child: Text(i)))
          .toList(),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: kSlate50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kSlate200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kSlate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF1B6CA8), width: 1.5),
        ),
      ),
    );
  }
}

class _RolePicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final List<String> roles;
  const _RolePicker({
    required this.value,
    required this.onChanged,
    required this.roles,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: roles.map((r) {
        final meta = _roleMeta(r);
        final active = r == value;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(r),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: EdgeInsets.only(right: r == roles.last ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: active ? meta.bg : kSlate50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: active ? meta.fg.withValues(alpha: 0.5) : kSlate200,
                  width: active ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    meta.icon,
                    size: 20,
                    color: active ? meta.fg : kSlate400,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meta.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? meta.fg : kSlate500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Shared sheet shell ───────────────────────────────────────────────────────

class _SheetShell extends StatelessWidget {
  final Widget child;
  const _SheetShell({required this.child});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: kSlate200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty / error states ─────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final bool filtered;
  const _EmptyState({required this.filtered});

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
              decoration: const BoxDecoration(
                color: kSlate100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                filtered ? Icons.search_off : Icons.group_off_outlined,
                size: 36,
                color: kSlate400,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              filtered ? 'No matching users' : 'No users yet',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kSlate700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              filtered
                  ? 'Try a different search or filter.'
                  : 'Tap “New user” to create the first account.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: kSlate500),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 40, color: kSlate400),
            const SizedBox(height: 12),
            const Text(
              'Could not load users',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kSlate700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: kSlate500),
            ),
          ],
        ),
      ),
    );
  }
}
