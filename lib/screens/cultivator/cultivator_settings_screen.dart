import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../widgets/cultivator_drawer.dart';

class CultivatorSettingsScreen extends StatefulWidget {
  const CultivatorSettingsScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<CultivatorSettingsScreen> createState() =>
      _CultivatorSettingsScreenState();
}

class _CultivatorSettingsScreenState extends State<CultivatorSettingsScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? _userDoc;

  bool _isUploadingPhoto = false;

  // 🔹 Reuse Cloudinary for profile pictures
  static const String _cloudName = 'dz9bqrjb8';
  static const String _uploadPreset = 'dz9bqrjb8';

  @override
  void initState() {
    super.initState();
    final user = _auth.currentUser;
    if (user != null) {
      _userDoc = _firestore.collection('users').doc(user.uid);
      _ensureDefaultSettings(user);
    }
  }

  /// Create the user doc with default settings if it doesn't exist
  Future<void> _ensureDefaultSettings(User user) async {
    if (_userDoc == null) return;
    final snap = await _userDoc!.get();
    if (!snap.exists) {
      await _userDoc!.set({
        'email': user.email,
        'displayName': user.displayName ?? 'KabuteSenso Cultivator',
        'role': 'cultivator',
        'notifyCritical': true,
        'notifyWarning': true,
        'notifyNormal': false,
        'muteAtNight': false,
        'createdAt': FieldValue.serverTimestamp(),
        'photoUrl': user.photoURL, // might be null
      });
    }
  }

  Future<void> _updateSetting(String key, dynamic value) async {
    if (_userDoc == null) return;
    await _userDoc!.set({key: value}, SetOptions(merge: true));
  }

  Future<String?> _uploadImageToCloudinary(File file) async {
    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', url);
    request.fields['upload_preset'] = _uploadPreset;
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();

    if (response.statusCode == 200) {
      final body = await response.stream.bytesToString();
      final data = jsonDecode(body) as Map<String, dynamic>;
      return data['secure_url']?.toString();
    } else {
      debugPrint('Cloudinary upload failed: ${response.statusCode}');
      return null;
    }
  }

  Future<void> _changeProfilePhoto() async {
    final user = _auth.currentUser;
    if (user == null || _userDoc == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked == null) return;

      setState(() => _isUploadingPhoto = true);

      final file = File(picked.path);
      final url = await _uploadImageToCloudinary(file);

      if (url == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload profile picture.')),
        );
        return;
      }

      // Update Firestore profile
      await _userDoc!.set({'photoUrl': url}, SetOptions(merge: true));

      // Optionally update FirebaseAuth user profile
      await user.updatePhotoURL(url);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile picture updated.')));
    } catch (e) {
      debugPrint('Profile photo update error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error updating profile picture.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: CultivatorSettingsScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: CultivatorSettingsScreen.bgGreen,
        elevation: 0,
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const CultivatorDrawer(),
      body: SafeArea(
        child: user == null || _userDoc == null
            ? const Center(
                child: Text(
                  'Please log in to manage your settings.',
                  style: TextStyle(color: Colors.white),
                ),
              )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: _userDoc!.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Failed to load settings.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  final data = snapshot.data?.data() ?? {};

                  final displayName =
                      (data['displayName'] as String?) ??
                      'KabuteSenso Cultivator';
                  final email = (data['email'] as String?) ?? user.email ?? '';
                  final notifyCritical =
                      (data['notifyCritical'] as bool?) ?? true;
                  final notifyWarning =
                      (data['notifyWarning'] as bool?) ?? true;
                  final notifyNormal = (data['notifyNormal'] as bool?) ?? false;
                  final muteAtNight = (data['muteAtNight'] as bool?) ?? false;
                  final photoUrl = data['photoUrl'] as String?;

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    children: [
                      // --- Account card ---
                      Card(
                        color: CultivatorSettingsScreen.cardGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  GestureDetector(
                                    // borderRadius: BorderRadius.circular(999),
                                    onTap: _isUploadingPhoto
                                        ? null
                                        : _changeProfilePhoto,
                                    child: CircleAvatar(
                                      radius: 32,
                                      backgroundColor: Colors.white,
                                      backgroundImage: photoUrl != null
                                          ? NetworkImage(photoUrl)
                                          : null,
                                      child: photoUrl == null
                                          ? const Icon(
                                              Icons.person,
                                              color: CultivatorSettingsScreen
                                                  .bgGreen,
                                              size: 32,
                                            )
                                          : null,
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: CultivatorSettingsScreen.bgGreen,
                                        shape: BoxShape.circle,
                                      ),
                                      child: _isUploadingPhoto
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : GestureDetector(
                                              onTap: _changeProfilePhoto,
                                              child: const Icon(
                                                Icons.camera_alt,
                                                size: 14,
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'UID: ${user.uid}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit display name',
                                icon: const Icon(Icons.edit, size: 20),
                                onPressed: () => _editDisplayName(displayName),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text(
                        'Notifications',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Card(
                        color: CultivatorSettingsScreen.cardGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              title: const Text(
                                'Critical alerts',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              subtitle: const Text(
                                'Always notify when environment reaches critical thresholds.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              value: notifyCritical,
                              activeColor: CultivatorSettingsScreen.bgGreen,
                              onChanged: (v) =>
                                  _updateSetting('notifyCritical', v),
                            ),
                            const Divider(height: 0),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              title: const Text(
                                'Warning alerts',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              subtitle: const Text(
                                'Notify when values are outside ideal but not yet critical.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              value: notifyWarning,
                              activeColor: CultivatorSettingsScreen.bgGreen,
                              onChanged: (v) =>
                                  _updateSetting('notifyWarning', v),
                            ),
                            const Divider(height: 0),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              title: const Text(
                                'Normal status notifications',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              subtitle: const Text(
                                'Send updates when the grow room returns to normal.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              value: notifyNormal,
                              activeColor: CultivatorSettingsScreen.bgGreen,
                              onChanged: (v) =>
                                  _updateSetting('notifyNormal', v),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),
                      const Text(
                        'Quiet hours',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Card(
                        color: CultivatorSettingsScreen.cardGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          title: const Text(
                            'Mute alerts at night',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          subtitle: const Text(
                            'Silence non-critical alerts from 10:00 PM to 6:00 AM.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                          value: muteAtNight,
                          activeColor: CultivatorSettingsScreen.bgGreen,
                          onChanged: (v) => _updateSetting('muteAtNight', v),
                        ),
                      ),

                      const SizedBox(height: 24),
                      const Text(
                        'These settings control how KabuteSenso notifies you when your grow room crosses the thresholds you configured in the controller.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                          height: 1.4,
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Future<void> _editDisplayName(String currentName) async {
    final controller = TextEditingController(text: currentName);

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit display name'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null && result.isNotEmpty && _userDoc != null) {
      await _updateSetting('displayName', result);
    }
  }
}
