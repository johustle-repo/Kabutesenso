import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../routes/approutes.dart';

class CultivatorDrawer extends StatelessWidget {
  static const Color bgGreen = Color(0xFF004225);

  const CultivatorDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: Container(
        color: bgGreen,
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: bgGreen),
                currentAccountPicture: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: bgGreen, size: 32),
                ),
                accountName: const Text(
                  'Cultivator',
                  style: TextStyle(color: Colors.white),
                ),
                accountEmail: Text(
                  user?.email ?? '',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),

              // -------------------------
              // Drawer Navigation Items
              // -------------------------

              _drawerItem(
                context,
                icon: Icons.dashboard_outlined,
                label: 'Dashboard',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.cultivatorHome,
                  );
                },
              ),

              _drawerItem(
                context,
                icon: Icons.tune_outlined,
                label: 'Control',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.cultivatorControl);
                },
              ),

              _drawerItem(
                context,
                icon: Icons.storefront_outlined,
                label: 'Shop',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.cultivatorShop);
                },
              ),

              _drawerItem(
                context,
                icon: Icons.notifications_outlined,
                label: 'Notification',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.cultivatorNotifications);
                },
              ),


              _drawerItem(
                context,
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.cultivatorSettings);
                },
              ),


              const Spacer(),
              const Divider(color: Colors.white24, height: 1),

              // -------------------------
              // Logout
              // -------------------------
              _drawerItem(
                context,
                icon: Icons.logout,
                label: 'Logout',
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                          (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(
      BuildContext context, {
        required IconData icon,
        required String label,
        required VoidCallback onTap,
      }) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
      onTap: onTap,
    );
  }
}
