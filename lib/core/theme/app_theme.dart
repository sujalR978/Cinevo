import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final baseTextTheme = ThemeData(brightness: Brightness.dark).textTheme;

    return ThemeData(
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
        displayLarge: GoogleFonts.outfit(
          fontSize: 40,
          fontWeight: FontWeight.w700,
          height: 46 / 40,
          letterSpacing: -0.5,
          color: AppColors.pureWhite,
        ),
        headlineLarge: GoogleFonts.outfit(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          height: 34 / 28,
          letterSpacing: -0.25,
          color: AppColors.pureWhite,
        ),
        headlineMedium: GoogleFonts.outfit(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          height: 28 / 22,
          letterSpacing: -0.15,
          color: AppColors.pureWhite,
        ),
        titleLarge: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          height: 24 / 18,
          color: AppColors.pureWhite,
        ),
        titleMedium: GoogleFonts.dmSans(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 22 / 16,
          color: AppColors.pureWhite,
        ),
        bodyLarge: GoogleFonts.dmSans(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 24 / 16,
          color: AppColors.pureWhite,
        ),
        bodyMedium: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 20 / 14,
          color: AppColors.mutedText,
        ),
        bodySmall: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 16 / 12,
          letterSpacing: 0.1,
          color: AppColors.mutedText,
        ),
        labelLarge: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 18 / 14,
          letterSpacing: 0.1,
          color: AppColors.pureWhite,
        ),
        labelMedium: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 16 / 12,
          letterSpacing: 0.2,
          color: AppColors.pureWhite,
        ),
        labelSmall: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 14 / 12,
          letterSpacing: 0.3,
          color: AppColors.softLavender,
        ),
      ),
      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.midnightNavy,
        foregroundColor: AppColors.pureWhite,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.pureWhite,
        ),
      ),

      // Card (20px xl rounded corners)
      cardTheme: CardThemeData(
        color: AppColors.cardBlue,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.outlineVariant, width: 1),
        ),
      ),

      // Primary Pill Buttons (9999px radius)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.electricViolet,
          foregroundColor: AppColors.pureWhite,
          disabledBackgroundColor: AppColors.surfaceBright,
          disabledForegroundColor: AppColors.mutedText,
          elevation: 0,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.pureWhite,
          side: const BorderSide(color: AppColors.outlineVariant, width: 1.2),
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.softLavender,
          textStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Text Inputs (12px md corners)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.deepNavy,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: GoogleFonts.dmSans(color: AppColors.mutedText, fontSize: 14),
        labelStyle: GoogleFonts.dmSans(
          color: AppColors.mutedText,
          fontSize: 14,
        ),
        floatingLabelStyle: GoogleFonts.dmSans(
          color: AppColors.softLavender,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: AppColors.mutedText,
        suffixIconColor: AppColors.mutedText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.neonPurple, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.errorDark),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.errorDark, width: 1.5),
        ),
      ),

      // SnackBar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceBright,
        contentTextStyle: GoogleFonts.dmSans(
          color: AppColors.pureWhite,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: AppColors.outlineVariant,
        thickness: 1,
      ),
    );
  }

  /// Helper for tabular showtimes, seat codes, and ticket pricing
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
