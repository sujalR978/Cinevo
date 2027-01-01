import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/admin/admin_homescreen.dart';

import 'package:cinevo/features/authentication/screens/customer_register_screen.dart';
import 'package:cinevo/features/authentication/screens/forgot_password_screen.dart';
import 'package:cinevo/features/authentication/screens/pending_approval_screen.dart';
import 'package:cinevo/features/authentication/screens/theatre_register_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:cinevo/features/authentication/widgets/cinevo_loader.dart';
import 'package:cinevo/features/authentication/widgets/cinevo_loader_registration.dart';
import 'package:cinevo/features/super%20admin/super_admin_homescreen.dart';
import 'package:cinevo/features/user/user_homescreen.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../widgets/auth_background.dart';

class LoginScreen extends StatefulWidget {
  final String? initialEmail;
  const LoginScreen({super.key, this.initialEmail});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool _obscurePassword = true;
  bool _rememberSession = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _isChildLoading = false;

  int _selectedTab = 0;

  // Used to detect a scroll / drag anywhere on the screen
  double? _pointerStartY;

  static const _tabs = ['Sign In', 'Register', 'Theatre App'];

  bool get _isAnyLoading => _isLoading || _isGoogleLoading || _isChildLoading;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _hideKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  void _onTabTapped(int index) {
    if (_isAnyLoading || index == _selectedTab) return;
    setState(() => _selectedTab = index);
  }

  void _onChildLoadingChanged(bool isLoading) {
    if (!mounted) return;
    setState(() => _isChildLoading = isLoading);
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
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

  /// Plays Sign In Success Lottie animation inline once (no separate widget file).
  Future<void> _showSignInSuccessDialog(String message) async {
    if (!mounted) return;
    final animController = AnimationController(vsync: this);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.50),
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
                        'assets/animations/sign_in_success.json',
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
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.pureWhite,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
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

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) return;
    _hideKeyboard();

    setState(() => _isLoading = true);
    try {
      final result = await _authService.signInWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        rememberSession: _rememberSession,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      await _showSignInSuccessDialog('Sign In Successful!');
      if (!mounted) return;

      await _routeUserByRole(
        result['role'] as String,
        status: result['status'] as String,
        uid: result['uid'] as String,
      );
    } catch (e) {
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isAnyLoading) return;
    _hideKeyboard();

