import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/authentication/screens/customer_register_screen.dart';
import 'package:cinevo/features/authentication/screens/forgot_password_screen.dart';
import 'package:cinevo/features/authentication/screens/theatre_register_screen.dart';
import 'package:cinevo/features/authentication/widgets/auth_text_field.dart';
import 'package:flutter/material.dart';

import '../widgets/auth_background.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberSession = true;
  bool _isLoading = false;
  bool _isChildLoading = false;

  int _selectedTab = 0;

  // Used to detect a scroll / drag anywhere on the screen
  double? _pointerStartY;

  static const _tabs = ['Sign In', 'Register', 'Theatre App'];

  bool get _isAnyLoading => _isLoading || _isChildLoading;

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

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      // TODO: Connect with AuthProvider / FirebaseAuth
      await Future.delayed(const Duration(seconds: 1));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Listener: closes the keyboard when the finger moves up/down anywhere
    // (even on the card). GestureDetector: closes it on a tap.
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
                              : () {
                                  // TODO: Navigate to Guest Home / MainNavigator
                                },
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
              enabled: !_isLoading,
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
              enabled: !_isLoading,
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
                    onChanged: _isLoading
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
                  onPressed: _isLoading
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => ForgotPasswordScreen(),
                            ),
                          );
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
                  onPressed: _isLoading ? null : _handleSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.transparent,
                    shadowColor: AppColors.transparent,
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
          ],
        ),
      ),
    );
  }
}
