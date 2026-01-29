import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../routes/approutes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();

    // Simple delay then decide where to go
    Timer(const Duration(seconds: 2), _handleNavigation);
  }

  void _handleNavigation() {
    final user = _auth.currentUser;

    if (!mounted) return;

    if (user == null) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    } else if (!user.emailVerified) {
      Navigator.pushReplacementNamed(context, AppRoutes.verifyEmail);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.authGate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFF004225), // KabuteSenso green background
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset("images/logo3.png", height: 200,),
            const SizedBox(height: 8),
            Text(
              'Smart Mushroom Cultivation',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white70,  // Lighter color for the tagline
              ),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(
              color: Colors.white,  // White progress indicator to match the theme
            ),
          ],
        ),
      ),
    );
  }
}
