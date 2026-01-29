import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../routes/approutes.dart';
import '../../widgets/buyer_drawer.dart';

class BuyerCartScreen extends StatefulWidget {
  const BuyerCartScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);
  static const Color accentGreen = Color(0xFF00733B);

  @override
  State<BuyerCartScreen> createState() => _BuyerCartScreenState();
}

class _BuyerCartScreenState extends State<BuyerCartScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  bool _isCheckingOut = false;

  Future<void> _updateQuantity(
      String docId, int currentQty, int delta) async {
    final newQty = currentQty + delta;
    if (newQty <= 0) {
      await _firestore.collection('cart_items').doc(docId).delete();
    } else {
      await _firestore
          .collection('cart_items')
          .doc(docId)
          .update({'quantity': newQty});
    }
  }

  Future<void> _removeItem(String docId) async {
    await _firestore.collection('cart_items').doc(docId).delete();
  }

  Future<void> _clearCartForUser(String userId) async {
    final snap = await _firestore
        .collection('cart_items')
        .where('userId', isEqualTo: userId)
        .get();

    if (snap.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final d in snap.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  Future<void> _confirmClearCart(String userId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear cart'),
        content: const Text(
          'Remove all items from your cart?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _clearCartForUser(userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart cleared.')),
      );
    }
  }

  /// --- CHECKOUT IMPLEMENTATION ---
  Future<void> _checkout() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (_isCheckingOut) return;
    setState(() => _isCheckingOut = true);

    try {
      final cartSnap = await _firestore
          .collection('cart_items')
          .where('userId', isEqualTo: user.uid)
          .get();

      if (cartSnap.docs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your cart is empty.'),
            ),
          );
        }
        return;
      }

      double totalAmount = 0;
      int totalItems = 0;

      final List<Map<String, dynamic>> items = [];

      for (final d in cartSnap.docs) {
        final data = d.data();

        final price =
            (data['price'] as num?)?.toDouble() ?? 0.0;
        final qty = (data['quantity'] as num?)?.toInt() ?? 0;
        final unit = (data['unit'] ?? 'pcs').toString();
        final name = (data['name'] ?? 'Item').toString();
        final imageUrl = data['imageUrl']?.toString();
        final productId = data['productId']?.toString();
        final sellerId = data['sellerId']?.toString();
        final sellerEmail = data['sellerEmail']?.toString();

        totalAmount += price * qty;
        totalItems += qty;

        items.add({
          'productId': productId,
          'name': name,
          'price': price,
          'quantity': qty,
          'unit': unit,
          'imageUrl': imageUrl,
          'sellerId': sellerId,
          'sellerEmail': sellerEmail,
        });
      }

      // Create order + update stock + clear cart in a batch
      final batch = _firestore.batch();
      final orderRef = _firestore.collection('orders').doc();

      batch.set(orderRef, {
        'buyerId': user.uid,
        'buyerEmail': user.email,
        'status': 'pending', // pending | confirmed | completed | cancelled
        'totalAmount': totalAmount,
        'itemCount': totalItems,
        'items': items,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Decrease stock for each product & delete cart items
      for (final d in cartSnap.docs) {
        final data = d.data();
        final productId = data['productId'];

        if (productId != null && productId is String && productId.isNotEmpty) {
          final productRef =
          _firestore.collection('marketplace_products').doc(productId);

          batch.update(productRef, {
            'stock': FieldValue.increment(
              -((data['quantity'] as num?)?.toInt() ?? 0),
            ),
          });
        }

        batch.delete(d.reference);
      }

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order placed successfully!'),
        ),
      );

      // Go to My Orders screen
      Navigator.pushNamed(context, AppRoutes.buyerOrders);
    } catch (e) {
      debugPrint('Checkout error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
            Text('Failed to checkout. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: BuyerCartScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: BuyerCartScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'My Cart',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Clear cart',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _confirmClearCart(user.uid),
            ),
        ],
      ),
      drawer: const BuyerDrawer(),
      body: SafeArea(
        child: user == null
            ? const Center(
          child: Text(
            'Please log in to view your cart.',
            style: TextStyle(color: Colors.white),
          ),
        )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('cart_items')
              .where('userId', isEqualTo: user.uid)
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
                  'Failed to load cart items.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  'Your cart is empty.\nAdd something from the marketplace!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            // Compute totals
            double totalAmount = 0;
            int totalItems = 0;

            for (final d in docs) {
              final data = d.data();
              final price =
                  (data['price'] as num?)?.toDouble() ?? 0.0;
              final qty =
                  (data['quantity'] as num?)?.toInt() ?? 0;
              totalAmount += price * qty;
              totalItems += qty;
            }

            return Column(
              children: [
                // Summary banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.10),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                  ),
                  child: Text(
                    '$totalItems item${totalItems == 1 ? '' : 's'} in cart',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                        16, 4, 16, 12),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();

                      final name =
                      (data['name'] ??
                          'Unnamed product')
                          .toString();
                      final price = (data['price']
                      as num?)
                          ?.toDouble() ??
                          0.0;
                      final quantity =
                          (data['quantity'] as num?)
                              ?.toInt() ??
                              0;
                      final unit =
                      (data['unit'] ?? 'pcs')
                          .toString();
                      final imageUrl =
                      data['imageUrl']?.toString();
                      final sellerEmail =
                      (data['sellerEmail'] ?? '')
                          .toString();

                      final subtotal = price * quantity;

                      return Card(
                        color: BuyerCartScreen.cardGreen,
                        elevation: 1.5,
                        shadowColor: Colors.black
                            .withOpacity(0.15),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(
                              18),
                        ),
                        margin:
                        const EdgeInsets.only(
                            bottom: 10),
                        child: Padding(
                          padding:
                          const EdgeInsets.all(
                              10),
                          child: Row(
                            crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                            children: [
                              // Image
                              Container(
                                width: 70,
                                height: 70,
                                decoration:
                                BoxDecoration(
                                  borderRadius:
                                  BorderRadius
                                      .circular(
                                      14),
                                  color:
                                  Colors.white,
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                  BorderRadius
                                      .circular(
                                      14),
                                  child: imageUrl ==
                                      null ||
                                      imageUrl
                                          .isEmpty
                                      ? const Icon(
                                    Icons
                                        .image_outlined,
                                    color: Colors
                                        .grey,
                                    size: 30,
                                  )
                                      : Image
                                      .network(
                                    imageUrl,
                                    fit: BoxFit
                                        .cover,
                                    errorBuilder: (_,
                                        __,
                                        ___) =>
                                    const Icon(
                                      Icons
                                          .broken_image_outlined,
                                      color: Colors
                                          .grey,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(
                                  width: 10),

                              // Info + controls
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                      children: [
                                        Expanded(
                                          child:
                                          Text(
                                            name,
                                            maxLines:
                                            2,
                                            overflow:
                                            TextOverflow
                                                .ellipsis,
                                            style:
                                            const TextStyle(
                                              fontSize:
                                              14,
                                              fontWeight:
                                              FontWeight.w700,
                                              color: Colors
                                                  .black87,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip:
                                          'Remove item',
                                          icon:
                                          const Icon(
                                            Icons
                                                .delete_outline,
                                            size:
                                            20,
                                            color: Colors
                                                .redAccent,
                                          ),
                                          onPressed: () =>
                                              _removeItem(
                                                  doc.id),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(
                                        height:
                                        2),
                                    Text(
                                      '₱${price.toStringAsFixed(2)} / $unit',
                                      style:
                                      const TextStyle(
                                        fontSize:
                                        12,
                                        fontWeight:
                                        FontWeight.w600,
                                        color: Colors
                                            .black87,
                                      ),
                                    ),
                                    const SizedBox(
                                        height:
                                        2),
                                    Text(
                                      'Seller: $sellerEmail',
                                      maxLines: 1,
                                      overflow:
                                      TextOverflow
                                          .ellipsis,
                                      style:
                                      const TextStyle(
                                        fontSize:
                                        10,
                                        color: Colors
                                            .black54,
                                      ),
                                    ),
                                    const SizedBox(
                                        height:
                                        8),

                                    // quantity row
                                    Row(
                                      children: [
                                        Container(
                                          decoration:
                                          BoxDecoration(
                                            color: Colors
                                                .white,
                                            borderRadius:
                                            BorderRadius.circular(
                                                999),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors
                                                    .black
                                                    .withOpacity(
                                                    0.04),
                                                blurRadius:
                                                4,
                                                offset:
                                                const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child:
                                          Row(
                                            mainAxisSize:
                                            MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                iconSize: 18,
                                                icon: const Icon(Icons.remove),
                                                onPressed: () => _updateQuantity(
                                                  doc.id,
                                                  quantity,
                                                  -1,
                                                ),
                                              ),
                                              Text(
                                                '$quantity',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                iconSize: 18,
                                                icon: const Icon(Icons.add),
                                                onPressed: () => _updateQuantity(
                                                  doc.id,
                                                  quantity,
                                                  1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(
                                            width:
                                            12),
                                        Text(
                                          'Subtotal: ₱${subtotal.toStringAsFixed(2)}',
                                          style:
                                          const TextStyle(
                                            fontSize:
                                            12,
                                            fontWeight:
                                            FontWeight.w600,
                                            color: Colors
                                                .black87,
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
                      );
                    },
                  ),
                ),

                // Total + checkout
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black
                        .withOpacity(0.10),
                    borderRadius:
                    const BorderRadius
                        .vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                color:
                                Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '₱${totalAmount.toStringAsFixed(2)}',
                              style:
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight:
                                FontWeight
                                    .w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton
                            .styleFrom(
                          backgroundColor:
                          BuyerCartScreen
                              .accentGreen,
                          foregroundColor:
                          Colors.white,
                          padding:
                          const EdgeInsets
                              .symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape:
                          RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius
                                .circular(
                                999),
                          ),
                        ),
                        onPressed: _isCheckingOut
                            ? null
                            : _checkout,
                        child: _isCheckingOut
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child:
                          CircularProgressIndicator(
                            strokeWidth: 2,
                            color:
                            Colors.white,
                          ),
                        )
                            : const Text(
                          'Checkout',
                          style:
                          TextStyle(
                            fontWeight:
                            FontWeight
                                .w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
