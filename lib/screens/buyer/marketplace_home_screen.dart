import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../widgets/buyer_drawer.dart';

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);
  static const Color accentGreen = Color(0xFF00733B);

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String _search = '';
  String _category = 'All';

  final List<String> _categories = const [
    'All',
    'Fresh Harvest',
    'Fruiting Bags',
    'Spawn / Culture',
    'Value-Added Products',
  ];

  // ---------- CART LOGIC ----------

  Future<void> _addToCart({
    required String productId,
    required String name,
    required double price,
    required String unit,
    required String? imageUrl,
    required String ownerEmail,
    required String category,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to add items to your cart.')),
      );
      return;
    }

    final cartRef = _firestore.collection('cart_items');

    // Check if this product is already in the user's cart
    final existing = await cartRef
        .where('userId', isEqualTo: user.uid)
        .where('productId', isEqualTo: productId)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      final doc = existing.docs.first;
      final currentQty = (doc.data()['quantity'] as num?)?.toInt() ?? 1;
      await doc.reference.update({'quantity': currentQty + 1});
    } else {
      await cartRef.add({
        'userId': user.uid,
        'productId': productId,
        'name': name,
        'price': price,
        'quantity': 1,
        'unit': unit,
        'imageUrl': imageUrl,
        'sellerEmail': ownerEmail,
        'category': category,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name added to your cart.')),
    );
  }

  // ---------- PRODUCT DETAIL SHEET ----------

  void _showProductDetails({
    required String productId,
    required String name,
    required String description,
    required double price,
    required int stock,
    required String unit,
    required String category,
    required String ownerEmail,
    String? imageUrl,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _detailCategoryPill(category),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Large image
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: Colors.grey.shade200,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: imageUrl == null || imageUrl.isEmpty
                          ? const Icon(
                        Icons.image_outlined,
                        color: Colors.grey,
                        size: 48,
                      )
                          : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    '₱${price.toStringAsFixed(2)} / $unit',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Available stock: $stock $unit',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Seller: $ownerEmail',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 16),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description.isEmpty ? 'No description provided.' : description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                      height: 1.3,
                    ),
                  ),

                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: MarketplaceHomeScreen.bgGreen,
                            side: const BorderSide(
                              color: MarketplaceHomeScreen.bgGreen,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: () {
                            _addToCart(
                              productId: productId,
                              name: name,
                              price: price,
                              unit: unit,
                              imageUrl: imageUrl,
                              ownerEmail: ownerEmail,
                              category: category,
                            );
                          },
                          icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                          label: const Text(
                            'Add to cart',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MarketplaceHomeScreen.accentGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: () {
                            // For now, same as add-to-cart + message
                            _addToCart(
                              productId: productId,
                              name: name,
                              price: price,
                              unit: unit,
                              imageUrl: imageUrl,
                              ownerEmail: ownerEmail,
                              category: category,
                            );
                            if (Navigator.canPop(ctx)) {
                              Navigator.pop(ctx);
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Checkout flow not yet implemented. Item added to your cart.',
                                ),
                              ),
                            );
                          },
                          child: const Text(
                            'Buy now',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: MarketplaceHomeScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: MarketplaceHomeScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'KabuteSenso Marketplace',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const BuyerDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            if (user != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Hi, ${user.email ?? 'Kabute buyer'} 👋',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search mushrooms, fruiting bags, value-added...',
                  hintStyle: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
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

            // Category chips
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final selected = _category == cat;
                  return ChoiceChip(
                    showCheckmark: false,
                    label: Text(cat),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? MarketplaceHomeScreen.bgGreen
                          : Colors.green.shade300,
                    ),
                    selected: selected,
                    selectedColor: Colors.white,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    side: BorderSide(
                      color: selected
                          ? Colors.white
                          : Colors.white.withOpacity(0.20),
                      width: 1,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onSelected: (_) {
                      setState(() {
                        _category = cat;
                      });
                    },
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemCount: _categories.length,
              ),
            ),

            // Product grid (responsive)
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestore
                    .collection('marketplace_products')
                    .orderBy('createdAt', descending: true)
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
                        'Failed to load marketplace products.',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  final filtered = docs.where((doc) {
                    final data = doc.data();

                    final isActive = (data['isActive'] as bool?) ?? true;
                    final stock = (data['stock'] as num?)?.toInt() ?? 0;

                    if (!isActive || stock <= 0) return false;

                    final name =
                    (data['name'] ?? '').toString().toLowerCase();
                    final desc =
                    (data['description'] ?? '').toString().toLowerCase();
                    final category =
                    (data['category'] ?? '').toString().toLowerCase();

                    if (_category != 'All' &&
                        category != _category.toLowerCase()) {
                      return false;
                    }

                    if (_search.isEmpty) return true;

                    final combined = '$name $desc $category';
                    return combined.contains(_search);
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text(
                        'No products found.\nTry a different keyword or category.',
                        style: TextStyle(color: Colors.white70),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      int crossAxisCount = 2;
                      double mainExtent = 260;

                      if (width >= 1100) {
                        crossAxisCount = 4;
                        mainExtent = 260;
                      } else if (width >= 800) {
                        crossAxisCount = 3;
                        mainExtent = 260;
                      } else {
                        crossAxisCount = 2;
                      }

                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: mainExtent,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final doc = filtered[index];
                          final data = doc.data();

                          final productId = doc.id;
                          final name =
                          (data['name'] ?? 'Unnamed product').toString();
                          final desc = (data['description'] ?? '').toString();
                          final price =
                              (data['price'] as num?)?.toDouble() ?? 0.0;
                          final stock =
                              (data['stock'] as num?)?.toInt() ?? 0;
                          final unit = (data['unit'] ?? 'pcs').toString();
                          final category =
                          (data['category'] ?? 'Uncategorized').toString();
                          final imageUrl = data['imageUrl']?.toString();
                          final ownerEmail =
                          (data['ownerEmail'] ?? '').toString();

                          return _productTile(
                            productId: productId,
                            name: name,
                            description: desc,
                            price: price,
                            stock: stock,
                            unit: unit,
                            category: category,
                            imageUrl: imageUrl,
                            ownerEmail: ownerEmail,
                          );
                        },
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

  // --- Grid Tile ---

  Widget _productTile({
    required String productId,
    required String name,
    required String description,
    required double price,
    required int stock,
    required String unit,
    required String category,
    required String ownerEmail,
    String? imageUrl,
  }) {
    return Card(
      color: MarketplaceHomeScreen.cardGreen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          _showProductDetails(
            productId: productId,
            name: name,
            description: description,
            price: price,
            stock: stock,
            unit: unit,
            category: category,
            ownerEmail: ownerEmail,
            imageUrl: imageUrl,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              Container(
                height: 80,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: imageUrl == null || imageUrl.isEmpty
                      ? const Icon(
                    Icons.image_outlined,
                    color: Colors.grey,
                    size: 30,
                  )
                      : Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image_outlined,
                        color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),

              _categoryPill(category),
              const SizedBox(height: 4),

              Text(
                '₱${price.toStringAsFixed(2)} / $unit',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              Text(
                'Stock: $stock $unit',
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.black54,
                ),
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MarketplaceHomeScreen.accentGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () {
                    _addToCart(
                      productId: productId,
                      name: name,
                      price: price,
                      unit: unit,
                      imageUrl: imageUrl,
                      ownerEmail: ownerEmail,
                      category: category,
                    );
                  },
                  icon: const Icon(Icons.shopping_cart_outlined, size: 16),
                  label: const Text('Add to cart'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryPill(String category) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        category,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _detailCategoryPill(String category) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: MarketplaceHomeScreen.bgGreen.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        category,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: MarketplaceHomeScreen.bgGreen,
        ),
      ),
    );
  }
}
