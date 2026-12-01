import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Mode Terang — Modern Friendly Fintech (warm alabaster canvas + deep emerald)
  static const Color primary = Color(0xFF0B8767);
  static const Color primaryDark = Color(0xFF086950);
  static const Color primaryContainer = Color(0xFFE4F4EE);
  static const Color income = Color(0xFF12805C);
  static const Color expense = Color(0xFFD9423E);
  static const Color saving = Color(0xFF2B6CB0);
  static const Color warning = Color(0xFFD97706);
  static const Color background = Color(0xFFF6F6F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFEFEFE9);
  static const Color outline = Color(0xFFE5E5DF);
  static const Color textPrimary = Color(0xFF14171A);
  static const Color textSecondary = Color(0xFF626B74);
  static const Color textDisabled = Color(0xFF9AA3AC);

  // Hero card (saldo & ringkasan tabungan) — deep forest ink
  static const Color heroSurface = Color(0xFF11241E);
  static const Color heroOnSurface = Color(0xFFF8FAF9);
  static const Color heroMuted = Color(0xFFA7B8B1);
  static const Color heroDivider = Color(0xFF233B33);

  // Mode Gelap — Deep warm obsidian
  static const Color darkPrimary = Color(0xFF34D399);
  static const Color darkPrimaryDark = Color(0xFF10B981);
  static const Color darkPrimaryContainer = Color(0xFF122C24);
  static const Color darkIncome = Color(0xFF4ADE80);
  static const Color darkExpense = Color(0xFFF87171);
  static const Color darkSaving = Color(0xFF60A5FA);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkBackground = Color(0xFF0E1110);
  static const Color darkSurface = Color(0xFF161B19);
  static const Color darkSurfaceSubtle = Color(0xFF1F2623);
  static const Color darkOutline = Color(0xFF27302C);
  static const Color darkTextPrimary = Color(0xFFF3F5F4);
  static const Color darkTextSecondary = Color(0xFF94A09B);
  static const Color darkHeroSurface = Color(0xFF142822);

  // Warna Kategori — sedikit lebih hangat & seimbang
  static const Color categoryFood = Color(0xFFEA580C);
  static const Color categoryTransport = Color(0xFF2563EB);
  static const Color categoryShopping = Color(0xFFDB2777);
  static const Color categoryBills = Color(0xFF7C3AED);
  static const Color categoryEntertainment = Color(0xFFCA8A04);
  static const Color categoryHealth = Color(0xFF0D9488);
  static const Color categoryEducation = Color(0xFF4F46E5);
  static const Color categorySalary = Color(0xFF16A34A);
  static const Color categoryOther = Color(0xFF64748B);

  static const List<Color> categoryPalette = [
    categoryFood,
    categoryTransport,
    categoryShopping,
    categoryBills,
    categoryEntertainment,
    categoryHealth,
    categoryEducation,
    categorySalary,
    categoryOther,
  ];
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.primaryDark,
    required this.income,
    required this.expense,
    required this.saving,
    required this.warning,
    required this.textSecondary,
    required this.textDisabled,
    required this.surfaceSubtle,
    required this.heroSurface,
    required this.heroOnSurface,
    required this.heroMuted,
    required this.heroDivider,
  });

  final Color primaryDark;
  final Color income;
  final Color expense;
  final Color saving;
  final Color warning;
  final Color textSecondary;
  final Color textDisabled;
  final Color surfaceSubtle;
  final Color heroSurface;
  final Color heroOnSurface;
  final Color heroMuted;
  final Color heroDivider;

  static const light = AppSemanticColors(
    primaryDark: AppColors.primaryDark,
    income: AppColors.income,
    expense: AppColors.expense,
    saving: AppColors.saving,
    warning: AppColors.warning,
    textSecondary: AppColors.textSecondary,
    textDisabled: AppColors.textDisabled,
    surfaceSubtle: AppColors.surfaceSubtle,
    heroSurface: AppColors.heroSurface,
    heroOnSurface: AppColors.heroOnSurface,
    heroMuted: AppColors.heroMuted,
    heroDivider: AppColors.heroDivider,
  );

  static const dark = AppSemanticColors(
    primaryDark: AppColors.darkPrimaryDark,
    income: AppColors.darkIncome,
    expense: AppColors.darkExpense,
    saving: AppColors.darkSaving,
    warning: AppColors.darkWarning,
    textSecondary: AppColors.darkTextSecondary,
    textDisabled: AppColors.textDisabled,
    surfaceSubtle: AppColors.darkSurfaceSubtle,
    heroSurface: AppColors.darkHeroSurface,
    heroOnSurface: AppColors.heroOnSurface,
    heroMuted: AppColors.heroMuted,
    heroDivider: AppColors.heroDivider,
  );

  @override
  AppSemanticColors copyWith({
    Color? primaryDark,
    Color? income,
    Color? expense,
    Color? saving,
    Color? warning,
    Color? textSecondary,
    Color? textDisabled,
    Color? surfaceSubtle,
    Color? heroSurface,
    Color? heroOnSurface,
    Color? heroMuted,
    Color? heroDivider,
  }) {
    return AppSemanticColors(
      primaryDark: primaryDark ?? this.primaryDark,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      saving: saving ?? this.saving,
      warning: warning ?? this.warning,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      heroSurface: heroSurface ?? this.heroSurface,
      heroOnSurface: heroOnSurface ?? this.heroOnSurface,
      heroMuted: heroMuted ?? this.heroMuted,
      heroDivider: heroDivider ?? this.heroDivider,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      saving: Color.lerp(saving, other.saving, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroOnSurface: Color.lerp(heroOnSurface, other.heroOnSurface, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroDivider: Color.lerp(heroDivider, other.heroDivider, t)!,
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
