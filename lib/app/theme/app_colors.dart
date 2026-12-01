import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Mode Terang
  static const Color primary = Color(0xFF0F9D8A);
  static const Color primaryDark = Color(0xFF0B7A6B);
  static const Color primaryContainer = Color(0xFFE0F5F2);
  static const Color income = Color(0xFF2E7D32);
  static const Color expense = Color(0xFFD32F2F);
  static const Color saving = Color(0xFF1976D2);
  static const Color warning = Color(0xFFF57C00);
  static const Color background = Color(0xFFF7F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFFE4E7EC);
  static const Color textPrimary = Color(0xFF101828);
  static const Color textSecondary = Color(0xFF667085);
  static const Color textDisabled = Color(0xFF98A2B3);

  // Mode Gelap
  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkPrimaryDark = Color(0xFF0F9D8A);
  static const Color darkPrimaryContainer = Color(0xFF12332F);
  static const Color darkIncome = Color(0xFF66BB6A);
  static const Color darkExpense = Color(0xFFEF5350);
  static const Color darkSaving = Color(0xFF64B5F6);
  static const Color darkWarning = Color(0xFFFFB74D);
  static const Color darkBackground = Color(0xFF0E1116);
  static const Color darkSurface = Color(0xFF171B22);
  static const Color darkOutline = Color(0xFF2A303A);
  static const Color darkTextPrimary = Color(0xFFF2F4F7);
  static const Color darkTextSecondary = Color(0xFF98A2B3);

  // Warna Kategori
  static const Color categoryFood = Color(0xFFF97316);
  static const Color categoryTransport = Color(0xFF3B82F6);
  static const Color categoryShopping = Color(0xFFEC4899);
  static const Color categoryBills = Color(0xFF8B5CF6);
  static const Color categoryEntertainment = Color(0xFFEAB308);
  static const Color categoryHealth = Color(0xFF14B8A6);
  static const Color categoryEducation = Color(0xFF6366F1);
  static const Color categorySalary = Color(0xFF22C55E);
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
  });

  final Color primaryDark;
  final Color income;
  final Color expense;
  final Color saving;
  final Color warning;
  final Color textSecondary;
  final Color textDisabled;

  static const light = AppSemanticColors(
    primaryDark: AppColors.primaryDark,
    income: AppColors.income,
    expense: AppColors.expense,
    saving: AppColors.saving,
    warning: AppColors.warning,
    textSecondary: AppColors.textSecondary,
    textDisabled: AppColors.textDisabled,
  );

  static const dark = AppSemanticColors(
    primaryDark: AppColors.darkPrimaryDark,
    income: AppColors.darkIncome,
    expense: AppColors.darkExpense,
    saving: AppColors.darkSaving,
    warning: AppColors.darkWarning,
    textSecondary: AppColors.darkTextSecondary,
    textDisabled: AppColors.textDisabled,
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
  }) {
    return AppSemanticColors(
      primaryDark: primaryDark ?? this.primaryDark,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      saving: saving ?? this.saving,
      warning: warning ?? this.warning,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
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
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
