import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../widgets/admin_drawer.dart';

class AdminManageProductsScreen extends StatefulWidget {
  const AdminManageProductsScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<AdminManageProductsScreen> createState() =>
      _AdminManageProductsScreenState();
}

class _AdminManageProductsScreenState
    extends State<AdminManageProductsScreen> {
  final _firestore = FirebaseFirestore.instance;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminManageProductsScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: AdminManageProductsScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'Manage Products',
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
                  hintText: 'Search by name, owner email, or category...',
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
                    .collection('marketplace_products')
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
                        'Failed to load products.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  // filter
                  final filtered = docs.where((doc) {
                    final data = doc.data();
                    final name =
                    (data['name'] ?? '').toString().toLowerCase();
                    final ownerEmail = (data['ownerEmail'] ?? '')
                        .toString()
                        .toLowerCase();
                    final category = (data['category'] ?? '')
                        .toString()
                        .toLowerCase();

                    if (_search.isEmpty) return true;

                    final combined = '$name $ownerEmail $category';
                    return combined.contains(_search);
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text(
                        'No products found.',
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

                      final productId = doc.id;
                      final name =
                      (data['name'] ?? 'Unnamed product').toString();
                      final desc =
                      (data['description'] ?? '').toString();
                      final price =
                          (data['price'] as num?)?.toDouble() ?? 0;
                      final stock =
                          (data['stock'] as num?)?.toInt() ?? 0;
                      final unit =
                      (data['unit'] ?? 'pcs').toString();
                      final category =
                      (data['category'] ?? 'Uncategorized')
                          .toString();
                      final ownerEmail =
                      (data['ownerEmail'] ?? '').toString();
                      final isActive =
                          (data['isActive'] as bool?) ?? true;
                      final imageUrl =
                      data['imageUrl']?.toString();

                      final createdAt = data['createdAt'];
                      String createdText = '';
                      if (createdAt is Timestamp) {
                        final dt = createdAt.toDate();
                        createdText =
                        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                      }

                      return Card(
                        color: AdminManageProductsScreen.cardGreen,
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
                              // IMAGE
                              ClipRRect(
                                borderRadius:
                                BorderRadius.circular(12),
                                child: imageUrl == null
                                    ? Container(
                                  width: 64,
                                  height: 64,
                                  color: Colors.white,
                                  child: const Icon(
                                    Icons.image_outlined,
                                    color: Colors.grey,
                                  ),
                                )
                                    : Image.network(
                                  imageUrl,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),

                              // DETAILS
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
                                            name,
                                            maxLines: 2,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight:
                                              FontWeight.w700,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _StatusChip(
                                          isActive: isActive,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      desc,
                                      maxLines: 2,
                                      overflow:
                                      TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Category: $category',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Price: ₱${price.toStringAsFixed(2)} / $unit • Stock: $stock $unit',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    if (ownerEmail.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Owner: $ownerEmail',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                    if (createdText.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Posted: $createdText',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              // ACTIONS
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  _handleAction(
                                    context: context,
                                    productId: productId,
                                    productName: name,
                                    isActive: isActive,
                                    action: value,
                                  );
                                },
                                itemBuilder: (ctx) => [
                                  PopupMenuItem(
                                    value: isActive
                                        ? 'disable'
                                        : 'live',
                                    child: Text(
                                      isActive
                                          ? 'Hide from Marketplace'
                                          : 'Set as Live',
                                    ),
                                  ),
                                  const PopupMenuDivider(),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete Product',
                                      style: TextStyle(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                                child: const Padding(
                                  padding:
                                  EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.more_vert,
                                    size: 20,
                                  ),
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
    required String productId,
    required String productName,
    required bool isActive,
    required String action,
  }) async {
    // Live / Disable product
    if (action == 'disable' || action == 'live') {
      final bool newActive = action == 'live';

      await _firestore
          .collection('marketplace_products')
          .doc(productId)
          .update({'isActive': newActive});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newActive
                ? '"$productName" is now live in the marketplace.'
                : '"$productName" is now hidden from the marketplace.',
          ),
        ),
      );
      return;
    }

    // Delete product
    if (action == 'delete') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete product?'),
          content: Text(
            'This will permanently delete "$productName" from the marketplace. '
                'This action cannot be undone.',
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

      await _firestore
          .collection('marketplace_products')
          .doc(productId)
          .delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"$productName" has been deleted.'),
        ),
      );
      return;
    }
  }
}

// ---------------------------------------------------------------------------
// STATUS CHIP (LIVE / HIDDEN)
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
    final label = isActive ? 'Live' : 'Hidden';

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
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
