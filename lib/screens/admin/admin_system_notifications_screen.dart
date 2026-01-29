import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../widgets/admin_drawer.dart';

class AdminSystemNotificationsScreen extends StatefulWidget {
  const AdminSystemNotificationsScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<AdminSystemNotificationsScreen> createState() =>
      _AdminSystemNotificationsScreenState();
}

class _AdminSystemNotificationsScreenState
    extends State<AdminSystemNotificationsScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String _search = '';
  bool _showOnlyUnread = false;

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Scaffold(
      backgroundColor: AdminSystemNotificationsScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: AdminSystemNotificationsScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'System Notifications',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: _showOnlyUnread ? 'Show all' : 'Show only unread',
            icon: Icon(
              _showOnlyUnread
                  ? Icons.markunread
                  : Icons.mark_email_unread_outlined,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _showOnlyUnread = !_showOnlyUnread;
              });
            },
          ),
          TextButton(
            onPressed: currentUser == null
                ? null
                : () => _markAllAsRead(currentUser),
            child: const Text(
              'Read all',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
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
                  hintText: 'Search by title, message, severity or source...',
                  hintStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                  prefixIcon:
                  const Icon(Icons.search, color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.08),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
              child: currentUser == null
                  ? const Center(
                child: Text(
                  'Please log in as admin to view notifications.',
                  style: TextStyle(color: Colors.white),
                ),
              )
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestore
                    .collection('notification_database')
                    .orderBy('createdAt', descending: true)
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
                        'Failed to load notifications.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No system notifications yet.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  final uid = currentUser.uid;

                  // Filter by search & unread toggle
                  final items = docs.where((doc) {
                    final data = doc.data();
                    final title =
                    (data['title'] ?? '').toString().toLowerCase();
                    final message =
                    (data['message'] ?? '').toString().toLowerCase();
                    final severity =
                    (data['severity'] ?? '').toString().toLowerCase();
                    final source =
                    (data['source'] ?? '').toString().toLowerCase();

                    final readBy =
                        (data['readBy'] as Map<String, dynamic>?) ?? {};
                    final isRead = (readBy[uid] as bool?) ?? false;

                    if (_showOnlyUnread && isRead) return false;

                    final combined =
                        '$title $message $severity $source ${doc.id.toLowerCase()}';
                    if (_search.isNotEmpty &&
                        !combined.contains(_search)) return false;

                    return true;
                  }).toList();

                  // Group into today / yesterday / earlier
                  final now = DateTime.now();
                  final today = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  final yesterday = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  final earlier = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

                  for (final doc in items) {
                    final data = doc.data();
                    final createdAt = data['createdAt'];
                    if (createdAt is! Timestamp) {
                      earlier.add(doc);
                      continue;
                    }

                    final dt = createdAt.toDate();
                    final difference =
                        DateTime(now.year, now.month, now.day)
                            .difference(DateTime(dt.year, dt.month, dt.day))
                            .inDays;

                    if (difference == 0) {
                      today.add(doc);
                    } else if (difference == 1) {
                      yesterday.add(doc);
                    } else {
                      earlier.add(doc);
                    }
                  }

                  return ListView(
                    padding:
                    const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      if (today.isNotEmpty)
                        const _SectionHeader(label: 'Today'),
                      ...today.map((doc) =>
                          _notificationCard(doc: doc, uid: uid)),
                      if (today.isNotEmpty) const SizedBox(height: 14),

                      if (yesterday.isNotEmpty)
                        const _SectionHeader(label: 'Yesterday'),
                      ...yesterday.map((doc) =>
                          _notificationCard(doc: doc, uid: uid)),
                      if (yesterday.isNotEmpty) const SizedBox(height: 14),

                      if (earlier.isNotEmpty)
                        const _SectionHeader(label: 'Earlier'),
                      ...earlier.map((doc) =>
                          _notificationCard(doc: doc, uid: uid)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Notification UI Card
  Widget _notificationCard({
    required QueryDocumentSnapshot<Map<String, dynamic>> doc,
    required String uid,
  }) {
    final data = doc.data();

    final title = (data['title'] ?? 'Untitled').toString();
    final message = (data['message'] ?? '').toString();
    final severity =
    (data['severity'] ?? 'normal').toString().toLowerCase();
    final status = (data['status'] ?? 'new').toString();
    final source = (data['source'] ?? 'System').toString();

    final createdAt = data['createdAt'];
    String timeLabel = '';
    if (createdAt is Timestamp) {
      final dt = createdAt.toDate();
      timeLabel =
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }

    final readBy =
        (data['readBy'] as Map<String, dynamic>?) ?? {};
    final isRead = (readBy[uid] as bool?) ?? false;

    return Card(
      color: AdminSystemNotificationsScreen.cardGreen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _toggleRead(doc.id, isRead, uid),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SeverityIcon(severity: severity),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty)
                          Text(
                            timeLabel,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _SeverityChip(severity: severity),
                        const SizedBox(width: 6),
                        _StatusChip(status: status),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            source,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black54,
                            ),
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Toggle read/unread per notification
  Future<void> _toggleRead(
      String id, bool current, String uid) async {
    await _firestore.collection('notification_database').doc(id).update({
      'readBy.$uid': !current,
    });
  }

  /// Mark ALL notifications as read
  Future<void> _markAllAsRead(User user) async {
    final snap =
    await _firestore.collection('notification_database').get();

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'readBy.${user.uid}': true});
    }
    await batch.commit();
  }
}

/// ===============================================================
/// UI Helpers
/// ===============================================================

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});
  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _SeverityIcon extends StatelessWidget {
  final String severity;
  const _SeverityIcon({required this.severity});
  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color bg;
    Color fg;

    switch (severity) {
      case 'critical':
        icon = Icons.error_outline;
        bg = Colors.red.shade100;
        fg = Colors.red.shade800;
        break;
      case 'warning':
        icon = Icons.warning_amber_outlined;
        bg = Colors.orange.shade100;
        fg = Colors.orange.shade800;
        break;
      default:
        icon = Icons.info_outline;
        bg = Colors.blue.shade100;
        fg = Colors.blue.shade800;
        break;
    }

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
      ),
      child: Icon(icon, color: fg, size: 20),
    );
  }
}

class _SeverityChip extends StatelessWidget {
  final String severity;
  const _SeverityChip({required this.severity});
  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;

    switch (severity) {
      case 'critical':
        bg = Colors.red.shade100;
        fg = Colors.red.shade800;
        label = 'Critical';
        break;
      case 'warning':
        bg = Colors.orange.shade100;
        fg = Colors.orange.shade800;
        label = 'Warning';
        break;
      default:
        bg = Colors.green.shade100;
        fg = Colors.green.shade800;
        label = 'Normal';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    Color bg;
    Color fg;
    String label;

    if (s == 'resolved') {
      bg = Colors.blueGrey.shade100;
      fg = Colors.blueGrey.shade800;
      label = 'Resolved';
    } else if (s == 'acknowledged') {
      bg = Colors.purple.shade100;
      fg = Colors.purple.shade800;
      label = 'Acknowledged';
    } else {
      bg = Colors.blue.shade100;
      fg = Colors.blue.shade800;
      label = 'New';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
