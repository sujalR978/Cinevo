import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/authentication/screens/login_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:flutter/material.dart';

class UserHomeScreen extends StatelessWidget {
  final bool isGuest;

  const UserHomeScreen({super.key, this.isGuest = false});

  Future<void> _handleAuthAction(BuildContext context) async {
    if (!isGuest) {
      await AuthService().signOut();
    }
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.midnightNavy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isGuest ? 'Guest' : 'User',
              style: const TextStyle(color: AppColors.pureWhite, fontSize: 24),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _handleAuthAction(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.neonPurple,
                foregroundColor: AppColors.pureWhite,
              ),
              icon: Icon(
                isGuest ? Icons.login_rounded : Icons.logout_rounded,
                size: 18,
              ),
              label: Text(isGuest ? 'Sign In' : 'Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}
