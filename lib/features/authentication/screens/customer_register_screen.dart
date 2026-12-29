import 'package:cinevo/core/theme/app_colors.dart';

import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:flutter/material.dart';

class CreateAccountCard extends StatefulWidget {
  const CreateAccountCard({super.key, this.onSubmit});

  /// Optional callback fired when the form is valid and terms are accepted.
  final Future<void> Function({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  })?
  onSubmit;

  @override
  State<CreateAccountCard> createState() => _CreateAccountCardState();
}

class _CreateAccountCardState extends State<CreateAccountCard> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _agreeToTerms = false;
  bool _showTermsError = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateAccount() async {
    final isFormValid = _formKey.currentState!.validate();

    if (!_agreeToTerms) {
      setState(() => _showTermsError = true);
    }

    if (!isFormValid || !_agreeToTerms) return;

    setState(() => _isLoading = true);
    try {
      if (widget.onSubmit != null) {
        await widget.onSubmit!(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        // TODO: Connect with AuthProvider / FirebaseAuth
        await Future.delayed(const Duration(seconds: 1));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
          color: const Color.fromARGB(255, 255, 255, 255),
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
              'Book 2D & 3D seats and get instant QR passes.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
            ),
            const SizedBox(height: 18),

            // Full Name
            Text('Full Name', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _nameController,
              hintText: 'Aria Khanna',
              prefixIcon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your full name';
                }
                if (value.trim().length < 2) {
                  return 'Name is too short';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Email Address
            Text('Email Address', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _emailController,
              hintText: 'aria@example.com',
              prefixIcon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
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

            const SizedBox(height: 16),

            // Phone Number
            Text('Phone Number', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _phoneController,
              hintText: '+1 (415) 555-0192',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your phone number';
                }
                final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
                if (digitsOnly.length < 10) {
                  return 'Please enter a valid phone number';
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
              hintText: 'Minimum 8 characters',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.mutedText,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a password';
                }
                if (value.length < 8) {
                  return 'Password must be at least 8 characters';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Terms & Privacy checkbox
            GestureDetector(
              onTap: () {
                setState(() {
                  _agreeToTerms = !_agreeToTerms;
                  if (_agreeToTerms) _showTermsError = false;
                });
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _agreeToTerms,
                      onChanged: (val) {
                        setState(() {
                          _agreeToTerms = val ?? false;
                          if (_agreeToTerms) _showTermsError = false;
                        });
                      },
                      activeColor: AppColors.neonPurple,
                      checkColor: AppColors.pureWhite,
                      side: BorderSide(
                        color: _showTermsError
                            ? AppColors.errorDark
                            : AppColors.borderSlate,
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'I agree to CINEVO Terms & Privacy Policy.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_showTermsError) ...[
              const SizedBox(height: 6),
              const Text(
                'Please accept the Terms & Privacy Policy to continue',
                style: TextStyle(color: AppColors.errorDark, fontSize: 12),
              ),
            ],

            const SizedBox(height: 22),

            // Submit Button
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
                  onPressed: _isLoading ? null : _handleCreateAccount,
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
                      : Text(
                          'Create Customer Account',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.pureWhite,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
