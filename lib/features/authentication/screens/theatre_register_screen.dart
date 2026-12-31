import 'package:cinevo/core/theme/app_colors.dart';

import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:flutter/material.dart';

class PartnerTheatreCard extends StatefulWidget {
  final ValueChanged<bool>? onLoadingChanged;
  const PartnerTheatreCard({super.key, this.onSubmit, this.onLoadingChanged});

  /// Optional callback fired when all required fields are valid.
  final Future<void> Function({
    required String ownerName,
    required String businessEmail,
    required String ownerMobile,
    required String password,
    required String theatreName,
    required String theatreContact,
    required String address,
    required String city,
    required String state,
    required String pinCode,
    required int auditoriums,
    required String gstin,
  })?
  onSubmit;

  @override
  State<PartnerTheatreCard> createState() => _PartnerTheatreCardState();
}

class _PartnerTheatreCardState extends State<PartnerTheatreCard> {
  final _formKey = GlobalKey<FormState>();

  // Owner & Account controllers
  final _ownerNameController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _ownerMobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Theatre & Location controllers
  final _theatreNameController = TextEditingController();
  final _theatreContactController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pinCodeController = TextEditingController();
  final _auditoriumsController = TextEditingController();
  final _gstinController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _ownerNameController.dispose();
    _businessEmailController.dispose();
    _ownerMobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _theatreNameController.dispose();
    _theatreContactController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pinCodeController.dispose();
    _auditoriumsController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  void _setLoading(bool value) {
    if (!mounted) return;
    setState(() => _isLoading = value);
    widget.onLoadingChanged?.call(value);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    _setLoading(true);
    try {
      if (widget.onSubmit != null) {
        await widget.onSubmit!(
          ownerName: _ownerNameController.text.trim(),
          businessEmail: _businessEmailController.text.trim(),
          ownerMobile: _ownerMobileController.text.trim(),
          password: _passwordController.text,
          theatreName: _theatreNameController.text.trim(),
          theatreContact: _theatreContactController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          state: _stateController.text.trim(),
          pinCode: _pinCodeController.text.trim(),
          auditoriums: int.parse(_auditoriumsController.text.trim()),
          gstin: _gstinController.text.trim().toUpperCase(),
        );
      } else {
        // TODO: Connect with AuthProvider / FirebaseAuth
        await Future.delayed(const Duration(seconds: 1));
      }
    } finally {
      if (mounted) setState(() => _setLoading(false));
    }
  }

  Widget _buildSectionTitle(String title, TextTheme textTheme) {
    return Text(
      title,
      style: textTheme.labelSmall?.copyWith(
        color: AppColors.neonPurple,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
      ),
    );
  }

  Widget _buildFieldLabel(
    String label,
    TextTheme textTheme, {
    bool isOptional = false,
  }) {
    return Row(
      children: [
        Text(label, style: textTheme.labelLarge),
        if (isOptional) ...[
          const Spacer(),
          Text(
            'Optional',
            style: textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
          ),
        ],
      ],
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
            // Header row with Approval Req. badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'Partner Theatre',
                    style: textTheme.headlineMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white),
                  ),
                  child: Text(
                    'Approval Req.',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.onWarningContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Apply for Theatre Admin access. Super Admin verifies business documents before activation.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
            ),

            const SizedBox(height: 20),
            _buildSectionTitle('OWNER & ACCOUNT', textTheme),
            const SizedBox(height: 14),

            // Owner Full Name
            _buildFieldLabel('Owner Full Name *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _ownerNameController,
              hintText: 'Elena Rostova',
              prefixIcon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter owner full name';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Business Email Address
            _buildFieldLabel('Business Email Address *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _businessEmailController,
              hintText: 'elena@grandlumiere.com',
              prefixIcon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter business email';
                }
                if (!value.contains('@')) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Owner Mobile Number
            _buildFieldLabel('Owner Mobile Number *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _ownerMobileController,
              hintText: '+91 98765 43210',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter mobile number';
                }
                final digits = value.replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10) {
                  return 'Please enter a valid mobile number';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Password
            _buildFieldLabel('Password *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _passwordController,
              hintText: 'Minimum 8 characters',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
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

            // Confirm Password
            _buildFieldLabel('Confirm Password *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _confirmPasswordController,
              hintText: 'Re-enter password',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.next,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.mutedText,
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

            const SizedBox(height: 22),
            const Divider(color: Color.fromARGB(255, 255, 255, 255), height: 1),
            const SizedBox(height: 22),

            _buildSectionTitle('THEATRE & LOCATION', textTheme),
            const SizedBox(height: 14),

            // Theatre Name
            _buildFieldLabel('Theatre Name *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _theatreNameController,
              hintText: 'Grand Lumiere Multiplex',
              prefixIcon: Icons.movie_outlined,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter theatre name';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Theatre Contact Number
            _buildFieldLabel('Theatre Contact Number *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _theatreContactController,
              hintText: '+91 22 4012 8899',
              prefixIcon: Icons.call_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter theatre contact number';
                }
                final digits = value.replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10) {
                  return 'Please enter a valid contact number';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Full Theatre Address
            _buildFieldLabel('Full Theatre Address *', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _addressController,
              hintText: 'Plot 14, Linking Road, Bandra West',
              prefixIcon: Icons.location_on_outlined,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter theatre address';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // City & State row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('City *', textTheme),
                      const SizedBox(height: 8),
                      CinevoTextField(
                        controller: _cityController,
                        hintText: 'Mumbai',
                        prefixIcon: Icons.location_city_outlined,
                        textInputAction: TextInputAction.next,
                        showSuccessIcon: false,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('State *', textTheme),
                      const SizedBox(height: 8),
                      CinevoTextField(
                        controller: _stateController,
                        hintText: 'Maharashtra',
                        prefixIcon: Icons.map_outlined,
                        textInputAction: TextInputAction.next,
                        showSuccessIcon: false,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // PIN Code & Auditoriums row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('PIN Code *', textTheme),
                      const SizedBox(height: 8),
                      CinevoTextField(
                        controller: _pinCodeController,
                        hintText: '400050',
                        prefixIcon: Icons.pin_drop_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        showSuccessIcon: false,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
                            return '6-digit PIN';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Auditoriums *', textTheme),
                      const SizedBox(height: 8),
                      CinevoTextField(
                        controller: _auditoriumsController,
                        hintText: '6',
                        prefixIcon: Icons.meeting_room_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        showSuccessIcon: false,
                        validator: (value) {
                          final count = int.tryParse(value?.trim() ?? '');
                          if (count == null || count < 1) {
                            return 'Min 1';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // GSTIN (Optional)
            _buildFieldLabel('GSTIN', textTheme, isOptional: true),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _gstinController,
              hintText: '27AABCU9603R1ZM',
              prefixIcon: Icons.receipt_long_outlined,
              textInputAction: TextInputAction.done,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return null; // Optional
                }
                if (value.trim().length != 15) {
                  return 'GSTIN must be 15 characters';
                }
                return null;
              },
            ),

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
                  onPressed: _isLoading ? null : _handleSubmit,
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
                          'Submit Theatre Application',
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
