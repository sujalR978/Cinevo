import 'dart:async';
import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';

import 'package:cinevo/features/authentication/widgets/lottie_dots_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  final Future<bool> Function(String code)? onVerifyCode;
  final Future<bool> Function()? onCheckVerification;
  final Future<void> Function()? onResendEmail;
  final VoidCallback? onUseDifferentEmail;

  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.onVerifyCode,
    this.onCheckVerification,
    this.onResendEmail,
    this.onUseDifferentEmail,
  });

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const int _otpLength = 6;
  static const int _resendCooldownSeconds = 42;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _resendTimer;
  int _secondsRemaining = _resendCooldownSeconds;
  bool _isVerifying = false;
  bool _isRefreshing = false;
  bool _isResending = false;
  bool _hasError = false;
  bool _isVerified = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(
      _otpLength,
      (_) => FocusNode()..addListener(() => setState(() {})),
    );
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = _resendCooldownSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  String get _formattedTimer {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _onDigitChanged(int index, String value) {
    if (_hasError || _errorMessage != null) {
      setState(() {
        _hasError = false;
        _errorMessage = null;
      });
    }

    // Handle paste of multiple digits.
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (int i = 0; i < _otpLength; i++) {
        _controllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIndex = digits.length.clamp(0, _otpLength - 1);
      _focusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    if (value.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    setState(() {});
  }

  Future<void> _handleVerify() async {
    FocusScope.of(context).unfocus();
    final code = _otpCode;

    if (code.length < _otpLength) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Please enter the full 6-digit code.';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      final ok =
          await (widget.onVerifyCode?.call(code) ??
              Future<bool>.delayed(
                const Duration(milliseconds: 500),
                () => true,
              ));

      if (!mounted) return;
      if (ok) {
        setState(() => _isVerified = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: const Text(
              'Email verified successfully!',
              style: TextStyle(color: AppColors.onSuccess),
            ),
          ),
        );
      } else {
        setState(() {
          _hasError = true;
          _errorMessage = 'Invalid code. Please check and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _handleRefreshStatus() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final verified =
          await (widget.onCheckVerification?.call() ??
              Future<bool>.delayed(
                const Duration(milliseconds: 500),
                () => false,
              ));
      if (!mounted) return;
      if (verified) {
        setState(() => _isVerified = true);
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0 || _isResending) return;
    setState(() => _isResending = true);
    try {
      await widget.onResendEmail?.call();
      if (!mounted) return;
      _startResendTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.cardBlue,
          content: Text(
            'Verification email sent to ${widget.email}',
            style: const TextStyle(color: AppColors.pureWhite),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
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
              // Glassmorphic Capsule Header (same as ForgotPasswordScreen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _buildCapsuleHeader(context),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap:
                          widget.onUseDifferentEmail ??
                          () => Navigator.of(context).maybePop(),
                      child: const Text(
                        'Use a different email address',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.softLavender,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Check spam or promotions if not received',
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

  Widget _buildCapsuleHeader(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.cardBlue.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.cardBorderGlow.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Material(
                  color: AppColors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surfaceBright.withValues(alpha: 0.55),
                        border: Border.all(
                          color: AppColors.cardBorderGlow.withValues(
                            alpha: 0.55,
                          ),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.pureWhite,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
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
                color: AppColors.cardBorderGlow.withValues(alpha: 0.50),
                width: 1.1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mail Badge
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
                  child: Icon(
                    _isVerified
                        ? Icons.mark_email_read_rounded
                        : Icons.mark_email_unread_outlined,
                    color: _isVerified
                        ? AppColors.successContainer
                        : AppColors.softLavender,
                    size: 30,
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'Verify Your Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pureWhite,
                  ),
                ),

                const SizedBox(height: 10),

                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.mutedText,
                    ),
                    children: [
                      const TextSpan(
                        text: 'We sent a 6-digit verification code and confirmation link to ',
                      ),
                      TextSpan(
                        text: widget.email,
                        style: const TextStyle(
                          color: AppColors.softLavender,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'Enter Verification Code',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.softWhite,
                  ),
                ),

                const SizedBox(height: 12),

                // 6-digit OTP Boxes
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_otpLength, (i) => _buildOtpBox(i)),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.errorDark,
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Status Bar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.midnightNavy.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isVerified
                          ? AppColors.successContainer.withValues(alpha: 0.55)
                          : AppColors.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isVerified
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        size: 18,
                        color: _isVerified
                            ? AppColors.successContainer
                            : AppColors.mutedText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isVerified
                              ? 'Email verified'
                              : 'Awaiting verification',
                          style: TextStyle(
                            fontSize: 13,
                            color: _isVerified
                                ? AppColors.successContainer
                                : AppColors.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (!_isVerified)
                        GestureDetector(
                          onTap: _handleRefreshStatus,
                          child: _isRefreshing
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.softLavender,
                                  ),
                                )
                              : const Text(
                                  'Refresh',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.softLavender,
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Primary Verify Button
                _buildGradientButton(),

                const SizedBox(height: 18),

                // Resend Row + Countdown
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: _secondsRemaining == 0 ? _handleResend : null,
                      child: Text(
                        _isResending
                            ? 'Sending...'
                            : 'Resend verification email',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _secondsRemaining == 0
                              ? AppColors.softLavender
                              : AppColors.mutedText,
                        ),
                      ),
                    ),
                    Text(
                      _formattedTimer,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedText,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index) {
    final isFocused = _focusNodes[index].hasFocus;
    final hasDigit = _controllers[index].text.isNotEmpty;

    Color borderColor = AppColors.outlineVariant;
    if (_hasError) {
      borderColor = AppColors.errorDark;
    } else if (_isVerified) {
      borderColor = AppColors.successContainer;
    } else if (isFocused || hasDigit) {
      borderColor = AppColors.neonPurple;
    }

    return SizedBox(
      width: 46,
      height: 54,
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.pureWhite,
        ),
        cursorColor: AppColors.neonPurple,
        decoration: InputDecoration(
          counterText: '',
          hintText: '•',
          hintStyle: const TextStyle(fontSize: 20, color: AppColors.hintText),
          filled: true,
          fillColor: AppColors.midnightNavy.withValues(alpha: 0.65),
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderColor, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderColor, width: 1.6),
          ),
        ),
        onChanged: (value) => _onDigitChanged(index, value),
      ),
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
          onTap: _isVerifying ? null : _handleVerify,
          child: Center(
            child: _isVerifying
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
                        'Verify & Continue',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pureWhite,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.check_circle_outline_rounded,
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
