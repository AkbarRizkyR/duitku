import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

enum TransactionType { expense, income, transfer }

class WalletItem {
  const WalletItem({
    required this.id,
    required this.name,
    required this.balance,
    required this.iconKey,
    this.colorValue,
  });

  final String id;
  final String name;
  final int balance;
  final String iconKey;
  final int? colorValue;

  Color? get color => colorValue != null ? Color(colorValue!) : null;

  WalletItem copyWith({
    String? id,
    String? name,
    int? balance,
    String? iconKey,
    int? colorValue,
  }) {
    return WalletItem(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'balance': balance,
        'iconKey': iconKey,
        if (colorValue != null) 'colorValue': colorValue,
      };

  factory WalletItem.fromJson(Map<String, dynamic> json) => WalletItem(
        id: json['id'] as String,
        name: json['name'] as String,
        balance: json['balance'] as int,
        iconKey: json['iconKey'] as String? ?? 'wallet',
        colorValue: json['colorValue'] as int?,
      );
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.shortName,
    required this.type,
    required this.iconKey,
    required this.colorValue,
  });

  final String id;
  final String name;
  final String shortName;
  final TransactionType type;
  final String iconKey;
  final int colorValue;

  Color get color => Color(colorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'type': type.name,
        'iconKey': iconKey,
        'colorValue': colorValue,
      };

  factory CategoryItem.fromJson(Map<String, dynamic> json) => CategoryItem(
        id: json['id'] as String,
        name: json['name'] as String,
        shortName: json['shortName'] as String,
        type: TransactionType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => TransactionType.expense,
        ),
        iconKey: json['iconKey'] as String,
        colorValue: json['colorValue'] as int,
      );
}

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.walletId,
    this.toWalletId,
    required this.date,
    required this.note,
  });

  final String id;
  final TransactionType type;
  final int amount;
  final String categoryId;
  final String walletId;
  final String? toWalletId;
  final DateTime date;
  final String note;

  TransactionItem copyWith({
    String? id,
    TransactionType? type,
    int? amount,
    String? categoryId,
    String? walletId,
    String? toWalletId,
    DateTime? date,
    String? note,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      toWalletId: toWalletId ?? this.toWalletId,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'walletId': walletId,
        'toWalletId': toWalletId,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory TransactionItem.fromJson(Map<String, dynamic> json) => TransactionItem(
        id: json['id'] as String,
        type: TransactionType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => TransactionType.expense,
        ),
        amount: json['amount'] as int,
        categoryId: json['categoryId'] as String,
        walletId: json['walletId'] as String,
        toWalletId: json['toWalletId'] as String?,
        date: DateTime.parse(json['date'] as String),
        note: json['note'] as String? ?? '',
      );
}

class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.categoryId,
    required this.monthKey,
    required this.limitAmount,
  });

  final String id;
  final String categoryId;
  final String monthKey;
  final int limitAmount;

  BudgetItem copyWith({
    String? id,
    String? categoryId,
    String? monthKey,
    int? limitAmount,
  }) {
    return BudgetItem(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      monthKey: monthKey ?? this.monthKey,
      limitAmount: limitAmount ?? this.limitAmount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'monthKey': monthKey,
        'limitAmount': limitAmount,
      };

  factory BudgetItem.fromJson(Map<String, dynamic> json) => BudgetItem(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String,
        monthKey: json['monthKey'] as String,
        limitAmount: json['limitAmount'] as int,
      );
}

class GoalEntryItem {
  const GoalEntryItem({
    required this.id,
    required this.amount,
    required this.isDeposit,
    required this.date,
    required this.note,
  });

  final String id;
  final int amount;
  final bool isDeposit;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'isDeposit': isDeposit,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory GoalEntryItem.fromJson(Map<String, dynamic> json) => GoalEntryItem(
        id: json['id'] as String,
        amount: json['amount'] as int,
        isDeposit: json['isDeposit'] as bool? ?? true,
        date: DateTime.parse(json['date'] as String),
        note: json['note'] as String? ?? '',
      );
}

class SavingGoalItem {
  const SavingGoalItem({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.targetAmount,
    required this.savedAmount,
    required this.deadline,
    required this.entries,
  });

