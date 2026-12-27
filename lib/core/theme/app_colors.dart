import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand Core Palette
  static const Color midnightNavy = Color(0xFF080D1F);
  static const Color deepNavy = Color(0xFF101A35);
  static const Color cardBlue = Color(0xFF172344);
  static const Color surfaceBright = Color(0xFF1E2D54);
  static const Color surfaceHighest = Color(0xFF263766);

  static const Color electricViolet = Color(0xFF7C3AED);
  static const Color neonPurple = Color(0xFFA855F7);
  static const Color brightPurple = Color(0xFF9333EA); // Gradient start
  static const Color deepViolet = Color(0xFF6D28D9); // Icon box gradient end
  static const Color softLavender = Color(0xFFC4B5FD);

  // Text & Neutral Hierarchy (matched to your LoginScreen screenshot)
  static const Color pureWhite = Color(0xFFF8FAFC);
  static const Color softWhite = Color(0xFFE2E8F0); // Labels & Forgot Password
  static const Color lightSlate = Color(0xFFCBD5E1); // Unselected tab text
  static const Color mutedText = Color(0xFF94A3B8); // Subtitles & icons
  static const Color hintText = Color(0xFF64748B); // Input hints
  static const Color borderSlate = Color(0xFF475569); // Unchecked checkbox

  // Dark Mode Borders & Containers
  static const Color outlineVariant = Color(0xFF2B3C6B);
  static const Color cardBorderGlow = Color(0xFF3B4D80);
  static const Color secondaryContainer = Color(0xFF26335D);
  static const Color tertiaryContainer = Color(0xFF4C1D95);

  // Semantic Status Colors
  static const Color success = Color(0xFF166534);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color onSuccessContainer = Color(0xFF14532D);

  static const Color warning = Color(0xFFB45309);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color onWarningContainer = Color(0xFF78350F);

  static const Color errorLight = Color(0xFFBA1A1A);
  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color onErrorDark = Color(0xFF690005);
  static const Color errorContainerDark = Color(0xFF93000A);
  static const Color onErrorContainerDark = Color(0xFFFFDAD6);

  // Neutrals
  static const Color black = Color(0xFF000000);
  static const Color transparent = Colors.transparent;

  // Reusable CINEVO Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [brightPurple, electricViolet],
  );

  static const LinearGradient iconBoxGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brightPurple, deepViolet],
  );
}
