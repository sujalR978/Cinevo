import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/authentication/screens/email_verification_screen.dart';
import 'package:cinevo/features/authentication/screens/login_screen.dart';
import 'package:cinevo/features/authentication/screens/reset_password_screen.dart';
import 'package:cinevo/features/authentication/services/email_verification_service.dart';
import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:cinevo/features/authentication/widgets/lottie_dots_background.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _hideKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? AppColors.errorDark : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: TextStyle(
              color: isError ? AppColors.pureWhite : AppColors.onSuccess,
            ),
          ),
        ),
      );
  }

  /// Plays Verification_code.json Lottie animation in a glassmorphic dialog
  Future<void> _showOtpSentDialog(String email) async {
    if (!mounted) return;
    final animController = AnimationController(vsync: this);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: AppColors.cardBlue.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.cardBorderGlow.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 190,
                      width: 190,
                      child: Lottie.asset(
                        'assets/animations/Verification_code.json',
                        controller: animController,
                        repeat: false,
                        fit: BoxFit.contain,
                        onLoaded: (composition) {
                          animController
                            ..duration = composition.duration
                            ..forward().whenComplete(() {
                              if (Navigator.of(dialogContext).canPop()) {
                                Navigator.of(dialogContext).pop();
                              }
                            });
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'OTP Sent!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.pureWhite,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Check $email for your 6-digit code',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    animController.dispose();
  }

  Future<void> _handleSendOtp() async {
    _hideKeyboard();
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    // Safe doc ID key without needing an unauthenticated Firestore `users` read
    final String resetUid =
        'reset_${email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}';
    final String displayName = email.split('@').first;

    setState(() => _isLoading = true);

    try {
      // 1. Send 6-digit OTP via EmailJS
      await EmailVerificationService().sendOtp(
        uid: resetUid,
        email: email,
        fullName: displayName,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      // 2. Play Verification_code.json Lottie dialog
      await _showOtpSentDialog(email);
      if (!mounted) return;

      // 3. Navigate to VerifyEmailScreen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (verifyContext) => VerifyEmailScreen(
            email: email,
            initialMessage: 'OTP sent to $email',
            onVerifyCode: (code) => EmailVerificationService().verifyOtp(
              uid: resetUid,
              enteredCode: code,
              updateUserDoc: false,
            ),
            onResendEmail: () => EmailVerificationService().sendOtp(
              uid: resetUid,
              email: email,
              fullName: displayName,
            ),
            onVerified: () {
              // 4. After OTP is verified, redirect to SetNewPasswordScreen
              Navigator.pushReplacement(
                verifyContext,
                MaterialPageRoute(
                  builder: (resetContext) => SetNewPasswordScreen(
                    email: email,
                    onUpdatePassword: (newPassword) async {
                      await FirebaseAuth.instance.sendPasswordResetEmail(
                        email: email,
                      );
                      return true;
                    },
                    onReturnToSignIn: () {
                      Navigator.pushAndRemoveUntil(
                        resetContext,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      );
    } catch (e) {
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _hideKeyboard,
      child: Scaffold(
        backgroundColor: AppColors.midnightNavy,
        body: LottieDotsBackground(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: _buildCapsuleHeader(textTheme),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: _buildGlassCard(textTheme),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: _buildFooter(textTheme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Glassmorphic capsule header with back button & centered CINEVO brand
  Widget _buildCapsuleHeader(TextTheme textTheme) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.deepNavy.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color.fromARGB(255, 255, 255, 255),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.electricViolet.withValues(alpha: 0.14),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              children: [
                Material(
                  color: AppColors.cardBlue.withValues(alpha: 0.65),
                  shape: const CircleBorder(
                    side: BorderSide(
                      color: Color.fromARGB(56, 248, 250, 252),
                      width: 1.2,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.pureWhite,
                        size: 19,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: AppColors.iconBoxGradient,
                          border: Border.all(
                            color: AppColors.softLavender.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(
                            'assets/images/cinevo_logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.confirmation_number_outlined,
                              color: AppColors.pureWhite,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'CINEVO',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.pureWhite,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 38),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Glassmorphic Forgot Password card
  Widget _buildGlassCard(TextTheme textTheme) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.deepNavy.withValues(alpha: 0.52),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color.fromARGB(255, 255, 255, 255),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.electricViolet.withValues(alpha: 0.18),
                blurRadius: 34,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.neonPurple.withValues(alpha: 0.4),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.neonPurple.withValues(alpha: 0.25),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.lock_reset_rounded,
                    color: AppColors.softWhite,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Forgot Password?',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.pureWhite,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter your registered email address and we will send a 6-digit OTP to verify your account.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Email Address', style: textTheme.labelLarge),
                ),
                const SizedBox(height: 8),
                CinevoTextField(
                  controller: _emailController,
                  hintText: 'aria.khanna@cinevo.app',
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: AppColors.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neonPurple.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSendOtp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.transparent,
                        shadowColor: AppColors.transparent,
                        foregroundColor: AppColors.pureWhite,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.pureWhite,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Send OTP',
                                  style: textTheme.labelLarge?.copyWith(
                                    color: AppColors.pureWhite,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.send_rounded, size: 17),
                              ],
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

  Widget _buildFooter(TextTheme textTheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: RichText(
            text: TextSpan(
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.lightSlate,
                fontWeight: FontWeight.w500,
              ),
              children: const [
                TextSpan(text: 'Remembered your password? '),
                TextSpan(
                  text: 'Sign In',
                  style: TextStyle(
                    color: AppColors.softLavender,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'OTPs expire in a few minutes',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
        ),
      ],
    );
  }
}
