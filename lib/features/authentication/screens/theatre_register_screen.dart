import 'dart:typed_data';
import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/admin/admin_homescreen.dart';
import 'package:cinevo/features/authentication/screens/email_verification_screen.dart';
import 'package:cinevo/features/authentication/screens/google_map_picker_screen.dart';
import 'package:cinevo/features/authentication/screens/pending_approval_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/services/email_verification_service.dart';
import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:cinevo/features/authentication/widgets/cinevo_loader_registration.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class PartnerTheatreCard extends StatefulWidget {
  final ValueChanged<bool>? onLoadingChanged;

  const PartnerTheatreCard({super.key, this.onLoadingChanged});

  @override
  State<PartnerTheatreCard> createState() => _PartnerTheatreCardState();
}

class _TheatreFormData {
  final name = TextEditingController();
  final address = TextEditingController();
  final licenseId = TextEditingController();

  double? latitude;
  double? longitude;
  String? pdfName;
  Uint8List? pdfBytes;
  int? pdfSize;

  void dispose() {
    name.dispose();
    address.dispose();
    licenseId.dispose();
  }
}

class _PartnerTheatreCardState extends State<PartnerTheatreCard> {
  static const int _maxPdfBytes = 700 * 1024;

  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  final _ownerNameController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _ownerMobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final List<_TheatreFormData> _theatres = [_TheatreFormData()];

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

    for (final theatre in _theatres) {
      theatre.dispose();
    }

