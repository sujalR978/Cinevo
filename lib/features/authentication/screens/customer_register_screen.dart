import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/authentication/screens/email_verification_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/services/email_verification_service.dart';
import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:cinevo/features/authentication/widgets/cinevo_loader_registration.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class CustomerRegisterScreen extends StatefulWidget {
  final ValueChanged<bool>? onLoadingChanged;
  final VoidCallback? onSwitchToSignIn;

  const CustomerRegisterScreen({
    super.key,
    this.onSwitchToSignIn,
    this.onLoadingChanged,
  });

  @override
  State<CustomerRegisterScreen> createState() => _CustomerRegisterScreenState();
}

class _CustomerRegisterScreenState extends State<CustomerRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Shows a low-visibility glassmorphic popup dialog playing the Mail Sent Lottie once.
  Future<void> _showMailSentDialog(String email) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) => _MailSentGlassDialog(
        email: email,
        onFinished: () {
          if (Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        },
      ),
    );
  }

  void _setLoading(bool value) {
    if (!mounted) return;
    setState(() => _isLoading = value);
    widget.onLoadingChanged?.call(value);
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      _showSnackBar('Please accept the Terms & Conditions to continue.');
      return;
    }

    _setLoading(true);

    try {
      final name = _nameController.text.trim();
      final mail = _emailController.text.trim().toLowerCase();
      final phone = _phoneController.text.trim();
      final pass = _passwordController.text;

      if (await _authService.isEmailRegistered(mail)) {
        throw Exception('This email is already registered.');
      }

      final otpService = EmailVerificationService();

      // Only send the OTP here. Nothing is saved yet.
      await otpService.sendOtp(email: mail);

      if (!mounted) return;
      _setLoading(false);

      // Play the low-visibility glassmorphic Lottie animation dialog ONCE
      await _showMailSentDialog(mail);

      if (!mounted) return;

      // After animation finishes, navigate to VerifyEmailScreen
      // (The success SnackBar will now appear on VerifyEmailScreen!)
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (verifyContext) => VerifyEmailScreen(
            email: mail,
            initialMessage: 'Enter the 6-digit code sent to your email.',
            onVerifyCode: (code) async {
              if (!otpService.verifyOtp(email: mail, code: code)) return false;

              // OTP is correct: create the login and save to Firestore
              await _authService.registerCustomer(
                fullName: name,
                email: mail,
                phone: phone,
                password: pass,
              );
              otpService.clearOtp();
              return true;
            },
            onResendEmail: () => otpService.sendOtp(email: mail),
            onUseDifferentEmail: () => Navigator.of(verifyContext).pop(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      _setLoading(false);
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          duration: const Duration(seconds: 3),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isError
                  ? AppColors.errorDark.withValues(alpha: 0.92)
                  : AppColors.neonPurple.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.pureWhite.withValues(alpha: 0.25),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isError ? AppColors.errorDark : AppColors.neonPurple)
                      .withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: AppColors.pureWhite,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: AppColors.pureWhite,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.deepNavy.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color.fromARGB(204, 255, 255, 255),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.electricViolet.withValues(alpha: 0.16),
            blurRadius: 32,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Create Account', style: textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Join CINEVO to book tickets and explore shows.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),

            // Full Name
            Text('Full Name', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _nameController,
              hintText: 'Enter your full name',
              prefixIcon: Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              enabled: !_isLoading,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Full name is required';
                }
                if (value.trim().length < 2) {
                  return 'Enter a valid full name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Email
            Text('Email Address', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _emailController,
              hintText: 'you@cinevo.app',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              enabled: !_isLoading,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required';
                }
                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegex.hasMatch(value.trim())) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Phone Number
            Text('Phone Number', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _phoneController,
              hintText: '10-digit mobile number',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              enabled: !_isLoading,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Phone number is required';
                }
                final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
                if (digitsOnly.length < 10) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Password
            Text('Password', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _passwordController,
              hintText: 'Min 6 characters',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              enabled: !_isLoading,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.hintText,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password is required';
                }
                if (value.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Confirm Password
            Text('Confirm Password', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _confirmPasswordController,
              hintText: 'Re-enter your password',
              prefixIcon: Icons.lock_reset_rounded,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              enabled: !_isLoading,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.hintText,
                  size: 20,
                ),
                onPressed: () {
                  setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                  );
                },
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please confirm your password';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Terms & Conditions checkbox
            Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: _acceptedTerms,
                    onChanged: _isLoading
                        ? null
                        : (value) {
                            setState(() => _acceptedTerms = value ?? false);
                          },
                    activeColor: AppColors.neonPurple,
                    checkColor: AppColors.pureWhite,
                    side: const BorderSide(color: AppColors.mutedText),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'I agree to the Terms & Conditions and Privacy Policy',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    colors: [AppColors.neonPurple, AppColors.electricViolet],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.neonPurple.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.transparent,
                    shadowColor: AppColors.transparent,
                  ),
                  child: _isLoading
                      ? const CinevoLoaderRegistration(size: 50)
                      : const Text('Create Account'),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Switch to Sign In
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Already have an account? ', style: textTheme.bodySmall),
                GestureDetector(
                  onTap: widget.onSwitchToSignIn,
                  child: const Text(
                    'Sign In',
                    style: TextStyle(
                      color: AppColors.softLavender,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Low-visibility glassmorphic popup dialog playing the Mail Sent Lottie once.
class _MailSentGlassDialog extends StatefulWidget {
  final String email;
  final VoidCallback onFinished;

  const _MailSentGlassDialog({required this.email, required this.onFinished});

  @override
  State<_MailSentGlassDialog> createState() => _MailSentGlassDialogState();
}

class _MailSentGlassDialogState extends State<_MailSentGlassDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, minHeight: 360),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 32, 22, 28),
              decoration: BoxDecoration(
                color: AppColors.cardBlue.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.cardBorderGlow.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 210,
                    width: 210,
                    child: Lottie.asset(
                      'assets/animations/mail_sent.json',
                      controller: _controller,
                      repeat: false,
                      fit: BoxFit.contain,
                      onLoaded: (composition) {
                        _controller
                          ..duration = composition.duration
                          ..forward();
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Verification Code Sent!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.pureWhite,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
