import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../routes/approutes.dart';

class BuyerDrawer extends StatelessWidget {
  const BuyerDrawer({super.key});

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
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: bgGreen),
                currentAccountPicture: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.person_outline,
                    color: bgGreen,
                    size: 30,
                  ),
                ),
                accountName: const Text(
                  'Marketplace Buyer',
                  style: TextStyle(color: Colors.white),
                ),
                accountEmail: Text(
                  user?.email ?? '',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),

              // HOME
              _item(
                context,
                icon: Icons.home_outlined,
                label: 'Home',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.marketplaceHome,
                  );
                },
              ),

              // MY CART
              _item(
                context,
                icon: Icons.shopping_cart_outlined,
                label: 'My Cart',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, AppRoutes.buyerCart);
                },
              ),

              // ORDERS
              _item(
                context,
                icon: Icons.receipt_long_outlined,
                label: 'Orders',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, AppRoutes.buyerOrders);
                },
              ),

              // NOTIFICATIONS
              _item(
                context,
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, AppRoutes.buyerNotifications);

                },
              ),

              // SETTINGS
              _item(
                context,
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, AppRoutes.buyerSettings);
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