    super.dispose();
  }

  void _setLoading(bool value) {
    if (!mounted) return;

    setState(() => _isLoading = value);
    widget.onLoadingChanged?.call(value);
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? AppColors.errorDark : AppColors.cardBlue,
          content: Text(
            message,
            style: const TextStyle(color: AppColors.pureWhite),
          ),
        ),
      );
  }

  Future<void> _chooseLocation(_TheatreFormData theatre) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GoogleMapPickerScreen(
          initialLat: theatre.latitude,
          initialLng: theatre.longitude,
        ),
      ),
    );

    if (result == null || !mounted) return;

    final address = (result['address'] ?? '').toString().trim();

    setState(() {
      if (address.isNotEmpty) {
        theatre.address.text = address;
      }

      theatre.latitude = (result['lat'] as num?)?.toDouble();
      theatre.longitude = (result['lng'] as num?)?.toDouble();
    });
  }

  Future<void> _pickPdf(_TheatreFormData theatre) async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );

      if (picked == null || !mounted) return;

      final int? size = picked.lengthSync() ?? await picked.length();
      final Uint8List bytes = await picked.readAsBytes();

      if (size == null) {
        _showSnackBar('Could not determine PDF size. Please choose again.');
        return;
      }

      setState(() {
        theatre.pdfName = picked.name;
        theatre.pdfSize = size;
        theatre.pdfBytes = size <= _maxPdfBytes ? bytes : null;
      });

      if (size > _maxPdfBytes) {
        _showSnackBar(
          '${picked.name} is larger than 700 KB. Please choose a smaller PDF.',
        );
      }
    } catch (e) {
      _showSnackBar('Could not select PDF: $e');
    }
  }

  void _addTheatre() {
    if (_theatres.length >= 490) {
      _showSnackBar('You cannot add more theatres in one application.');
      return;
    }

    setState(() => _theatres.add(_TheatreFormData()));
  }

  void _removeTheatre(int index) {
    if (_theatres.length == 1) {
      _showSnackBar('At least one theatre is required.');
      return;
    }

    setState(() {
      final removed = _theatres.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _handleSubmit() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    for (int i = 0; i < _theatres.length; i++) {
      final theatre = _theatres[i];

      if (theatre.pdfBytes == null || theatre.pdfName == null) {
        _showSnackBar(
          'Please upload a cinema license (PDF) for Theatre ${i + 1}.',
        );
        return;
      }

      if (theatre.pdfSize != null && theatre.pdfSize! > _maxPdfBytes) {
        _showSnackBar('The PDF for Theatre ${i + 1} exceeds 700 KB.');
        return;
      }
    }

    _setLoading(true);

    try {
      final theatrePayload = _theatres.map((theatre) {
        return <String, dynamic>{
          'theatreName': theatre.name.text.trim(),
          'theatreAddress': theatre.address.text.trim(),
          'latitude': theatre.latitude,
          'longitude': theatre.longitude,
          'licenseOrTaxId': theatre.licenseId.text.trim(),
          'licenseFileBytes': theatre.pdfBytes,
          'licenseFileName': theatre.pdfName,
          'auditoriums': [
            {'name': 'Screen 1', 'capacity': 100},
          ],
        };
      }).toList();

      final email = _businessEmailController.text.trim().toLowerCase();
      final ownerName = _ownerNameController.text.trim();
      final mobile = _ownerMobileController.text.trim();
      final pass = _passwordController.text;

      if (await _authService.isEmailRegistered(email)) {
        throw Exception('This email is already registered.');
      }

      final otpService = EmailVerificationService();

      // Only send the OTP here. Nothing is saved yet.
      await otpService.sendOtp(email: email);

      // Filled after the OTP is verified
      Map<String, dynamic> appData = {};

      if (!mounted) return;

      _setLoading(false);

      await _showMailSentDialog(email);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (verifyContext) => VerifyEmailScreen(
            email: email,
            initialMessage: 'OTP sent to $email',
            onVerifyCode: (code) async {
              if (!otpService.verifyOtp(email: email, code: code)) return false;

              // OTP is correct: create the login and save to Firestore
              appData = await _authService.registerTheatre(
                ownerName: ownerName,
                businessEmail: email,
                ownerMobile: mobile,
                password: pass,
                theatres: theatrePayload,
              );
              otpService.clearOtp();
              return true;
            },
            onResendEmail: () => otpService.sendOtp(email: email),
            onVerified: () {
              final firstTheatre = _theatres.isNotEmpty
                  ? _theatres.first
                  : null;
              final resolvedTheatreName =
                  (appData['theatreName'] as String?)?.trim().isNotEmpty == true
                  ? appData['theatreName'] as String
                  : (firstTheatre?.name.text.trim().isNotEmpty == true
                        ? firstTheatre!.name.text.trim()
                        : 'Partner Theatre');

              final resolvedLocation =
                  (appData['location'] as String?)?.trim().isNotEmpty == true
                  ? appData['location'] as String
                  : (firstTheatre?.address.text.trim().isNotEmpty == true
                        ? firstTheatre!.address.text.trim()
                        : '');

              Navigator.pushAndRemoveUntil(
                verifyContext,
                MaterialPageRoute(
                  builder: (reviewContext) => ApplicationUnderReviewScreen(
                    applicationId: (appData['applicationId'] as String?) ?? '',
                    theatreName: resolvedTheatreName,
                    applicantName:
                        (appData['ownerName'] as String?) ?? ownerName,
                    location: resolvedLocation,
                    onRefreshStatus: () async {
                      final uid = appData['uid'] as String;
                      final latest = await _authService.getTheatreApplication(
                        uid,
                      );
                      final status = latest?['status'] as String?;
                      if (status == 'active' || status == 'approved') {
                        if (!reviewContext.mounted) return;
                        Navigator.pushAndRemoveUntil(
                          reviewContext,
                          MaterialPageRoute(
                            builder: (_) => const AdminHomeScreen(),
                          ),
                          (route) => false,
                        );
                      }
                    },
                  ),
                ),
                (route) => false,
              );
            },
          ),
        ),
      );
    } catch (e) {
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      _setLoading(false);
    }
  }

  Widget _sectionTitle(String title, TextTheme theme) {
    return Text(
      title,
      style: theme.labelSmall?.copyWith(
        color: AppColors.softLavender,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.35,
      ),
    );
  }

  Widget _label(String title, TextTheme theme, {bool optional = false}) {
    return Row(
      children: [
        Text(
          title,
          style: theme.labelLarge?.copyWith(
            color: AppColors.pureWhite,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (optional) ...[
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.cardBlue.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: AppColors.cardBorderGlow.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              'Optional',
              style: theme.labelSmall?.copyWith(color: AppColors.softLavender),
            ),
          ),
        ],
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
    TextInputAction? textInputAction,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return CinevoTextField(
      controller: controller,
      hintText: hint,
      prefixIcon: icon,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      textInputAction: textInputAction,
      obscureText: obscureText,
      suffixIcon: suffixIcon,
      showSuccessIcon: false,
    );
  }

  Widget _buildPdfBox(_TheatreFormData theatre, TextTheme theme) {
    final overLimit =
        theatre.pdfSize != null && theatre.pdfSize! > _maxPdfBytes;

    final hasFile = theatre.pdfName != null;

    final ratio = theatre.pdfSize == null
        ? 0.0
        : (theatre.pdfSize! / _maxPdfBytes).clamp(0.0, 1.0);

    final accentBorder = overLimit
        ? AppColors.errorDark
        : hasFile
        ? AppColors.neonPurple
        : AppColors.cardBorderGlow.withValues(alpha: 0.65);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _isLoading ? null : () => _pickPdf(theatre),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.cardBlue.withValues(alpha: 0.52),
                  AppColors.deepNavy.withValues(alpha: 0.85),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accentBorder, width: 1.3),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: overLimit
                        ? AppColors.errorDark.withValues(alpha: 0.22)
                        : AppColors.neonPurple.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: overLimit
                          ? AppColors.errorDark.withValues(alpha: 0.6)
                          : AppColors.softLavender.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    hasFile
                        ? Icons.picture_as_pdf_rounded
                        : Icons.upload_file_rounded,
                    color: overLimit
                        ? const Color(0xFFFF8A8A)
                        : AppColors.softLavender,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasFile
                            ? theatre.pdfName!
                            : 'Upload cinema license (PDF)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.labelLarge?.copyWith(
                          color: AppColors.pureWhite,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        hasFile ? 'Tap to replace document' : 'Operating permit or GST certificate · Max 700 KB',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodySmall?.copyWith(
                          color: overLimit
                              ? const Color(0xFFFF9E9E)
                              : AppColors.lightSlate,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasFile)
                  IconButton(
                    tooltip: 'Remove PDF',
                    onPressed: _isLoading
                        ? null
                        : () => setState(() {
                            theatre.pdfName = null;
                            theatre.pdfBytes = null;
                            theatre.pdfSize = null;
                          }),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.pureWhite,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.softLavender,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: AppColors.cardBlue.withValues(alpha: 0.45),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    overLimit
                        ? AppColors.errorDark
                        : ratio > 0.85
                        ? const Color(0xFFFBBF24)
                        : AppColors.neonPurple,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              theatre.pdfSize == null
                  ? '0 / 700 KB'
                  : '${(theatre.pdfSize! / 1024).toStringAsFixed(0)} / 700 KB',
              style: theme.labelSmall?.copyWith(
                color: overLimit
                    ? const Color(0xFFFF8A8A)
                    : AppColors.softLavender,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTheatreCard(
    _TheatreFormData theatre,
    int index,
    TextTheme theme,
  ) {
    final hasCoords = theatre.latitude != null && theatre.longitude != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.cardBlue.withValues(alpha: 0.36),
            AppColors.deepNavy.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.neonPurple.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.neonPurple.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'THEATRE ${index + 1}',
                  style: theme.labelLarge?.copyWith(
                    color: AppColors.pureWhite,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              if (_theatres.length > 1)
                TextButton.icon(
                  onPressed: _isLoading ? null : () => _removeTheatre(index),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Color(0xFFFF8A8A),
                  ),
                  label: const Text(
                    'Remove',
                    style: TextStyle(
                      color: Color(0xFFFF8A8A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          _label('Theatre name *', theme),
          const SizedBox(height: 7),
          _field(
            controller: theatre.name,
            hint: 'Aurora IMAX & Multiplex',
            icon: Icons.movie_outlined,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Please enter theatre name'
                : null,
          ),

          const SizedBox(height: 14),
          _label('Theatre address *', theme),
          const SizedBox(height: 7),
          _field(
            controller: theatre.address,
            hint: '42 MG Road, Indiranagar, Bengaluru 560038',
            icon: Icons.location_on_outlined,
            maxLines: 3,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Please enter theatre address'
                : null,
          ),

          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : () => _chooseLocation(theatre),
              icon: Icon(
                hasCoords ? Icons.check_circle_outline : Icons.map_outlined,
                size: 19,
                color: hasCoords
                    ? const Color(0xFF4ADE80)
                    : AppColors.softLavender,
              ),
              label: Text(
                hasCoords
                    ? 'Location pinned · Change on map'
                    : 'Choose location from Google Maps',
                style: TextStyle(
                  color: hasCoords
                      ? const Color(0xFF86EFAC)
                      : AppColors.pureWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.cardBlue.withValues(alpha: 0.35),
                side: BorderSide(
                  color: hasCoords
                      ? const Color(0xFF4ADE80).withValues(alpha: 0.7)
                      : AppColors.neonPurple.withValues(alpha: 0.7),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
          ),

          if (hasCoords) ...[
            const SizedBox(height: 6),
            Text(
              'Pinned: ${theatre.latitude!.toStringAsFixed(5)}, '
              '${theatre.longitude!.toStringAsFixed(5)}',
              style: theme.bodySmall?.copyWith(color: AppColors.lightSlate),
            ),
          ],

          const SizedBox(height: 14),
          _label('License / Tax ID *', theme),
          const SizedBox(height: 7),
          _field(
            controller: theatre.licenseId,
            hint: 'CIN-KA-8842',
            icon: Icons.badge_outlined,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Please enter license / tax ID'
                : null,
          ),

          const SizedBox(height: 16),
          _label('Verification document *', theme),
          const SizedBox(height: 8),
          _buildPdfBox(theatre, theme),

          const SizedBox(height: 10),
          Text(
            'You can configure auditoriums, screens, seat layouts and pricing in the Admin Panel after approval.',
            style: theme.bodySmall?.copyWith(color: AppColors.lightSlate),
          ),
        ],
      ),
    );
  }

  Future<void> _showMailSentDialog(String email) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) {
        bool closed = false;

        void closeDialog() {
          if (closed) return;
          closed = true;

          if (dialogContext.mounted && Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        }

        Future.delayed(const Duration(seconds: 3), closeDialog);

        return PopScope(
          canPop: false,
          child: _MailSentGlassDialog(email: email, onFinished: closeDialog),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.deepNavy.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.pureWhite.withValues(alpha: 0.9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.electricViolet.withValues(alpha: 0.18),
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Partner Theatre',
                    style: theme.headlineMedium?.copyWith(
                      color: AppColors.pureWhite,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Approval Req.',
                    style: theme.labelSmall?.copyWith(
                      color: AppColors.onWarningContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 7),
            Text(
              'Apply for Theatre Admin access. Super Admin verifies your business details before activation.',
              style: theme.bodyMedium?.copyWith(
                color: AppColors.lightSlate,
                height: 1.35,
              ),
            ),

            const SizedBox(height: 22),
            _sectionTitle('OWNER & ACCOUNT DETAILS', theme),
            const SizedBox(height: 14),

            _label('Owner full name *', theme),
            const SizedBox(height: 7),
            _field(
              controller: _ownerNameController,
              hint: 'Enter owner full name',
              icon: Icons.person_outline,
              textInputAction: TextInputAction.next,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Please enter owner full name'
                  : null,
            ),

            const SizedBox(height: 14),
            _label('Business email address *', theme),
            const SizedBox(height: 7),
            _field(
              controller: _businessEmailController,
              hint: 'owner@example.com',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter business email';
                }

                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                  return 'Please enter a valid email';
                }

                return null;
              },
            ),

            const SizedBox(height: 14),
            _label('Owner mobile number *', theme),
            const SizedBox(height: 7),
            _field(
              controller: _ownerMobileController,
              hint: '+91 98765 43210',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');

                return digits.length < 10
                    ? 'Please enter a valid mobile number'
                    : null;
              },
            ),

            const SizedBox(height: 14),
            _label('Password *', theme),
            const SizedBox(height: 7),
            _field(
              controller: _passwordController,
              hint: 'Minimum 8 characters',
              icon: Icons.lock_outline,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.softLavender,
                ),
              ),
              validator: (v) => v == null || v.length < 8
                  ? 'Password must be at least 8 characters'
                  : null,
            ),

            const SizedBox(height: 14),
            _label('Confirm password *', theme),
            const SizedBox(height: 7),
            _field(
              controller: _confirmPasswordController,
              hint: 'Re-enter password',
              icon: Icons.lock_outline,
              obscureText: _obscureConfirmPassword,
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.softLavender,
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'Please confirm your password';
                }

                return v != _passwordController.text
                    ? 'Passwords do not match'
                    : null;
              },
            ),

            const SizedBox(height: 24),
            Divider(color: AppColors.pureWhite.withValues(alpha: 0.7)),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _sectionTitle(
                    'THEATRE LOCATIONS (${_theatres.length})',
                    theme,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _isLoading ? null : _addTheatre,
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                  label: const Text('Add theatre'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.neonPurple.withValues(
                      alpha: 0.25,
                    ),
                    foregroundColor: AppColors.pureWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),
            Text(
              'Add each cinema building separately. You can configure its auditoriums and screens in the Admin Panel after approval.',
              style: theme.bodySmall?.copyWith(color: AppColors.lightSlate),
            ),

            const SizedBox(height: 14),

            for (int i = 0; i < _theatres.length; i++)
              _buildTheatreCard(_theatres[i], i, theme),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: AppColors.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.neonPurple.withValues(alpha: 0.42),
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
                      ? const CinevoLoaderRegistration(size: 67)
                      : Text(
                          'Submit Theatre Application',
                          style: theme.labelLarge?.copyWith(
                            color: AppColors.pureWhite,
                            fontWeight: FontWeight.w700,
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
  bool _finished = false;

  void _finish() {
    if (_finished || !mounted) return;

    _finished = true;
    widget.onFinished();
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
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
                          ..forward(from: 0);
                      },
                      errorBuilder: (context, error, stackTrace) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          Future.delayed(
                            const Duration(milliseconds: 800),
                            _finish,
                          );
                        });

                        return const Icon(
                          Icons.mark_email_read_outlined,
                          size: 90,
                          color: AppColors.pureWhite,
                        );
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

                  const SizedBox(height: 8),
                  Text(
                    widget.email,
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
      ),
    );
  }
}
