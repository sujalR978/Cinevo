import 'package:cinevo/core/theme/app_theme.dart';
import 'package:cinevo/features/admin/admin_homescreen.dart';
import 'package:cinevo/features/authentication/screens/login_screen.dart';
import 'package:cinevo/features/authentication/screens/splash_screen.dart';

import 'package:cinevo/features/super%20admin/super_admin_homescreen.dart';
import 'package:cinevo/features/user/user_homescreen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<Widget> _getInitialScreen() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final role = doc.data()?['role'] as String? ?? 'customer';

      switch (role) {
        case 'theatre_admin':
          return const AdminHomeScreen();
        case 'super_admin':
          return const SuperAdminHomeScreen();
        case 'guest':
          return const UserHomeScreen(isGuest: true);
        default:
          return const UserHomeScreen(isGuest: false);
      }
    } catch (_) {
      return const LoginScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: Builder(
        builder: (navContext) => SplashScreen(
          onFinished: () async {
            final nextScreen = await _getInitialScreen();
            if (!navContext.mounted) return;
            Navigator.of(navContext).pushReplacement(
              PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 300),
                pageBuilder: (_, __, ___) => nextScreen,
              ),
            );
          },
        ),
      ),
    );
  }
}
