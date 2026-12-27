import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static const _inputRadius = BorderRadius.all(Radius.circular(12));
  static const _cardRadius = BorderRadius.all(Radius.circular(20));
  static const _pillShape = StadiumBorder();

  static OutlineInputBorder _inputBorder(Color color, [double width = 1.0]) {
    return OutlineInputBorder(
      borderRadius: _inputRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static TextStyle _outfit(
    double size,
    FontWeight weight,
    double lineHeight, {
    double letterSpacing = 0,
    Color color = AppColors.pureWhite,
  }) {
    return GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      height: lineHeight / size,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle _dmSans(
    double size,
    FontWeight weight,
    double lineHeight, {
    double letterSpacing = 0,
    Color color = AppColors.pureWhite,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      height: lineHeight / size,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// Cached dark theme instance so it is built only once.
  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.midnightNavy,
    canvasColor: AppColors.midnightNavy,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.electricViolet,
      onPrimary: AppColors.pureWhite,
      primaryContainer: AppColors.neonPurple,
      onPrimaryContainer: AppColors.midnightNavy,
      secondary: AppColors.softLavender,
      onSecondary: AppColors.midnightNavy,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.softLavender,
      tertiary: AppColors.neonPurple,
      onTertiary: AppColors.midnightNavy,
      tertiaryContainer: AppColors.tertiaryContainer,
      onTertiaryContainer: AppColors.softLavender,
      error: AppColors.errorDark,
      onError: AppColors.onErrorDark,
      errorContainer: AppColors.errorContainerDark,
      onErrorContainer: AppColors.onErrorContainerDark,
      surface: AppColors.midnightNavy,
      onSurface: AppColors.pureWhite,
      surfaceContainerLowest: AppColors.cardBlue,
      surfaceContainerLow: AppColors.deepNavy,
      surfaceContainer: AppColors.cardBlue,
      surfaceContainerHigh: AppColors.surfaceBright,
      surfaceContainerHighest: AppColors.surfaceHighest,
      onSurfaceVariant: AppColors.mutedText,
      outline: AppColors.mutedText,
      outlineVariant: AppColors.outlineVariant,
      inverseSurface: AppColors.pureWhite,
      onInverseSurface: AppColors.midnightNavy,
      inversePrimary: AppColors.softLavender,
      shadow: AppColors.black,
      scrim: AppColors.black,
    ),

    // Typography: Outfit (headings) + DM Sans (body/labels)
    textTheme: TextTheme(
      displayLarge: _outfit(40, FontWeight.w700, 46, letterSpacing: -0.5),
      headlineLarge: _outfit(28, FontWeight.w700, 34, letterSpacing: -0.25),
      headlineMedium: _outfit(22, FontWeight.w600, 28, letterSpacing: -0.15),
      titleLarge: _outfit(18, FontWeight.w600, 24),
      titleMedium: _dmSans(16, FontWeight.w600, 22),
      bodyLarge: _dmSans(16, FontWeight.w400, 24),
      bodyMedium: _dmSans(14, FontWeight.w400, 20, color: AppColors.mutedText),
      bodySmall: _dmSans(
        12,
        FontWeight.w400,
        16,
        letterSpacing: 0.1,
        color: AppColors.mutedText,
      ),
      labelLarge: _dmSans(14, FontWeight.w600, 18, letterSpacing: 0.1),
      labelMedium: _dmSans(12, FontWeight.w600, 16, letterSpacing: 0.2),
      labelSmall: _dmSans(
        12,
        FontWeight.w600,
        14,
        letterSpacing: 0.3,
        color: AppColors.softLavender,
      ),
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.midnightNavy,
      foregroundColor: AppColors.pureWhite,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: _outfit(20, FontWeight.w600, 26),
    ),

    cardTheme: const CardThemeData(
      color: AppColors.cardBlue,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: _cardRadius,
        side: BorderSide(color: AppColors.outlineVariant, width: 1),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.electricViolet,
        foregroundColor: AppColors.pureWhite,
        disabledBackgroundColor: AppColors.surfaceBright,
        disabledForegroundColor: AppColors.mutedText,
        elevation: 0,
        minimumSize: const Size(double.infinity, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: _pillShape,
        textStyle: _dmSans(15, FontWeight.w600, 20, letterSpacing: 0.1),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.pureWhite,
        side: const BorderSide(color: AppColors.outlineVariant, width: 1.2),
        minimumSize: const Size(double.infinity, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: _pillShape,
        textStyle: _dmSans(15, FontWeight.w600, 20),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.softLavender,
        textStyle: _dmSans(14, FontWeight.w600, 18),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.deepNavy,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: _dmSans(14, FontWeight.w400, 20, color: AppColors.mutedText),
      labelStyle: _dmSans(14, FontWeight.w400, 20, color: AppColors.mutedText),
      floatingLabelStyle: _dmSans(
        13,
        FontWeight.w600,
        18,
        color: AppColors.softLavender,
      ),
      prefixIconColor: AppColors.mutedText,
      suffixIconColor: AppColors.mutedText,
      border: _inputBorder(AppColors.outlineVariant),
      enabledBorder: _inputBorder(AppColors.outlineVariant),
      focusedBorder: _inputBorder(AppColors.neonPurple, 1.5),
      errorBorder: _inputBorder(AppColors.errorDark),
      focusedErrorBorder: _inputBorder(AppColors.errorDark, 1.5),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.neonPurple;
        }
        return AppColors.transparent;
      }),
      checkColor: const WidgetStatePropertyAll(AppColors.pureWhite),
      side: const BorderSide(color: AppColors.mutedText),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.neonPurple,
      circularTrackColor: AppColors.cardBlue,
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceBright,
      contentTextStyle: _dmSans(14, FontWeight.w400, 20),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: _inputRadius),
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.outlineVariant,
      thickness: 1,
    ),
  );

  /// Helpers for tabular showtimes, seat codes, and ticket pricing
  static TextStyle monoMedium({Color color = AppColors.pureWhite}) {
    return GoogleFonts.ibmPlexMono(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 18 / 13,
      color: color,
    );
  }

  static TextStyle monoSmall({Color color = AppColors.mutedText}) {
    return GoogleFonts.ibmPlexMono(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      height: 14 / 12,
      letterSpacing: 0.2,
      color: color,
    );
  }
}
