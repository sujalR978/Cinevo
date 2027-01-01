import 'package:cinevo/core/theme/app_theme.dart';
import 'package:cinevo/features/admin/admin_homescreen.dart';
import 'package:cinevo/features/authentication/screens/login_screen.dart';
import 'package:cinevo/features/authentication/screens/pending_approval_screen.dart';
import 'package:cinevo/features/authentication/screens/splash_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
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

  bool _isApprovedStatus(String? status) {
    final normalized = (status ?? '').trim().toLowerCase();
    return normalized == 'active' || normalized == 'approved';
  }

  Future<Widget> _buildTheatreReviewScreen(
    User user,
    Map<String, dynamic> userData,
  ) async {
    final firestore = FirebaseFirestore.instance;
    final authService = AuthService();

    final appSnap = await firestore
        .collection('theatre_applications')
        .doc(user.uid)
        .get();
    final appData = appSnap.data() ?? <String, dynamic>{};

    String theatreName = (appData['theatreName'] ?? '').toString().trim();
    String location = (appData['location'] ?? appData['theatreAddress'] ?? '')
        .toString()
        .trim();

    if (theatreName.isEmpty || location.isEmpty) {
      final theatresSnap = await firestore
          .collection('theatre_applications')
          .doc(user.uid)
          .collection('theatres')
          .limit(1)
          .get();
      if (theatresSnap.docs.isNotEmpty) {
        final firstTheatre = theatresSnap.docs.first.data();
        if (theatreName.isEmpty) {
          theatreName = (firstTheatre['theatreName'] ?? '').toString().trim();
        }
        if (location.isEmpty) {
          location = (firstTheatre['theatreAddress'] ?? '').toString().trim();
        }
      }
    }

    final applicationId = (appData['applicationId'] ?? '').toString().trim();
    final applicantName =
        (appData['ownerName'] ?? userData['fullName'] ?? user.displayName ?? '')
            .toString()
            .trim();
    final currentStep = (appData['currentStep'] as num?)?.toInt() ?? 2;

    return ApplicationUnderReviewScreen(
      applicationId: applicationId.isEmpty ? user.uid : applicationId,
      theatreName: theatreName.isEmpty ? 'Partner Theatre' : theatreName,
      applicantName: applicantName.isEmpty ? 'Theatre Admin' : applicantName,
      location: location.isEmpty ? 'Pending location' : location,
      currentStep: currentStep,
      onRefreshStatus: () async {
        final latestUser = await firestore
            .collection('users')
            .doc(user.uid)
            .get();
        final latestApp = await authService.getTheatreApplication(user.uid);

        final isApproved =
            _isApprovedStatus(latestApp?['status'] as String?) ||
            _isApprovedStatus(latestUser.data()?['status'] as String?);

        if (isApproved) {
          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
            (route) => false,
          );
        }
      },
    );
  }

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

      final data = doc.data() ?? <String, dynamic>{};
      final role = (data['role'] as String? ?? 'customer').trim();

      switch (role) {
        case 'theatre_admin':
          final userStatus = data['status'] as String?;
          if (_isApprovedStatus(userStatus)) {
            final appSnap = await FirebaseFirestore.instance
                .collection('theatre_applications')
                .doc(user.uid)
                .get();
            final appStatus = appSnap.data()?['status'] as String?;
            if (!appSnap.exists || _isApprovedStatus(appStatus)) {
              return const AdminHomeScreen();
            }
          }
          return _buildTheatreReviewScreen(user, data);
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
