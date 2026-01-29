import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../widgets/buyer_drawer.dart';

class BuyerOrdersScreen extends StatefulWidget {
  const BuyerOrdersScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);
  static const Color accentGreen = Color(0xFF00733B);

  @override
  State<BuyerOrdersScreen> createState() => _BuyerOrdersScreenState();
}

class _BuyerOrdersScreenState extends State<BuyerOrdersScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: BuyerOrdersScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: BuyerOrdersScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'My Orders',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const BuyerDrawer(),
      body: SafeArea(
        child: user == null
            ? const Center(
          child: Text(
            'Please log in to view your orders.',
            style: TextStyle(color: Colors.white),
          ),
        )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('orders')
              .where('buyerId', isEqualTo: user.uid)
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
                  'Failed to load your orders.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  'You have no orders yet.\nStart by adding items to your cart and checking out.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data();

                final totalAmount =
                    (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
                final status = (data['status'] ?? 'pending').toString();
                final createdAt = data['createdAt'];
                final timestamp =
                createdAt is Timestamp ? createdAt : null;
                final dateString = timestamp != null
                    ? _formatDateTime(timestamp.toDate())
                    : 'Unknown date';

                final items = (data['items'] as List<dynamic>?) ?? [];
                final itemCount = items.length;

                String firstItemName = 'Item';
                if (items.isNotEmpty &&
                    items.first is Map<String, dynamic>) {
                  final item = items.first as Map<String, dynamic>;
                  firstItemName = (item['name'] ?? 'Item').toString();
                }

                final orderId = doc.id;

                return Card(
                  color: BuyerOrdersScreen.cardGreen,
                  elevation: 1.5,
                  shadowColor: Colors.black.withOpacity(0.15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _showOrderDetails(orderId, data),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order #$orderId',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      dateString,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _statusChip(status),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            firstItemName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            itemCount > 1
                                ? '+ ${itemCount - 1} more item(s)'
                                : '1 item',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              Text(
                                '₱${totalAmount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  // --- Helpers ---

  String _formatDateTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';

    return '${_monthName(dt.month)} ${dt.day}, ${dt.year} • $hour12:$minute $ampm';
  }

  String _monthName(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    // clamp + toInt so index is always a valid int 0–11
    final idx = ((m - 1).clamp(0, 11)).toInt();
    return months[idx];
  }

  Widget _statusChip(String statusRaw) {
    final status = statusRaw.toLowerCase();
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'confirmed':
      case 'accepted':
        bg = const Color(0xFFE3F2FD);
        fg = const Color(0xFF1565C0);
        label = 'Confirmed';
        break;
      case 'completed':
      case 'delivered':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        label = 'Completed';
        break;
      case 'cancelled':
      case 'canceled':
        bg = const Color(0xFFFFEBEE);
        fg = const Color(0xFFC62828);
        label = 'Cancelled';
        break;
      case 'processing':  // Add this case for "processing"
        bg = const Color(0xFFE3F2FD);
        fg = const Color(0xFF2196F3);
        label = 'Processing';
        break;
      default:
        bg = const Color(0xFFFFF3E0);
        fg = const Color(0xFFEF6C00);
        label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  void _showOrderDetails(String orderId, Map<String, dynamic> data) {
    final items = (data['items'] as List<dynamic>?) ?? [];
    final totalAmount =
        (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final status = (data['status'] ?? 'pending').toString();
    final createdAt = data['createdAt'];
    final timestamp = createdAt is Timestamp ? createdAt : null;
    final dateString = timestamp != null
        ? _formatDateTime(timestamp.toDate())
        : 'Unknown date';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Order #$orderId',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _statusChip(status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateString,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Items',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final raw = items[index];
                          if (raw is! Map<String, dynamic>) {
                            return const SizedBox.shrink();
                          }
                          final name =
                          (raw['name'] ?? 'Item').toString();
                          final qty = (raw['quantity'] as num?)
                              ?.toInt() ??
                              0;
                          final unit = (raw['unit'] ?? 'pcs').toString();
                          final price =
                              (raw['price'] as num?)?.toDouble() ?? 0.0;
                          final lineTotal = price * qty;

                          return ListTile(
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 0),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '$qty $unit • ₱${price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 11,
                              ),
                            ),
                            trailing: Text(
                              '₱${lineTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '₱${totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
