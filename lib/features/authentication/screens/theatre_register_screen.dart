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
  final Future<void> Function({
    required String ownerName,
    required String businessEmail,
    required String ownerMobile,
    required String password,
    required String theatreName,
    required String theatreAddress,
    double? latitude,
    double? longitude,
    required int auditoriums,
    required String licenseOrTaxId,
  })?
  onSubmit;

  const PartnerTheatreCard({super.key, this.onSubmit, this.onLoadingChanged});

  @override
  State<PartnerTheatreCard> createState() => _PartnerTheatreCardState();
}

class _PartnerTheatreCardState extends State<PartnerTheatreCard> {
  static const int _maxPdfBytes =
      700 * 1024; // ~700 KB raw -> ~933 KB Base64 (< 1 MiB)

  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  // Owner & Account controllers
  final _ownerNameController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _ownerMobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Theatre information controllers
  final _theatreNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _auditoriumsController = TextEditingController();
  final _licenseTaxIdController = TextEditingController();

  double? _selectedLatitude;
  double? _selectedLongitude;

  String? _licenseFileName;
  Uint8List? _licenseFileBytes;
  int? _licenseFileBytesCount;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  bool get _isLicenseOverLimit =>
      _licenseFileBytesCount != null && _licenseFileBytesCount! > _maxPdfBytes;

  int? get _estimatedBase64Bytes => _licenseFileBytesCount == null
      ? null
      : ((_licenseFileBytesCount! * 4) / 3).ceil();

  String _formatKb(int bytes) => '${(bytes / 1024).toStringAsFixed(0)} KB';

  @override
  void dispose() {
    _ownerNameController.dispose();
    _businessEmailController.dispose();
    _ownerMobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _theatreNameController.dispose();
    _addressController.dispose();
    _auditoriumsController.dispose();
    _licenseTaxIdController.dispose();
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

  Future<void> _handleChooseLocationFromGoogle() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GoogleMapPickerScreen(
          initialLat: _selectedLatitude,
          initialLng: _selectedLongitude,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final pickedAddress = (result['address'] ?? '').toString().trim();
    final pickedLat = (result['lat'] as num?)?.toDouble();
    final pickedLng = (result['lng'] as num?)?.toDouble();

    setState(() {
      if (pickedAddress.isNotEmpty) {
        _addressController.text = pickedAddress;
      }
      _selectedLatitude = pickedLat;
      _selectedLongitude = pickedLng;
    });
  }

  Future<void> _handlePickLicensePdf() async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );

      if (!mounted) return;
      if (picked == null) return;

      final int? size = picked.lengthSync() ?? await picked.length();
      final Uint8List bytes = await picked.readAsBytes();

      if (!mounted) return;
      if (size == null) {
        _showSnackBar('Could not determine PDF size. Please pick again.');
        return;
      }

      setState(() {
        _licenseFileName = picked.name;
        _licenseFileBytes = size <= _maxPdfBytes ? bytes : null;
        _licenseFileBytesCount = size;
      });

