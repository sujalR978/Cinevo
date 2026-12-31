import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/authentication/screens/login_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/widgets/cinevo_loader.dart';

import 'package:cinevo/features/authentication/widgets/lottie_dots_background.dart';
import 'package:flutter/material.dart';

class ApplicationUnderReviewScreen extends StatefulWidget {
  final String applicationId;
  final String theatreName;
  final String applicantName;
  final String location;
  final String statusLabel;
  final int currentStep; // 1 = received, 2 = verifying, 3 = activated
  final Future<void> Function()? onRefreshStatus;
  final VoidCallback? onContactSupport;
  final VoidCallback? onSignOut;

  const ApplicationUnderReviewScreen({
    super.key,
    required this.applicationId,
    required this.theatreName,
    required this.applicantName,
    required this.location,
    this.statusLabel = 'Pending Review',
    this.currentStep = 2,
    this.onRefreshStatus,
    this.onContactSupport,
    this.onSignOut,
  });

  @override
  State<ApplicationUnderReviewScreen> createState() =>
      _ApplicationUnderReviewScreenState();
}

class _ApplicationUnderReviewScreenState
    extends State<ApplicationUnderReviewScreen> {
  bool _isRefreshing = false;

  bool _isSigningOut = false;

  Future<void> _handleSignOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);

    try {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.errorDark,
          content: Text(
            'Sign out failed: $e',
            style: const TextStyle(color: AppColors.pureWhite),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await (widget.onRefreshStatus?.call() ??
          Future<void>.delayed(const Duration(milliseconds: 600)));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.cardBlue,
          content: Text(
            'Approval status refreshed.',
            style: TextStyle(color: AppColors.pureWhite),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.midnightNavy,
      body: LottieDotsBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Glassmorphic Capsule Header with Pending Review badge
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _buildCapsuleHeader(),
              ),

              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: _buildGlassCard(),
                    ),
                  ),
                ),
              ),

              // Footer
              // Footer
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: _isSigningOut ? null : _handleSignOut,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.softLavender,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      child: _isSigningOut
                          ? const CinevoLoader(size: 67)
                          : const Text(
                              'Sign Out & Switch Account',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'You will receive an email once approved',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.hintText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCapsuleHeader() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.cardBlue.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: const Color.fromARGB(115, 255, 255, 255),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      gradient: AppColors.iconBoxGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neonPurple.withValues(alpha: 0.35),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.asset(
                        'assets/images/cinevo_logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.local_movies_rounded,
                          size: 16,
                          color: AppColors.pureWhite,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'CINEVO',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.2,
                      color: AppColors.pureWhite,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  widget.statusLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onWarningContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.electricViolet.withValues(alpha: 0.16),
            blurRadius: 36,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
            decoration: BoxDecoration(
              color: AppColors.cardBlue.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color.fromARGB(128, 255, 255, 255),
                width: 1.1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Hourglass Icon Badge
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer.withValues(alpha: 0.60),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.neonPurple.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.neonPurple.withValues(alpha: 0.30),
                        blurRadius: 22,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.hourglass_top_rounded,
                    color: AppColors.softLavender,
                    size: 30,
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'Application Under Review',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pureWhite,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Our Super Admin team is verifying your cinema license and business details before activating Theatre Admin access.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: AppColors.mutedText,
                  ),
                ),

                const SizedBox(height: 20),

                // Details Summary Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.midnightNavy.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color.fromARGB(255, 255, 255, 255),
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        'Application ID',
                        widget.applicationId,
                        valueColor: AppColors.softLavender,
                        isBold: true,
                      ),
                      const SizedBox(height: 10),
                      _buildInfoRow(
                        'Theatre',
                        widget.theatreName,
                        valueColor: AppColors.pureWhite,
                        isBold: true,
                      ),
                      const SizedBox(height: 10),
                      _buildInfoRow(
                        'Applicant',
                        widget.applicantName,
                        valueColor: AppColors.softWhite,
                      ),
                      const SizedBox(height: 10),
                      _buildInfoRow(
                        'Location',
                        widget.location,
                        valueColor: AppColors.mutedText,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Verification Progress Steps
                _buildStepRow(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Application & documents received',
                  iconColor: widget.currentStep >= 1
                      ? AppColors.softLavender
                      : AppColors.mutedText,
                  textColor: widget.currentStep >= 1
                      ? AppColors.softWhite
                      : AppColors.mutedText,
                ),
                const SizedBox(height: 10),
                _buildStepRow(
                  icon: widget.currentStep >= 3
                      ? Icons.check_circle_outline_rounded
                      : Icons.pending_outlined,
                  label: 'Super Admin verification in progress (24–48h)',
                  iconColor: widget.currentStep >= 2
                      ? AppColors.softLavender
                      : AppColors.mutedText,
                  textColor: widget.currentStep >= 2
                      ? AppColors.softLavender
                      : AppColors.mutedText,
                ),
                const SizedBox(height: 10),
                _buildStepRow(
                  icon: widget.currentStep >= 3
                      ? Icons.check_circle_outline_rounded
                      : Icons.radio_button_unchecked_rounded,
                  label: 'Theatre Admin dashboard activation',
                  iconColor: widget.currentStep >= 3
                      ? AppColors.successContainer
                      : AppColors.mutedText,
                  textColor: widget.currentStep >= 3
                      ? AppColors.successContainer
                      : AppColors.mutedText,
                ),

                const SizedBox(height: 22),

                // Primary Refresh Button
                _buildGradientButton(),

                const SizedBox(height: 12),

                // Secondary Support Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: widget.onContactSupport,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.midnightNavy.withValues(
                        alpha: 0.55,
                      ),
                      foregroundColor: AppColors.pureWhite,
                      side: const BorderSide(
                        color: Color.fromARGB(255, 255, 255, 255),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text(
                      'Contact Partner Support',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    required Color valueColor,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepRow({
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color textColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: TextStyle(fontSize: 13, color: textColor)),
        ),
      ],
    );
  }

  Widget _buildGradientButton() {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.electricViolet.withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: _isRefreshing ? null : _handleRefresh,
          child: Center(
            child: _isRefreshing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.pureWhite,
                    ),
                  )
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Refresh Approval Status',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pureWhite,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.refresh_rounded,
                        color: AppColors.pureWhite,
                        size: 19,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
