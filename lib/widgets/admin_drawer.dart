import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../routes/approutes.dart';

class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key});

  static const Color bgGreen = Color(0xFF004225);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: Container(
        color: bgGreen,
        child: SafeArea(
          child: Column(
            children: [
              // HEADER
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: bgGreen),
                currentAccountPicture: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.admin_panel_settings,
                    color: bgGreen,
                    size: 32,
                  ),
                ),
                accountName: const Text(
                  'Administrator',
                  style: TextStyle(color: Colors.white),
                ),
                accountEmail: Text(
                  user?.email ?? '',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),

              // DASHBOARD
              _item(
                context,
                icon: Icons.dashboard_rounded,
                label: 'Dashboard',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminHome,
                  );
                },
              ),

              // MANAGE USERS
              _item(
                context,
                icon: Icons.people_outline,
                label: 'Manage Users',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminManageUsers,
                  );
                },
              ),

              // MANAGE PRODUCTS
              _item(
                context,
                icon: Icons.storefront_outlined,
                label: 'Manage Products',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminManageProducts,
                  );
                },
              ),

              // MANAGE ORDERS (placeholder – no route yet)
              _item(
                context,
                icon: Icons.receipt_long,
                label: 'Manage Orders',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminManageOrders,
                  );
                },
              ),


              // SYSTEM NOTIFICATIONS (placeholder)
              _item(
                context,
                icon: Icons.notifications_active_outlined,
                label: 'System Notifications',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminSystemNotifications,
                  );
                },
              ),


              const Spacer(),

              const Divider(color: Colors.white24, height: 1),

              // LOGOUT
              _item(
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

  ListTile _item(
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