      if (size > _maxPdfBytes) {
        _showSnackBar(
          'PDF is ${_formatKb(size)}. Max allowed for Firestore is 700 KB.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Could not pick PDF: $e');
    }
  }

  Future<void> _showMailSentDialog(String email) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) {
        bool isClosed = false;

        void closeDialog() {
          if (isClosed) return;
          isClosed = true;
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isLicenseOverLimit) {
      _showSnackBar('PDF exceeds 700 KB. Please choose a smaller file.');
      return;
    }
    if (_isLoading) return;

    _setLoading(true);
    try {
      final ownerName = _ownerNameController.text.trim();
      final businessEmail = _businessEmailController.text.trim().toLowerCase();
      final ownerMobile = _ownerMobileController.text.trim();
      final password = _passwordController.text;
      final theatreName = _theatreNameController.text.trim();
      final address = _addressController.text.trim();
      final auditoriums = int.parse(_auditoriumsController.text.trim());
      final licenseOrTaxId = _licenseTaxIdController.text.trim().toUpperCase();

      final appData = await _authService.registerTheatre(
        ownerName: ownerName,
        businessEmail: businessEmail,
        ownerMobile: ownerMobile,
        password: password,
        theatreName: theatreName,
        theatreAddress: address,
        latitude: _selectedLatitude,
        longitude: _selectedLongitude,
        auditoriums: auditoriums,
        licenseOrTaxId: licenseOrTaxId,
        licenseFileBytes: _licenseFileBytes,
        licenseFileName: _licenseFileBytes != null ? _licenseFileName : null,
      );

      if (appData == null) {
        throw Exception('Theatre registration response was null');
      }

      final String uid = appData['uid'] as String;

      await EmailVerificationService().sendOtp(
        uid: uid,
        email: businessEmail,
        fullName: ownerName,
      );

      if (!mounted) return;
      _setLoading(false);

      await _showMailSentDialog(businessEmail);
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (verifyContext) => VerifyEmailScreen(
            email: businessEmail,
            initialMessage: 'OTP sent to $businessEmail',
            onVerifyCode: (code) => EmailVerificationService().verifyOtp(
              uid: uid,
              enteredCode: code,
            ),
            onResendEmail: () => EmailVerificationService().sendOtp(
              uid: uid,
              email: businessEmail,
              fullName: ownerName,
            ),
            onVerified: () {
              Navigator.pushAndRemoveUntil(
                verifyContext,
                MaterialPageRoute(
                  builder: (reviewContext) => ApplicationUnderReviewScreen(
                    applicationId: appData['applicationId'] as String,
                    theatreName: appData['theatreName'] as String,
                    applicantName: appData['ownerName'] as String,
                    location: appData['location'] as String,
                    onRefreshStatus: () async {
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

  Widget _buildPdfSizeMeter(TextTheme textTheme) {
    final rawBytes = _licenseFileBytesCount ?? 0;
    final ratio = (rawBytes / _maxPdfBytes).clamp(0.0, 1.0);
    final overLimit = _isLicenseOverLimit;

    final barColor = overLimit
        ? AppColors.errorDark
        : ratio > 0.85
        ? AppColors.warningContainer
        : AppColors.neonPurple;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              _licenseFileBytesCount == null
                  ? '0 KB / 700 KB limit'
                  : '${_formatKb(rawBytes)} / 700 KB',
              style: textTheme.labelSmall?.copyWith(
                color: overLimit ? AppColors.errorDark : AppColors.pureWhite,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              overLimit
                  ? 'Rejected (over limit)'
                  : _estimatedBase64Bytes != null
                  ? '~${_formatKb(_estimatedBase64Bytes!)} encoded'
                  : 'Base64 fits < 1 MiB doc',
              style: textTheme.labelSmall?.copyWith(
                color: overLimit ? AppColors.errorDark : AppColors.mutedText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: _licenseFileBytesCount == null ? 0 : ratio,
            minHeight: 7,
            backgroundColor: AppColors.deepNavy,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          overLimit
              ? 'Firestore documents cap at 1 MiB. Base64 adds ~33% overhead, so PDFs over 700 KB are rejected.'
              : 'Operating permit or GST certificate · Max 700 KB (Firestore Base64)',
          style: textTheme.bodySmall?.copyWith(
            color: overLimit ? AppColors.errorDark : AppColors.mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildPdfUploadBox(TextTheme textTheme) {
    final hasFile = _licenseFileName != null;
    final overLimit = _isLicenseOverLimit;

    return InkWell(
      onTap: _isLoading ? null : _handlePickLicensePdf,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBlue.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: overLimit
                ? AppColors.errorDark
                : hasFile
                ? AppColors.neonPurple
                : AppColors.cardBorderGlow.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    hasFile
                        ? Icons.picture_as_pdf_rounded
                        : Icons.upload_file_rounded,
                    color: overLimit
                        ? AppColors.errorDark
                        : AppColors.softLavender,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasFile
                            ? _licenseFileName!
                            : 'Upload cinema license (PDF)',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.pureWhite,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasFile
                            ? 'Tap to replace file'
                            : 'Tap to select a PDF file',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasFile)
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.mutedText,
                    ),
                    onPressed: () {
                      setState(() {
                        _licenseFileName = null;
                        _licenseFileBytes = null;
                        _licenseFileBytesCount = null;
                      });
                    },
                  ),
              ],
            ),
            _buildPdfSizeMeter(textTheme),
          ],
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
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                    .hasMatch(value.trim())) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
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
            _buildSectionTitle('THEATRE INFORMATION', textTheme),
            const SizedBox(height: 14),
            _buildFieldLabel('Theatre name', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _theatreNameController,
              hintText: 'Aurora IMAX & Multiplex',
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
            _buildFieldLabel('Theatre address', textTheme),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _addressController,
              hintText: '42 MG Road, Indiranagar, Bengaluru 560038',
              prefixIcon: Icons.location_on_outlined,
              maxLines: 3,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter theatre address';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _handleChooseLocationFromGoogle,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.softLavender,
                side: BorderSide(
                  color: AppColors.neonPurple.withValues(alpha: 0.65),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(
                _selectedLatitude != null && _selectedLongitude != null
                    ? 'Location selected • Change on Google Maps'
                    : 'Choose location from Google',
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.softLavender,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_selectedLatitude != null && _selectedLongitude != null) ...[
              const SizedBox(height: 6),
              Text(
                'Lat: ${_selectedLatitude!.toStringAsFixed(5)}, '
                'Lng: ${_selectedLongitude!.toStringAsFixed(5)}',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedText,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Auditoriums', textTheme),
                      const SizedBox(height: 8),
                      CinevoTextField(
                        controller: _auditoriumsController,
                        hintText: '4',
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('License / Tax ID', textTheme),
                      const SizedBox(height: 8),
                      CinevoTextField(
                        controller: _licenseTaxIdController,
                        hintText: 'CIN-KA-8842',
                        textInputAction: TextInputAction.done,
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
            const SizedBox(height: 22),
            _buildSectionTitle('VERIFICATION DOCUMENTS', textTheme),
            const SizedBox(height: 12),
            _buildPdfUploadBox(textTheme),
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
                  onPressed: (_isLoading || _isLicenseOverLimit)
                      ? null
                      : _handleSubmit,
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