    setState(() => _isGoogleLoading = true);
    try {
      final result = await _authService.signInWithGoogle(
        rememberSession: _rememberSession,
      );
      if (result == null) return; // User canceled

      final role = result['role'] as String;
      final isNewUser = result['isNewUser'] as bool;

      if (!mounted) return;
      setState(() => _isGoogleLoading = false);

      await _showSignInSuccessDialog(
        isNewUser ? 'Registered with Google!' : 'Signed In with Google!',
      );
      if (!mounted) return;
      _routeUserByRole(role);
    } catch (e) {
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailController.text = widget.initialEmail!.trim();
    }
  }

  Future<void> _routeUserByRole(
    String role, {
    String status = 'active',
    String? uid,
  }) async {
    final cleanRole = role.trim();
    final cleanStatus = status.trim();
    Widget destination;

    switch (cleanRole) {
      case 'theatre_admin':
        if (cleanStatus == 'approved' || cleanStatus == 'active') {
          destination = const AdminHomeScreen();
        } else {
          final appData = uid != null
              ? await _authService.getTheatreApplication(uid)
              : null;

          destination = ApplicationUnderReviewScreen(
            applicationId:
                appData?['applicationId'] as String? ?? 'CIN-PENDING',
            theatreName: appData?['theatreName'] as String? ?? 'Your Theatre',
            applicantName: appData?['ownerName'] as String? ?? '',
            location:
                '${appData?['city'] ?? ''}${appData?['state'] != null ? ', ${appData?['state']}' : ''}',
            onRefreshStatus: () async {
              if (uid == null) return;
              final latest = await _authService.getTheatreApplication(uid);
              final newStatus = (latest?['status'] as String? ?? '').trim();
              if (newStatus == 'approved' || newStatus == 'active') {
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
                  (route) => false,
                );
              }
            },
            onSignOut: () async {
              await _authService.signOut();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          );
        }
        break;
      case 'super_admin':
        destination = const SuperAdminHomeScreen();
        break;
      case 'guest':
        destination = const UserHomeScreen(isGuest: true);
        break;
      default:
        destination = const UserHomeScreen(isGuest: false);
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _pointerStartY = e.position.dy,
      onPointerMove: (e) {
        final startY = _pointerStartY;
        if (startY != null && (e.position.dy - startY).abs() > 8) {
          _hideKeyboard();
          _pointerStartY = null;
        }
      },
      onPointerUp: (_) => _pointerStartY = null,
      onPointerCancel: (_) => _pointerStartY = null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _hideKeyboard,
        child: Scaffold(
          backgroundColor: AppColors.midnightNavy,
          body: AuthBackground(
            child: SafeArea(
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHeader(textTheme),
                        const SizedBox(height: 36),
                        IgnorePointer(
                          ignoring: _isAnyLoading,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: _isAnyLoading ? 0.6 : 1.0,
                            child: _buildTabSelector(textTheme),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Visibility(
                          visible: _selectedTab == 0,
                          maintainState: true,
                          child: _buildLoginCard(textTheme),
                        ),
                        Visibility(
                          visible: _selectedTab == 1,
                          maintainState: true,
                          child: CustomerRegisterScreen(
                            onSwitchToSignIn: () => _onTabTapped(0),
                            onLoadingChanged: _onChildLoadingChanged,
                          ),
                        ),
                        Visibility(
                          visible: _selectedTab == 2,
                          maintainState: true,
                          child: PartnerTheatreCard(
                            onLoadingChanged: _onChildLoadingChanged,
                          ),
                        ),
                        const SizedBox(height: 32),
                        TextButton(
                          onPressed: _isAnyLoading
                              ? null
                              : () => _routeUserByRole('guest'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.pureWhite,
                          ),
                          child: const Text(
                            'Continue as Guest to Browse Movies',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Role-based access • Email verification required',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.neonPurple, AppColors.electricViolet],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.neonPurple.withValues(alpha: 0.55),
                blurRadius: 28,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset("assets/images/cinevo_logo.png"),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'CINEVO',
          style: textTheme.headlineLarge?.copyWith(letterSpacing: 2.5),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.deepNavy.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color.fromARGB(204, 255, 255, 255)),
          ),
          child: Text(
            'Cinema. Reimagined.',
            style: textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabSelector(TextTheme textTheme) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.deepNavy.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color.fromARGB(204, 255, 255, 255)),
      ),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final isSelected = _selectedTab == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => _onTabTapped(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [
                            AppColors.neonPurple,
                            AppColors.electricViolet,
                          ],
                        )
                      : null,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.neonPurple.withValues(alpha: 0.4),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  _tabs[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: isSelected
                        ? AppColors.pureWhite
                        : AppColors.mutedText,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLoginCard(TextTheme textTheme) {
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
            Text('Welcome Back', style: textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Unified sign-in with automatic role routing.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text('Email Address', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _emailController,
              hintText: 'you@cinevo.app',
              prefixIcon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              enabled: !_isAnyLoading,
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

            const SizedBox(height: 18),

            Text('Password', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            CinevoTextField(
              controller: _passwordController,
              hintText: '••••••••••••',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              enabled: !_isAnyLoading,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your password';
                }
                if (value.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: _rememberSession,
                    onChanged: _isAnyLoading
                        ? null
                        : (val) {
                            setState(() => _rememberSession = val ?? false);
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
                Text('Remember session', style: textTheme.bodySmall),
                const Spacer(),
                TextButton(
                  onPressed: _isAnyLoading
                      ? null
                      : () async {
                          final returnedEmail = await Navigator.of(context)
                              .push<String>(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const ForgotPasswordScreen(),
                                ),
                              );
                          if (!mounted) return;
                          if (returnedEmail != null &&
                              returnedEmail.isNotEmpty) {
                            _emailController.text = returnedEmail.trim();
                          }
                        },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text('Forgot Password?', style: textTheme.labelMedium),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Email Sign In Button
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
                  onPressed: _isAnyLoading ? null : _handleSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.transparent,
                    shadowColor: AppColors.transparent,
                  ),
                  child: _isLoading
                      ? const CinevoLoaderRegistration(size: 46)
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Sign In'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Divider
            Row(
              children: [
                const Expanded(
                  child: Divider(color: AppColors.outlineVariant, height: 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'OR',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.mutedText,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const Expanded(
                  child: Divider(color: AppColors.outlineVariant, height: 1),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Google Sign In Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: _isAnyLoading ? null : _handleGoogleSignIn,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.cardBlue.withValues(alpha: 0.75),
                  foregroundColor: AppColors.pureWhite,
                  side: const BorderSide(
                    color: AppColors.cardBorderGlow,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: _isGoogleLoading
                    ? const CinevoLoaderRegistration(size: 70)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.pureWhite,
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              'G',
                              style: TextStyle(
                                color: AppColors.electricViolet,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Continue with Google',
                            style: textTheme.labelLarge?.copyWith(
                              color: AppColors.pureWhite,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
