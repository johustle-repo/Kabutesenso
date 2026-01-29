import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../authentication/login.dart';
import '../authentication/verify-email.dart';

// Screens
import '../screens/admin/admin_home_screen.dart';
import '../screens/buyer/marketplace_home_screen.dart';
import '../screens/cultivator/cultivator-homescreen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  // KabuteSenso Green
  static const Color bgGreen = Color(0xFF004225);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        // ⏳ Checking Firebase Auth
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: bgGreen,
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        final user = authSnapshot.data;

        // ❌ No user logged in
        if (user == null) {
          return const LoginScreen();
        }

        // ❗ Email not verified
        if (!user.emailVerified) {
          return const VerifyEmailScreen();
        }

        // 🔍 Fetch the user role from Firestore
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: bgGreen,
                body: Center(
                    child: CircularProgressIndicator(color: Colors.white)),
              );
            }

            // ❌ HANDLE USER NOT FOUND
            if (roleSnapshot.hasError ||
                !roleSnapshot.hasData ||
                !roleSnapshot.data!.exists) {

              // 1. Trigger SnackBar & Sign Out after the build phase
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "User profile not found. Please contact support.",
                      style: TextStyle(color: Colors.white),
                    ),
                    backgroundColor: Colors.red,
                    duration: Duration(seconds: 3),
                  ),
                );

                // 2. Sign out (Redirects to LoginScreen via StreamBuilder)
                await FirebaseAuth.instance.signOut();
              });

              // 3. Show a temporary loading screen while redirecting
              return const Scaffold(
                backgroundColor: bgGreen,
                body: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );
            }

            final data = roleSnapshot.data!.data() as Map<String, dynamic>;
            final role =
            (data['role'] ?? 'cultivator').toString().toLowerCase();

            // 🧭 Role-based redirection
            switch (role) {
              case 'admin':
                return const AdminHomeScreen();

              case 'buyer':
                return const MarketplaceHomeScreen();

              case 'cultivator':
              default:
                return const CultivatorHomeScreen();
            }
          },
        );
      },
    );
  }
}