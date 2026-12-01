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
    // Hindari GoogleFonts.interTextTheme() karena mengembalikan TextTheme dari package:material_ui,
    // sedangkan ThemeData membutuhkan TextTheme dari package:flutter/material.dart.
    final baseStyle = GoogleFonts.inter();
    return TextTheme(
      displayLarge: GoogleFonts.inter(
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        fontFeatures: tabularFigures,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        fontFeatures: tabularFigures,
      ),
      displaySmall: baseStyle,
      headlineLarge: baseStyle,
      headlineMedium: baseStyle,
      headlineSmall: baseStyle,
      titleLarge: GoogleFonts.inter(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      titleSmall: baseStyle,
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: primaryColor,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
      ),
      bodySmall: baseStyle,
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      labelMedium: baseStyle,
      labelSmall: GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: secondaryColor,
      ),
    );
  }
}
