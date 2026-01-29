import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../widgets/admin_drawer.dart';

class AdminManageUsersScreen extends StatefulWidget {
  const AdminManageUsersScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<AdminManageUsersScreen> createState() =>
      _AdminManageUsersScreenState();
}

class _AdminManageUsersScreenState extends State<AdminManageUsersScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String _search = '';

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Scaffold(
      backgroundColor: AdminManageUsersScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: AdminManageUsersScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'Manage Users',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const AdminDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search by name, email, or role...',
                  hintStyle:
                  const TextStyle(color: Colors.white70, fontSize: 13),
                  prefixIcon:
                  const Icon(Icons.search, color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.08),
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    _search = val.trim().toLowerCase();
                  });
                },
              ),
            ),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestore
                    .collection('users')
                    .orderBy('email')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Failed to load users.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  // Filter by search
                  final filtered = docs.where((doc) {
                    final data = doc.data();
                    final dn = (data['displayName'] ?? '')
                        .toString()
                        .toLowerCase();
                    final email =
                    (data['email'] ?? '').toString().toLowerCase();
                    final role =
                    (data['role'] ?? '').toString().toLowerCase();

                    if (_search.isEmpty) return true;

                    final combined = '$dn $email $role';
                    return combined.contains(_search);
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text(
                        'No users found.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding:
                    const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final doc = filtered[index];
                      final data = doc.data();

                      final uid = doc.id;
                      final displayName = (data['displayName'] ??
                          'Unnamed User')
                          .toString();
                      final email =
                      (data['email'] ?? '').toString();
                      final role = (data['role'] ?? 'cultivator')
                          .toString()
                          .toLowerCase();
                      final createdAt = data['createdAt'];

                      final isActive =
                          (data['isActive'] as bool?) ?? true;
                      final isLocked =
                          (data['isLocked'] as bool?) ?? false;

                      String createdText = '';
                      if (createdAt is Timestamp) {
                        final dt = createdAt.toDate();
                        createdText =
                        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                      }

                      final isSelf = currentUser != null &&
                          currentUser.uid == uid;

                      return Card(
                        color: AdminManageUsersScreen.cardGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        margin:
                        const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              // Avatar / Initial
                              CircleAvatar(
                                radius: 22,
                                backgroundColor:
                                AdminManageUsersScreen.bgGreen
                                    .withOpacity(0.15),
                                child: Text(
                                  displayName.isNotEmpty
                                      ? displayName[0]
                                      .toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AdminManageUsersScreen
                                        .bgGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            displayName,
                                            maxLines: 2,
                                            overflow: TextOverflow
                                                .ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight:
                                              FontWeight.w700,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _RoleChip(role: role),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if (createdText.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Joined: $createdText',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),

                                    // Status chips (active / locked)
                                    Row(
                                      children: [
                                        _StatusChip(
                                          isActive: isActive,
                                        ),
                                        const SizedBox(width: 6),
                                        _LockChip(
                                          isLocked: isLocked,
                                        ),
                                      ],
                                    ),

                                    if (isSelf) ...[
                                      const SizedBox(height: 6),
                                      const Text(
                                        'This is your account.',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.redAccent,
                                          fontStyle:
                                          FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              // Actions
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  _handleAction(
                                    context: context,
                                    userId: uid,
                                    email: email,
                                    currentRole: role,
                                    isSelf: isSelf,
                                    isActive: isActive,
                                    isLocked: isLocked,
                                    action: value,
                                  );
                                },
                                itemBuilder: (ctx) => [
                                  const PopupMenuItem(
                                    value: 'set_admin',
                                    child: Text('Set as Admin'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'set_cultivator',
                                    child:
                                    Text('Set as Cultivator'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'set_buyer',
                                    child: Text('Set as Buyer'),
                                  ),
                                  const PopupMenuDivider(),
                                  PopupMenuItem(
                                    value: isActive
                                        ? 'deactivate'
                                        : 'activate',
                                    child: Text(isActive
                                        ? 'Deactivate Account'
                                        : 'Activate Account'),
                                  ),
                                  PopupMenuItem(
                                    value: isLocked
                                        ? 'unlock'
                                        : 'lock',
                                    child: Text(isLocked
                                        ? 'Unlock Account'
                                        : 'Lock Account'),
                                  ),
                                  const PopupMenuDivider(),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete User Profile',
                                      style: TextStyle(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                                child: const Padding(
                                  padding:
                                  EdgeInsets.only(left: 4),
                                  child: Icon(Icons.more_vert,
                                      size: 20),
                                ),
                              ),
                            ],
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
      ),
    );
  }

  Future<void> _handleAction({
    required BuildContext context,
    required String userId,
    required String email,
    required String currentRole,
    required bool isSelf,
    required bool isActive,
    required bool isLocked,
    required String action,
  }) async {
    // ----- ROLE CHANGES -----
    if (action == 'set_admin' ||
        action == 'set_cultivator' ||
        action == 'set_buyer') {
      String newRole;
      if (action == 'set_admin') {
        newRole = 'admin';
      } else if (action == 'set_cultivator') {
        newRole = 'cultivator';
      } else {
        newRole = 'buyer';
      }

      if (isSelf && newRole != currentRole) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Change your own role?'),
            content: Text(
              'You are about to change your own role to "$newRole". '
                  'Make sure this will not lock you out of admin access.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Proceed'),
              ),
            ],
          ),
        );
        if (proceed != true) return;
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .update({'role': newRole});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
          Text('Role for $email updated to $newRole.'),
        ),
      );
      return;
    }

    // ----- ACTIVATE / DEACTIVATE -----
    if (action == 'deactivate' || action == 'activate') {
      final bool newActive = action == 'activate';

      if (isSelf && !newActive) {
        // Prevent admin from deactivating self without warning
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Deactivate your own account?'),
            content: const Text(
              'You are about to deactivate your own account. '
                  'You may not be able to log in again if there is no other admin.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Proceed'),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .update({'isActive': newActive});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newActive
                ? 'Account for $email activated.'
                : 'Account for $email deactivated.',
          ),
        ),
      );
      return;
    }

    // ----- LOCK / UNLOCK -----
    if (action == 'lock' || action == 'unlock') {
      final bool newLocked = action == 'lock';

      if (isSelf && newLocked) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Lock your own account?'),
            content: const Text(
              'You are about to lock your own account. '
                  'You may not be able to access the system if lock is enforced.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Proceed'),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .update({'isLocked': newLocked});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newLocked
                ? 'Account for $email locked.'
                : 'Account for $email unlocked.',
          ),
        ),
      );
      return;
    }

    // ----- DELETE PROFILE (FIRESTORE DOC ONLY) -----
    if (action == 'delete') {
      if (isSelf) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
            Text('You cannot delete your own admin record here.'),
          ),
        );
        return;
      }

      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete user profile?'),
          content: Text(
            'This will delete the user profile for $email from Firestore. '
                'This does NOT delete the Firebase Auth account. '
                'Proceed?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      await _firestore.collection('users').doc(userId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('User profile for $email deleted.'),
        ),
      );
      return;
    }
  }
}

