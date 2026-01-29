import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'notification_service.dart';

/// Represents a cart item used for order creation.
class CartItem {
  final String productId;
  final String productName;
  final String ownerId;
  final String ownerEmail;
  final int quantity;
  final double pricePerUnit;
  final String unit; // e.g. pcs, kg, pack

  CartItem({
    required this.productId,
    required this.productName,
    required this.ownerId,
    required this.ownerEmail,
    required this.quantity,
    required this.pricePerUnit,
    required this.unit,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'ownerId': ownerId,
      'ownerEmail': ownerEmail,
      'quantity': quantity,
      'pricePerUnit': pricePerUnit,
      'unit': unit,
      'subtotal': quantity * pricePerUnit,
    };
  }
}

/// Service for handling order placement + stock updates + notifications.
class OrdersService {
  OrdersService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Places an order for the currently logged-in user.
  ///
  /// - Creates a document in `orders`
  /// - Decreases stock for each product in `marketplace_products`
  /// - Notifies admin:
  ///   - New order
  ///   - Low stock per product (if below threshold)
  ///
  /// Throws [Exception] if user is null or something fails.
  static Future<void> placeOrder({
    required List<CartItem> items,
    String? shippingAddress,
    String? notes,
    int lowStockThreshold = 10,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be logged in to place an order.');
    }

    if (items.isEmpty) {
      throw Exception('Cart is empty.');
    }

    // Compute total amount
    final double totalAmount = items.fold(
      0.0,
          (prev, item) => prev + (item.pricePerUnit * item.quantity),
    );

    // Build order payload
    final orderData = <String, dynamic>{
      'buyerUid': user.uid,
      'buyerEmail': user.email ?? '',
      'buyerName': user.displayName ?? '',
      'items': items.map((i) => i.toMap()).toList(),
      'totalAmount': totalAmount,
      'status': 'pending', // pending | processing | completed | cancelled
      'createdAt': FieldValue.serverTimestamp(),
      'shippingAddress': shippingAddress ?? '',
      'notes': notes ?? '',
    };

    // Use a batch so that order creation & stock updates are consistent.
    final batch = _firestore.batch();

    // 1) Create order doc
    final orderRef = _firestore.collection('orders').doc();
    batch.set(orderRef, orderData);

    // 2) For each item, decrease stock
    final List<_StockUpdateTarget> stockTargets = [];

    for (final item in items) {
      final prodRef = _firestore
          .collection('marketplace_products')
          .doc(item.productId);

      stockTargets.add(
        _StockUpdateTarget(
          ref: prodRef,
          item: item,
        ),
      );
    }

    // First, fetch current stock for all items
    for (final target in stockTargets) {
      final snap = await target.ref.get();
      if (!snap.exists) continue;

      final data = snap.data() as Map<String, dynamic>;
      final currentStock = (data['stock'] as num?)?.toInt() ?? 0;
      int newStock = currentStock - target.item.quantity;
      if (newStock < 0) newStock = 0;

      target.newStock = newStock;

      // Update stock in batch
      batch.update(target.ref, {
        'stock': newStock,
      });
    }

    // Commit the batch
    await batch.commit();

    // 3) After batch commit, send notifications (non-blocking for the user UX)
    //    a) New order notification
    await NotificationService.notifyNewOrder(
      orderId: orderRef.id,
      totalAmount: totalAmount,
      buyerEmail: user.email ?? 'Unknown buyer',
      buyerName: user.displayName,
      // If your orders are single-seller, you can pass sellerEmail here.
      // For multi-seller, you might skip or handle differently.
      sellerEmail: items.length == 1 ? items.first.ownerEmail : null,
    );

    //    b) Low stock notifications for each product that went below threshold
    for (final target in stockTargets) {
      if (target.newStock == null) continue;
      await NotificationService.notifyLowStock(
        productId: target.item.productId,
        productName: target.item.productName,
        stock: target.newStock!,
        ownerEmail: target.item.ownerEmail,
        threshold: lowStockThreshold,
      );
    }
  }
}

class _StockUpdateTarget {
  final DocumentReference<Map<String, dynamic>> ref;
  final CartItem item;
  int? newStock;

  _StockUpdateTarget({
    required this.ref,
    required this.item,
  });
}
