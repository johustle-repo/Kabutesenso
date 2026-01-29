import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../../widgets/cultivator_drawer.dart';

class CultivatorShopScreen extends StatefulWidget {
  const CultivatorShopScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<CultivatorShopScreen> createState() => _CultivatorShopScreenState();
}

class _CultivatorShopScreenState extends State<CultivatorShopScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  String _category = 'Fresh Harvest';
  String _unit = 'pcs';

  XFile? _pickedImage;
  bool _isSubmitting = false;

  // Cloudinary
  static const String _cloudName = 'dz9bqrjb8';
  static const String _uploadPreset = 'dz9bqrjb8';

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // IMAGE PICKER
  // ---------------------------------------------------------------------------
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _pickedImage = picked);
    }
  }

  // ---------------------------------------------------------------------------
  // CLOUDINARY UPLOAD
  // ---------------------------------------------------------------------------
  Future<String?> _uploadImageToCloudinary(File file) async {
    final url =
    Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

    final request = http.MultipartRequest('POST', url);
    request.fields['upload_preset'] = _uploadPreset;
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final body = await response.stream.bytesToString();
      final data = jsonDecode(body);
      return data['secure_url'];
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // DELETE PRODUCT
  // ---------------------------------------------------------------------------
  Future<void> _confirmDeleteProduct(String productId, String name) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product'),
        content: Text(
          'Are you sure you want to delete "$name" from your shop?',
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

    if (shouldDelete == true) {
      await _firestore
          .collection('marketplace_products')
          .doc(productId)
          .delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted.')),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // ADD PRODUCT BOTTOM SHEET
  // ---------------------------------------------------------------------------
  Future<void> _openAddProductSheet() async {
    setState(() {
      _name.clear();
      _description.clear();
      _price.clear();
      _stock.clear();
      _category = 'Fresh Harvest';
      _unit = 'pcs';
      _pickedImage = null;
      _isSubmitting = false;
    });

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final viewInsets = MediaQuery.of(ctx).viewInsets;
        return Padding(
          padding: EdgeInsets.only(bottom: viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: SizedBox(
                          width: 60,
                          child: Divider(thickness: 3),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Add Product',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // IMAGE PICKER UI
                      Row(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: _pickedImage == null
                                ? const Icon(
                              Icons.image_outlined,
                              color: Colors.grey,
                            )
                                : ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.file(
                                File(_pickedImage!.path),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextButton.icon(
                              icon: const Icon(Icons.upload_file),
                              label:
                              const Text('Select product image (required)'),
                              onPressed: _pickImage,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Product Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _description,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _price,
                              decoration: const InputDecoration(
                                labelText: 'Price (PHP)',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                  decimal: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _stock,
                              decoration: const InputDecoration(
                                labelText: 'Stock',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // -------------------------------------------------------
                      // FIX: Replaced original Row with Fixed Dropdowns
                      // -------------------------------------------------------
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _category,
                              isExpanded: true, // Forces text to stay in bounds
                              decoration: const InputDecoration(
                                labelText: 'Category',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 15),
                              ),
                              items: [
                                'Fresh Harvest',
                                'Fruiting Bags',
                                'Spawn / Culture',
                                'Value-Added Products',
                              ].map((String val) {
                                return DropdownMenuItem(
                                  value: val,
                                  child: Text(
                                    val,
                                    overflow: TextOverflow.ellipsis, // Prevents overflow
                                    maxLines: 1,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) =>
                                  setState(() => _category = val!),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _unit,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Unit',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 15),
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'pcs', child: Text('pcs')),
                                DropdownMenuItem(
                                    value: 'kg', child: Text('kg')),
                                DropdownMenuItem(
                                    value: 'g', child: Text('g')),
                                DropdownMenuItem(
                                    value: 'bundle', child: Text('bundle')),
                                DropdownMenuItem(
                                    value: 'sack', child: Text('sack')),
                                DropdownMenuItem(
                                    value: 'pack', child: Text('pack')),
                              ],
                              onChanged: (val) => setState(() => _unit = val!),
                            ),
                          ),
                        ],
                      ),
                      // -------------------------------------------------------
                      // END FIX
                      // -------------------------------------------------------

                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CultivatorShopScreen.bgGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () async {
                            setState(() => _isSubmitting = true);
                            await _submitProduct();
                            if (mounted) {
                              setState(() => _isSubmitting = false);
                            }
                          },
                          child: _isSubmitting
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                              : const Text(
                            'Post to Marketplace',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SUBMIT PRODUCT
  // ---------------------------------------------------------------------------
  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_pickedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a product image.')),
      );
      return;
    }

    final user = _auth.currentUser;
    if (user == null) return;

    final file = File(_pickedImage!.path);
    final imageUrl = await _uploadImageToCloudinary(file);

    if (imageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to upload image.')),
      );
      return;
    }

    final price = double.tryParse(_price.text.trim()) ?? 0;
    final stock = int.tryParse(_stock.text.trim()) ?? 0;

    await _firestore.collection('marketplace_products').add({
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'price': price,
      'stock': stock,
      'unit': _unit,
      'category': _category,
      'ownerId': user.uid,
      'ownerEmail': user.email ?? '',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'imageUrl': imageUrl,
    });

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product posted to marketplace.')),
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: CultivatorShopScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: CultivatorShopScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'Cultivator Shop',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const CultivatorDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.white.withOpacity(0.12),
        foregroundColor: Colors.white,
        onPressed: _openAddProductSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: SafeArea(
        child: user == null
            ? const Center(
          child: Text(
            'Please log in to manage your shop.',
            style: TextStyle(color: Colors.white),
          ),
        )
            : StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('marketplace_products')
              .where('ownerId', isEqualTo: user.uid)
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
                  'Failed to load your products.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  'No products yet.\nTap “Add Product” to post your first harvest.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data() as Map<String, dynamic>? ?? {};

                final name = data['name']?.toString() ?? 'Unnamed';
                final desc =
                    data['description']?.toString() ?? 'No description';
                final price = (data['price'] as num?)?.toDouble() ?? 0;
                final stock = (data['stock'] as num?)?.toInt() ?? 0;
                final category =
                    data['category']?.toString() ?? 'Uncategorized';
                final unit = data['unit']?.toString() ?? 'pcs';
                final imageUrl = data['imageUrl']?.toString();
                final isActive = (data['isActive'] as bool?) ?? true;

                return Card(
                  elevation: 2,
                  color: Colors.white.withOpacity(0.95),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          CultivatorShopScreen.cardGreen
                              .withOpacity(0.85),
                          CultivatorShopScreen.cardGreen
                              .withOpacity(0.65),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // -------------------------------------------------------------------
                        // PRODUCT IMAGE
                        // -------------------------------------------------------------------
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: imageUrl == null
                              ? Container(
                            width: 78,
                            height: 78,
                            color: Colors.white,
                            child: const Icon(Icons.image,
                                color: Colors.grey),
                          )
                              : Image.network(
                            imageUrl,
                            width: 78,
                            height: 78,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),

                        // -------------------------------------------------------------------
                        // PRODUCT DETAILS
                        // -------------------------------------------------------------------
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // NAME + MENU
                              Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black87,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),

                                  // MENU (3 DOTS)
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      icon: const Icon(Icons.more_vert,
                                          size: 22),
                                      items: [
                                        const DropdownMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            children: [
                                              Icon(Icons.edit, size: 18),
                                              SizedBox(width: 10),
                                              Text("Edit"),
                                            ],
                                          ),
                                        ),
                                        const DropdownMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            children: [
                                              Icon(Icons.delete_outline,
                                                  size: 18,
                                                  color: Colors.red),
                                              SizedBox(width: 10),
                                              Text("Delete"),
                                            ],
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: isActive
                                              ? 'disable'
                                              : 'live',
                                          child: Row(
                                            children: [
                                              Icon(
                                                isActive
                                                    ? Icons.visibility_off
                                                    : Icons.visibility,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(isActive
                                                  ? "Disable"
                                                  : "Live"),
                                            ],
                                          ),
                                        ),
                                      ],
                                      onChanged: (value) {
                                        if (value == 'edit') {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                              const SnackBar(
                                                  content: Text(
                                                      "Edit soon...")));
                                        }
                                        if (value == 'delete') {
                                          _confirmDeleteProduct(
                                              doc.id, name);
                                        }
                                        if (value == 'disable') {
                                          _firestore
                                              .collection(
                                              'marketplace_products')
                                              .doc(doc.id)
                                              .update({'isActive': false});
                                        }
                                        if (value == 'live') {
                                          _firestore
                                              .collection(
                                              'marketplace_products')
                                              .doc(doc.id)
                                              .update({'isActive': true});
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 4),

                              // DESCRIPTION
                              Text(
                                desc,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black87,
                                  height: 1.3,
                                ),
                              ),

                              const SizedBox(height: 6),

                              // CATEGORY
                              Text(
                                category,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),

                              const SizedBox(height: 6),

                              // PRICE + STOCK PILL
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade700,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  "₱${price.toStringAsFixed(2)} / $unit   •   Stock: $stock $unit",
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 10),

                              // STATUS CHIP
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? Colors.green.shade100
                                          : Colors.red.shade100,
                                      borderRadius:
                                      BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.circle,
                                          size: 10,
                                          color: isActive
                                              ? Colors.green.shade800
                                              : Colors.red.shade800,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isActive ? 'Live' : 'Disabled',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: isActive
                                                ? Colors.green.shade800
                                                : Colors.red.shade800,
                                          ),
                                        )
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            ],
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
    );
  }
}