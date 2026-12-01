import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  const AppTypography._();

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextTheme buildTextTheme({
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    return TextTheme(
      displayLarge: GoogleFonts.plusJakartaSans(
        fontSize: 36,
        height: 44 / 36,
        letterSpacing: -1.1,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        fontFeatures: tabularFigures,
      ),
      displayMedium: GoogleFonts.plusJakartaSans(
        fontSize: 28,
        height: 36 / 28,
        letterSpacing: -0.7,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        fontFeatures: tabularFigures,
      ),
      displaySmall: GoogleFonts.plusJakartaSans(
        fontSize: 24,
        height: 32 / 24,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        fontFeatures: tabularFigures,
      ),
      headlineLarge: GoogleFonts.plusJakartaSans(
        fontSize: 24,
        height: 32 / 24,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
      headlineSmall: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        height: 24 / 18,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 20,
        height: 28 / 20,
        letterSpacing: -0.35,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        height: 22 / 15,
        letterSpacing: -0.15,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      titleSmall: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: primaryColor,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 18 / 12,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      labelMedium: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      labelSmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: secondaryColor,
      ),
    );
  }
}
