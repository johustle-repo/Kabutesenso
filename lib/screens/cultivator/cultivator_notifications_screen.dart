import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../widgets/cultivator_drawer.dart';

class CultivatorNotificationsScreen extends StatefulWidget {
  const CultivatorNotificationsScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<CultivatorNotificationsScreen> createState() =>
      _CultivatorNotificationsScreenState();
}

class _CultivatorNotificationsScreenState
    extends State<CultivatorNotificationsScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> _markAllAsRead() async {
    final batch = _firestore.batch();

    final snap =
    await _firestore.collection('notification_database').get();

    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final seen = (data['seen'] as bool?) ?? false;

      if (!seen) {
        batch.update(doc.reference, {'seen': true});
      }
    }

    await batch.commit();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'critical':
        return Colors.red.shade700;
      case 'warning':
        return Colors.orange.shade700;
      case 'normal':
      default:
        return Colors.green.shade700;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'critical':
        return Icons.error_outline;
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'normal':
      default:
        return Icons.check_circle_outline;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser; // for future per-user filters if needed

    return Scaffold(
      backgroundColor: CultivatorNotificationsScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: CultivatorNotificationsScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            icon: const Icon(Icons.mark_email_read_outlined),
            onPressed: _markAllAsRead,
          ),
        ],
      ),
      drawer: const CultivatorDrawer(),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('notification_database')
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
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
                  'No notifications yet.\nYour KabuteSenso environment is quiet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final now = DateTime.now();

            // Split into groups: today, yesterday, recently
            final List<QueryDocumentSnapshot> today = [];
            final List<QueryDocumentSnapshot> yesterday = [];
            final List<QueryDocumentSnapshot> recent = [];

            for (final doc in docs) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              final ts = data['timestamp'];
              DateTime? dt;
              if (ts is Timestamp) dt = ts.toDate();

              if (dt == null) {
                recent.add(doc);
              } else if (_isSameDay(dt, now)) {
                today.add(doc);
              } else if (_isSameDay(
                  dt, now.subtract(const Duration(days: 1)))) {
                yesterday.add(doc);
              } else {
                recent.add(doc);
              }
            }

            final QueryDocumentSnapshot? latestDoc =
            docs.isNotEmpty ? docs.first : null;
            final latestId = latestDoc?.id;

            final children = <Widget>[];

            // Latest notification highlight
            if (latestDoc != null) {
              children.add(const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'Latest notification',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ));
              children.add(
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: _buildNotificationCard(latestDoc,
                      isHighlighted: true),
                ),
              );
              children.add(const SizedBox(height: 12));
            }

            // Helper to add a section
            void addSection(String title, List<QueryDocumentSnapshot> list) {
              // skip if empty OR only contains the latest doc
              final filtered =
              list.where((d) => d.id != latestId).toList(growable: false);
              if (filtered.isEmpty) return;

              children.add(
                Padding(
                  padding:
                  const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );

              for (final doc in filtered) {
                children.add(
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: _buildNotificationCard(doc),
                  ),
                );
              }

              children.add(const SizedBox(height: 8));
            }

            addSection('Today', today);
            addSection('Yesterday', yesterday);
            addSection('Recently', recent);

            return ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: children,
            );
          },
        ),
      ),
    );
  }

  // ----- Card builder -----

  Widget _buildNotificationCard(
      QueryDocumentSnapshot doc, {
        bool isHighlighted = false,
      }) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final message = data['message']?.toString() ?? 'No details provided.';
    final status = data['status']?.toString() ?? 'Normal';
    final seen = (data['seen'] as bool?) ?? false;

    final temp = (data['temperature'] as num?)?.toDouble();
    final hum = (data['humidity'] as num?)?.toDouble();
    final moist = (data['moisture'] as num?)?.toDouble();
    final co2 = (data['carbon_level'] as num?)?.toDouble();

    final latestDataTs = data['latest_data_timestamp']?.toString() ?? '';

    final ts = data['timestamp'];
    DateTime? timestamp;
    if (ts is Timestamp) {
      timestamp = ts.toDate();
    }

    final color = _statusColor(status);
    final icon = _statusIcon(status);

    return Card(
      color: isHighlighted
          ? Colors.white
          : CultivatorNotificationsScreen.cardGreen,
      elevation: isHighlighted ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          if (!seen) {
            await doc.reference.update({'seen': true});
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'KabuteSenso Alert',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: isHighlighted
                                  ? Colors.black87
                                  : Colors.black87,
                            ),
                          ),
                        ),
                        if (!seen)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'NEW',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Sensor snapshot line
                    if (temp != null ||
                        hum != null ||
                        moist != null ||
                        co2 != null)
                      Text(
                        'Snapshot — '
                            '${temp != null ? 'Temp: ${temp.toStringAsFixed(1)}°C  ' : ''}'
                            '${hum != null ? 'Humidity: ${hum.toStringAsFixed(0)}%  ' : ''}'
                            '${moist != null ? 'Moisture: ${moist.toString()}  ' : ''}'
                            '${co2 != null ? 'CO₂: ${co2.toStringAsFixed(2)}' : ''}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),

                    if (latestDataTs.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Sensor timestamp: $latestDataTs',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            status[0].toUpperCase() + status.substring(1),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (timestamp != null)
                          Text(
                            _formatTimestamp(timestamp),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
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

  String _formatTimestamp(DateTime dt) {
    final date = '${_monthShort(dt.month)} ${dt.day}, ${dt.year}';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$date • $hour:$minute $ampm';
  }

  String _monthShort(int m) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[m - 1];
  }
}
