import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:kabutesenso_v2/widgets/admin_drawer.dart';

class AdminManageOrdersScreen extends StatefulWidget {
  const AdminManageOrdersScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<AdminManageOrdersScreen> createState() =>
      _AdminManageOrdersScreenState();
}

class _AdminManageOrdersScreenState extends State<AdminManageOrdersScreen> {
  final _firestore = FirebaseFirestore.instance;
  String _search = '';

  Future<void> _handleAction({
    required BuildContext context,
    required String orderId,
    required String currentStatus,
    required String action,
  }) async {
    final newStatus = action; // 'pending' | 'processing' | 'completed' | 'cancelled'

    if (newStatus == currentStatus) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order is already "$currentStatus".'),
        ),
      );
      return;
    }

    // Update the order status
    await _firestore
        .collection('orders')
        .doc(orderId)
        .update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Fetch order data to create a notification
    final orderSnapshot = await _firestore.collection('orders').doc(orderId).get();
    if (!orderSnapshot.exists) {
      return;
    }
    final orderData = orderSnapshot.data()!;
    final buyerId = orderData['buyerId']; // or buyerEmail
    final orderMessage = 'Your order #$orderId status has been updated to $newStatus.';

    // Create a notification for the buyer
    await _createBuyerNotification(buyerId, orderMessage, newStatus, orderId);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Order status updated to "$newStatus".'),
      ),
    );
  }

  // Create notification for the buyer
  Future<void> _createBuyerNotification(
      String buyerId, String message, String status, String orderId) async {
    final notification = {
      'userId': buyerId,
      'message': message,
      'status': status,
      'orderId': orderId,
      'severity': 'info',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('buyer_notifications').add(notification);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminManageOrdersScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: AdminManageOrdersScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'Manage Orders',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: AdminDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search by order ID, buyer, seller, or status...',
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
            // Orders List
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestore
                    .collection('orders')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Failed to load orders.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  final filtered = docs.where((doc) {
                    final data = doc.data();
                    final orderId = doc.id.toLowerCase();
                    final buyerEmail = (data['buyerEmail'] ?? '')
                        .toString()
                        .toLowerCase();
                    final sellerEmail =
                    (data['sellerEmail'] ?? data['ownerEmail'] ?? '')
                        .toString()
                        .toLowerCase();
                    final status = (data['status'] ?? '')
                        .toString()
                        .toLowerCase();

                    if (_search.isEmpty) return true;

                    final combined =
                        '$orderId $buyerEmail $sellerEmail $status';
                    return combined.contains(_search);
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text(
                        'No orders found.',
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

                      final orderId = doc.id;
                      final buyerEmail =
                      (data['buyerEmail'] ?? '').toString();
                      final buyerName =
                      (data['buyerName'] ?? '').toString();
                      final sellerEmail =
                      (data['sellerEmail'] ?? data['ownerEmail'] ?? ' ')
                          .toString();
                      final status =
                      (data['status'] ?? 'pending').toString();
                      final totalAmount =
                          (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
                      final items = data['items'];
                      final itemCount = (items is List) ? items.length : null;

                      final createdAt = data['createdAt'];
                      String createdText = '';
                      if (createdAt is Timestamp) {
                        final dt = createdAt.toDate();
                        createdText =
                        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}'
                            ' ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                      }

                      final shortId =
                      orderId.length > 8 ? orderId.substring(0, 8) : orderId;

                      return Card(
                        color: AdminManageOrdersScreen.cardGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        margin:
                        const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'Order #$shortId',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight:
                                                FontWeight.w700,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            _StatusChip(status: status),
                                          ],
                                        ),
                                        if (createdText.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            createdText,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (value) {
                                      _handleAction(
                                        context: context,
                                        orderId: orderId,
                                        currentStatus: status,
                                        action: value,
                                      );
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(
                                        value: 'pending',
                                        child: Text('Set as Pending'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'processing',
                                        child: Text('Set as Processing'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'completed',
                                        child: Text('Set as Completed'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'cancelled',
                                        child: Text('Set as Cancelled'),
                                      ),
                                    ],
                                    child: const Padding(
                                      padding: EdgeInsets.only(left: 4),
                                      child: Icon(Icons.more_vert, size: 20),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (buyerEmail.isNotEmpty || buyerName.isNotEmpty)
                                Text(
                                  buyerName.isNotEmpty
                                      ? 'Buyer: $buyerName <$buyerEmail>'
                                      : 'Buyer: $buyerEmail',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black87,
                                  ),
                                ),
                              if (sellerEmail.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Seller: $sellerEmail',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    'Total: ₱${totalAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  if (itemCount != null) ...[
                                    const SizedBox(width: 10),
                                    Text(
                                      '• $itemCount item${itemCount == 1 ? '' : 's'}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ],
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
}

// ---------------------------------------------------------------------------
// STATUS CHIP (PENDING / PROCESSING / COMPLETED / CANCELLED)
// ---------------------------------------------------------------------------

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  Color get _bgColor {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green.shade100;
      case 'processing':
        return Colors.orange.shade100;
      case 'cancelled':
        return Colors.red.shade100;
      case 'pending':
      default:
        return Colors.blueGrey.shade100;
    }
  }

  Color get _fgColor {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green.shade800;
      case 'processing':
        return Colors.orange.shade800;
      case 'cancelled':
        return Colors.red.shade800;
      case 'pending':
      default:
        return Colors.blueGrey.shade800;
    }
  }

  String get _label {
    final s = status.toLowerCase();
    if (s == 'completed') return 'Completed';
    if (s == 'processing') return 'Processing';
    if (s == 'cancelled') return 'Cancelled';
    if (s == 'pending') return 'Pending';
    return status;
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
        _label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _fgColor,
        ),
      ),
    );
  }
}
