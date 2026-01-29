import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:kabutesenso_v2/routes/approutes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO: configure Firebase options (via flutterfire configure)
  await Firebase.initializeApp();

  runApp(const KabuteSensoApp());
}

class KabuteSensoApp extends StatelessWidget {
  const KabuteSensoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KabuteSenso',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      ),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