// ---------------------------------------------------------------------------
// ROLE CHIP
// ---------------------------------------------------------------------------

class _RoleChip extends StatelessWidget {
  final String role;

  const _RoleChip({required this.role});

  Color get _bgColor {
    switch (role) {
      case 'admin':
        return Colors.deepPurple.shade100;
      case 'buyer':
        return Colors.blue.shade100;
      case 'cultivator':
      default:
        return Colors.green.shade100;
    }
  }

  Color get _fgColor {
    switch (role) {
      case 'admin':
        return Colors.deepPurple.shade800;
      case 'buyer':
        return Colors.blue.shade800;
      case 'cultivator':
      default:
        return Colors.green.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        role[0].toUpperCase() + role.substring(1),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _fgColor,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// STATUS CHIP (ACTIVE / INACTIVE)
// ---------------------------------------------------------------------------

class _StatusChip extends StatelessWidget {
  final bool isActive;

  const _StatusChip({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final bg = isActive
        ? Colors.green.shade100
        : Colors.grey.shade300;
    final fg = isActive
        ? Colors.green.shade800
        : Colors.grey.shade800;
    final label = isActive ? 'Active' : 'Deactivated';

    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// LOCK CHIP (LOCKED / UNLOCKED)
// ---------------------------------------------------------------------------

class _LockChip extends StatelessWidget {
  final bool isLocked;

  const _LockChip({required this.isLocked});

  @override
  Widget build(BuildContext context) {
    final bg = isLocked
        ? Colors.red.shade100
        : Colors.blueGrey.shade100;
    final fg = isLocked
        ? Colors.red.shade800
        : Colors.blueGrey.shade800;
    final label = isLocked ? 'Locked' : 'Unlocked';

    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}
