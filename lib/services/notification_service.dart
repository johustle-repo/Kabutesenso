import 'package:cloud_firestore/cloud_firestore.dart';

/// Central service for sending system notifications to admins.
///
/// All notifications go to `notification_database` collection in Firestore.
/// Compatible with your AdminSystemNotificationsScreen.
class NotificationService {
  NotificationService._(); // prevent instantiation

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generic helper to write a system notification for admins.
  ///
  /// [severity] = normal | warning | critical
  /// [status]   = new | resolved | acknowledged | etc.
  static Future<void> createAdminNotification({
    required String title,
    required String message,
    String severity = 'normal',
    String status = 'new',
    String source = 'System',
    Map<String, dynamic>? extra,
  }) async {
    await _firestore.collection('notification_database').add({
      'title': title,
      'message': message,
      'severity': severity,
      'status': status,
      'source': source,
      'createdAt': FieldValue.serverTimestamp(),
      'extra': extra ?? {},
      // readBy.<uid> will be updated by admins when they read it
    });
  }

  /// Notification for when a new order is created.
  static Future<void> notifyNewOrder({
    required String orderId,
    required double totalAmount,
    required String buyerEmail,
    String? buyerName,
    String? sellerEmail,
  }) async {
    final shortId = orderId.length > 8 ? orderId.substring(0, 8) : orderId;

    final buffer = StringBuffer()
      ..write('Order #$shortId from $buyerEmail')
      ..write(' • Total: ₱${totalAmount.toStringAsFixed(2)}');
    if (sellerEmail != null && sellerEmail.isNotEmpty) {
      buffer.write(' • Seller: $sellerEmail');
    }

    await createAdminNotification(
      title: 'New order received',
      message: buffer.toString(),
      severity: 'warning', // important but not yet critical
      status: 'new',
      source: 'Orders',
      extra: {
        'orderId': orderId,
        'buyerEmail': buyerEmail,
        if (buyerName != null) 'buyerName': buyerName,
        if (sellerEmail != null) 'sellerEmail': sellerEmail,
        'totalAmount': totalAmount,
      },
    );
  }

  /// Notification for when a product goes at or below [threshold] stock.
  static Future<void> notifyLowStock({
    required String productId,
    required String productName,
    required int stock,
    required String ownerEmail,
    int threshold = 10,
  }) async {
    // Don’t spam if still above threshold.
    if (stock > threshold) return;

    await createAdminNotification(
      title: 'Low stock: $productName',
      message:
      '$productName is low on stock (remaining: $stock). Owner: $ownerEmail',
      severity: 'warning',
      status: 'new',
      source: 'Products',
      extra: {
        'productId': productId,
        'productName': productName,
        'stock': stock,
        'threshold': threshold,
        'ownerEmail': ownerEmail,
      },
    );
  }
}