  final String id;
  final String name;
  final String iconKey;
  final int targetAmount;
  final int savedAmount;
  final DateTime deadline;
  final List<GoalEntryItem> entries;

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  SavingGoalItem copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? targetAmount,
    int? savedAmount,
    DateTime? deadline,
    List<GoalEntryItem>? entries,
  }) {
    return SavingGoalItem(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      deadline: deadline ?? this.deadline,
      entries: entries ?? this.entries,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'targetAmount': targetAmount,
        'savedAmount': savedAmount,
        'deadline': deadline.toIso8601String(),
        'entries': entries.map((e) => e.toJson()).toList(),
      };

  factory SavingGoalItem.fromJson(Map<String, dynamic> json) => SavingGoalItem(
        id: json['id'] as String,
        name: json['name'] as String,
        iconKey: json['iconKey'] as String? ?? 'savings',
        targetAmount: json['targetAmount'] as int,
        savedAmount: json['savedAmount'] as int,
        deadline: DateTime.parse(json['deadline'] as String),
        entries: (json['entries'] as List<dynamic>? ?? [])
            .map((e) => GoalEntryItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CategoryIcons {
  const CategoryIcons._();

  static IconData resolve(String key) {
    switch (key) {
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'directions_car':
        return Icons.directions_car_rounded;
      case 'shopping_bag':
        return Icons.shopping_bag_rounded;
      case 'bolt':
        return Icons.bolt_rounded;
      case 'movie':
        return Icons.local_cafe_rounded;
      case 'local_cafe':
        return Icons.local_cafe_rounded;
      case 'medical_services':
        return Icons.medical_services_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'payments':
        return Icons.payments_rounded;
      case 'work':
        return Icons.work_rounded;
      case 'card_giftcard':
        return Icons.card_giftcard_rounded;
      case 'sync_alt':
        return Icons.sync_alt_rounded;
      case 'flight':
        return Icons.flight_takeoff_rounded;
      case 'laptop':
        return Icons.laptop_mac_rounded;
      case 'shield':
        return Icons.shield_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'savings':
        return Icons.savings_rounded;
      case 'account_balance':
        return Icons.account_balance_rounded;
      case 'ewallet':
        return Icons.qr_code_2_rounded;
      case 'smartphone':
        return Icons.smartphone_rounded;
      case 'contactless':
        return Icons.contactless_rounded;
      case 'credit_card':
        return Icons.credit_card_rounded;
      case 'trending_up':
        return Icons.trending_up_rounded;
      case 'diamond':
        return Icons.diamond_outlined;
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  static String walletTypeLabel(String iconKey) {
    return switch (iconKey) {
      'account_balance' => 'Bank',
      'ewallet' || 'smartphone' => 'E-Money',
      'payments' => 'Tunai',
      'credit_card' || 'contactless' => 'Kartu',
      'trending_up' || 'diamond' => 'Investasi',
      'savings' => 'Tabungan',
      _ => 'Dompet',
    };
  }

  static List<CategoryItem> defaultCategories() => [
        CategoryItem(
          id: 'cat_food',
          name: 'Makan & Minum',
          shortName: 'Makan',
          type: TransactionType.expense,
          iconKey: 'restaurant',
          colorValue: AppColors.categoryFood.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_transport',
          name: 'Transportasi',
          shortName: 'Transport',
          type: TransactionType.expense,
          iconKey: 'directions_car',
          colorValue: AppColors.categoryTransport.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_shopping',
          name: 'Belanja Harian',
          shortName: 'Belanja',
          type: TransactionType.expense,
          iconKey: 'shopping_bag',
          colorValue: AppColors.categoryShopping.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_bills',
          name: 'Tagihan & Utilitas',
          shortName: 'Tagihan',
          type: TransactionType.expense,
          iconKey: 'bolt',
          colorValue: AppColors.categoryBills.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_entertainment',
          name: 'Hiburan',
          shortName: 'Hiburan',
          type: TransactionType.expense,
          iconKey: 'movie',
          colorValue: AppColors.categoryEntertainment.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_health',
          name: 'Kesehatan',
          shortName: 'Kesehatan',
          type: TransactionType.expense,
          iconKey: 'medical_services',
          colorValue: AppColors.categoryHealth.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_education',
          name: 'Pendidikan',
          shortName: 'Pendidikan',
          type: TransactionType.expense,
          iconKey: 'school',
          colorValue: AppColors.categoryEducation.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_other',
          name: 'Lain-lain',
          shortName: 'Lainnya',
          type: TransactionType.expense,
          iconKey: 'more_horiz',
          colorValue: AppColors.categoryOther.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_salary',
          name: 'Gaji Bulanan',
          shortName: 'Gaji',
          type: TransactionType.income,
          iconKey: 'payments',
          colorValue: AppColors.categorySalary.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_freelance',
          name: 'Freelance & Bonus',
          shortName: 'Freelance',
          type: TransactionType.income,
          iconKey: 'work',
          colorValue: AppColors.categoryHealth.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_gift',
          name: 'Hadiah & Lainnya',
          shortName: 'Hadiah',
          type: TransactionType.income,
          iconKey: 'card_giftcard',
          colorValue: AppColors.categoryTransport.toARGB32(),
        ),
        CategoryItem(
          id: 'cat_transfer',
          name: 'Transfer Antar Dompet',
          shortName: 'Transfer',
          type: TransactionType.transfer,
          iconKey: 'sync_alt',
          colorValue: AppColors.saving.toARGB32(),
        ),
      ];
}
