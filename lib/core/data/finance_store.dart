import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/date_utils.dart';
import 'finance_models.dart';

const _storageKey = 'duitku_finance_state_v1';

class FinanceState {
  const FinanceState({
    required this.isLoading,
    required this.userName,
    required this.userEmail,
    required this.userPassword,
    this.userPhone = '',
    this.userJob = '',
    this.userBio = '',
    this.userAvatarBase64,
    this.userAvatarColorValue,
    required this.hasCompletedOnboarding,
    required this.isLoggedIn,
    required this.biometricEnabled,
    required this.themeMode,
    required this.wallets,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.goals,
  });

  final bool isLoading;
  final String userName;
  final String userEmail;
  final String userPassword;
  final String userPhone;
  final String userJob;
  final String userBio;
  final String? userAvatarBase64;
  final int? userAvatarColorValue;
  final bool hasCompletedOnboarding;
  final bool isLoggedIn;
  final bool biometricEnabled;
  final ThemeMode themeMode;
  final List<WalletItem> wallets;
  final List<CategoryItem> categories;
  final List<TransactionItem> transactions;
  final List<BudgetItem> budgets;
  final List<SavingGoalItem> goals;

  int get totalBalance =>
      wallets.fold(0, (sum, wallet) => sum + wallet.balance);

  int monthlyIncome(DateTime month) {
    final key = AppDateUtils.monthKey(month);
    return transactions
        .where(
          (t) =>
              t.type == TransactionType.income &&
              AppDateUtils.monthKey(t.date) == key,
        )
        .fold(0, (sum, t) => sum + t.amount);
  }

  int monthlyExpense(DateTime month) {
    final key = AppDateUtils.monthKey(month);
    return transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              AppDateUtils.monthKey(t.date) == key,
        )
        .fold(0, (sum, t) => sum + t.amount);
  }

  CategoryItem? findCategory(String id) {
    for (final cat in categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  WalletItem? findWallet(String id) {
    for (final wallet in wallets) {
      if (wallet.id == id) return wallet;
    }
    return null;
  }

  FinanceState copyWith({
    bool? isLoading,
    String? userName,
    String? userEmail,
    String? userPassword,
    String? userPhone,
    String? userJob,
    String? userBio,
    String? userAvatarBase64,
    bool clearAvatar = false,
    int? userAvatarColorValue,
    bool? hasCompletedOnboarding,
    bool? isLoggedIn,
    bool? biometricEnabled,
    ThemeMode? themeMode,
    List<WalletItem>? wallets,
    List<CategoryItem>? categories,
    List<TransactionItem>? transactions,
    List<BudgetItem>? budgets,
    List<SavingGoalItem>? goals,
  }) {
    return FinanceState(
      isLoading: isLoading ?? this.isLoading,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userPassword: userPassword ?? this.userPassword,
      userPhone: userPhone ?? this.userPhone,
      userJob: userJob ?? this.userJob,
      userBio: userBio ?? this.userBio,
      userAvatarBase64:
          clearAvatar ? null : (userAvatarBase64 ?? this.userAvatarBase64),
      userAvatarColorValue: userAvatarColorValue ?? this.userAvatarColorValue,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      themeMode: themeMode ?? this.themeMode,
      wallets: wallets ?? this.wallets,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      budgets: budgets ?? this.budgets,
      goals: goals ?? this.goals,
    );
  }
}

class FinanceNotifier extends Notifier<FinanceState> {
  @override
  FinanceState build() {
    Future.microtask(_loadFromStorage);
    return _seedState(isLoading: true);
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        final seeded = _seedState(isLoading: false);
        state = seeded;
        await _persist(seeded);
        return;
      }

      final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
      final themeName = jsonMap['themeMode'] as String? ?? 'system';
      final themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.system,
      );

      state = FinanceState(
        isLoading: false,
        userName: jsonMap['userName'] as String? ?? 'Akbar',
        userEmail: jsonMap['userEmail'] as String? ?? 'akbar@duitku.id',
        userPassword: jsonMap['userPassword'] as String? ?? '123456',
        userPhone: jsonMap['userPhone'] as String? ?? '',
        userJob: jsonMap['userJob'] as String? ?? '',
        userBio: jsonMap['userBio'] as String? ?? '',
        userAvatarBase64: jsonMap['userAvatarBase64'] as String?,
        userAvatarColorValue: jsonMap['userAvatarColorValue'] as int?,
        hasCompletedOnboarding:
            jsonMap['hasCompletedOnboarding'] as bool? ?? false,
        isLoggedIn: jsonMap['isLoggedIn'] as bool? ?? false,
        biometricEnabled: jsonMap['biometricEnabled'] as bool? ?? true,
        themeMode: themeMode,
        wallets: (jsonMap['wallets'] as List<dynamic>? ?? [])
            .map((e) => WalletItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        categories: (jsonMap['categories'] as List<dynamic>? ?? [])
            .map((e) => CategoryItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        transactions: (jsonMap['transactions'] as List<dynamic>? ?? [])
            .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date)),
        budgets: (jsonMap['budgets'] as List<dynamic>? ?? [])
            .map((e) => BudgetItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        goals: (jsonMap['goals'] as List<dynamic>? ?? [])
            .map((e) => SavingGoalItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      state = _seedState(isLoading: false);
    }
  }

  Future<void> _persist(FinanceState next) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'userName': next.userName,
      'userEmail': next.userEmail,
      'userPassword': next.userPassword,
      'userPhone': next.userPhone,
      'userJob': next.userJob,
      'userBio': next.userBio,
      'userAvatarBase64': next.userAvatarBase64,
      'userAvatarColorValue': next.userAvatarColorValue,
      'hasCompletedOnboarding': next.hasCompletedOnboarding,
      'isLoggedIn': next.isLoggedIn,
      'biometricEnabled': next.biometricEnabled,
      'themeMode': next.themeMode.name,
      'wallets': next.wallets.map((w) => w.toJson()).toList(),
      'categories': next.categories.map((c) => c.toJson()).toList(),
      'transactions': next.transactions.map((t) => t.toJson()).toList(),
      'budgets': next.budgets.map((b) => b.toJson()).toList(),
      'goals': next.goals.map((g) => g.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  Future<void> addTransaction({
    required TransactionType type,
    required int amount,
    required String categoryId,
    required String walletId,
    String? toWalletId,
    required DateTime date,
    required String note,
  }) async {
    final tx = TransactionItem(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      amount: amount,
      categoryId: categoryId,
      walletId: walletId,
      toWalletId: toWalletId,
      date: date,
      note: note.trim(),
    );

    final updatedWallets = _applyWalletDelta(state.wallets, tx, reverse: false);
    final updatedTransactions = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    final next = state.copyWith(
      wallets: updatedWallets,
      transactions: updatedTransactions,
    );
    state = next;
    await _persist(next);
  }

  Future<void> deleteTransaction(String id) async {
    TransactionItem? target;
    for (final tx in state.transactions) {
      if (tx.id == id) {
        target = tx;
        break;
      }
    }
    if (target == null) return;

    final updatedWallets =
        _applyWalletDelta(state.wallets, target, reverse: true);
    final updatedTransactions =
        state.transactions.where((t) => t.id != id).toList();

    final next = state.copyWith(
      wallets: updatedWallets,
      transactions: updatedTransactions,
    );
    state = next;
    await _persist(next);
  }

  Future<void> restoreTransaction(TransactionItem tx) async {
    final updatedWallets = _applyWalletDelta(state.wallets, tx, reverse: false);
    final updatedTransactions = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    final next = state.copyWith(
      wallets: updatedWallets,
      transactions: updatedTransactions,
    );
    state = next;
    await _persist(next);
  }

  Future<void> updateTransaction(TransactionItem updated) async {
    TransactionItem? existing;
    for (final tx in state.transactions) {
      if (tx.id == updated.id) {
        existing = tx;
        break;
      }
    }
    if (existing == null) return;

    // Balikkan efek saldo transaksi lama, lalu terapkan saldo transaksi baru
    var wallets = _applyWalletDelta(state.wallets, existing, reverse: true);
    wallets = _applyWalletDelta(wallets, updated, reverse: false);

    final updatedTransactions = state.transactions
        .map((t) => t.id == updated.id ? updated : t)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final next = state.copyWith(
      wallets: wallets,
      transactions: updatedTransactions,
    );
    state = next;
    await _persist(next);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final next = state.copyWith(themeMode: mode);
    state = next;
    await _persist(next);
  }

  Future<void> setUserName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final next = state.copyWith(userName: trimmed);
    state = next;
    await _persist(next);
  }

  Future<void> upsertBudget({
    required String categoryId,
    required String monthKey,
    required int limitAmount,
  }) async {
    final existingIndex = state.budgets.indexWhere(
      (b) => b.categoryId == categoryId && b.monthKey == monthKey,
    );

    final updated = [...state.budgets];
    if (existingIndex >= 0) {
      updated[existingIndex] = updated[existingIndex].copyWith(
        limitAmount: limitAmount,
      );
    } else {
      updated.add(
        BudgetItem(
          id: 'b_${DateTime.now().microsecondsSinceEpoch}',
          categoryId: categoryId,
          monthKey: monthKey,
          limitAmount: limitAmount,
        ),
      );
    }

    final next = state.copyWith(budgets: updated);
    state = next;
    await _persist(next);
  }

  Future<void> deleteBudget(String id) async {
    final updated = state.budgets.where((b) => b.id != id).toList();
    final next = state.copyWith(budgets: updated);
    state = next;
    await _persist(next);
  }

  Future<void> addGoal({
    required String name,
    required String iconKey,
    required int targetAmount,
    required DateTime deadline,
  }) async {
    final goal = SavingGoalItem(
      id: 'g_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      iconKey: iconKey,
      targetAmount: targetAmount,
      savedAmount: 0,
      deadline: deadline,
      entries: const [],
    );

    final next = state.copyWith(goals: [goal, ...state.goals]);
    state = next;
    await _persist(next);
  }

  Future<void> deleteGoal(String id) async {
    final updated = state.goals.where((g) => g.id != id).toList();
    final next = state.copyWith(goals: updated);
    state = next;
    await _persist(next);
  }

  Future<void> addGoalEntry({
    required String goalId,
    required int amount,
    required bool isDeposit,
    required String note,
  }) async {
    final entry = GoalEntryItem(
      id: 'ge_${DateTime.now().microsecondsSinceEpoch}',
      amount: amount,
      isDeposit: isDeposit,
      date: DateTime.now(),
      note: note.trim(),
    );

    final updatedGoals = state.goals.map((g) {
      if (g.id != goalId) return g;
      final nextSaved = isDeposit
          ? g.savedAmount + amount
          : (g.savedAmount - amount).clamp(0, g.savedAmount);
      return g.copyWith(
        savedAmount: nextSaved,
        entries: [entry, ...g.entries],
      );
    }).toList();

    final next = state.copyWith(goals: updatedGoals);
    state = next;
    await _persist(next);
  }

  Future<WalletItem> addWallet({
    required String name,
    required int balance,
    required String iconKey,
    int? colorValue,
  }) async {
    final wallet = WalletItem(
      id: 'w_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      balance: balance,
      iconKey: iconKey,
      colorValue: colorValue,
    );
    final next = state.copyWith(wallets: [...state.wallets, wallet]);
    state = next;
    await _persist(next);
    return wallet;
  }

  Future<void> resetToSeedData() async {
    final seeded = _seedState(isLoading: false);
    state = seeded;
    await _persist(seeded);
  }

  Future<void> completeOnboarding() async {
    final next = state.copyWith(hasCompletedOnboarding: true);
    state = next;
    await _persist(next);
  }

  Future<void> registerAccount({
    required String name,
    required String identifier,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanIdentifier = identifier.trim();

    final next = state.copyWith(
      hasCompletedOnboarding: true,
      isLoggedIn: true,
      userName: cleanName.isNotEmpty ? cleanName : state.userName,
      userEmail: cleanIdentifier,
      userPassword: password,
    );
    state = next;
    await _persist(next);
  }

  /// Mengembalikan null jika login berhasil, atau pesan error jika kredensial salah.
  Future<String?> loginWithCredentials({
    required String identifier,
    required String password,
  }) async {
    final cleanIdentifier = identifier.trim().toLowerCase();
    final savedEmail = state.userEmail.trim().toLowerCase();

    if (cleanIdentifier != savedEmail || password != state.userPassword) {
      return 'Email/No. HP atau kata sandi salah. (Akun default: ${state.userEmail} / ${state.userPassword})';
    }

    final next = state.copyWith(
      hasCompletedOnboarding: true,
      isLoggedIn: true,
    );
    state = next;
    await _persist(next);
    return null;
  }

  Future<void> loginWithBiometric() async {
    final next = state.copyWith(
      hasCompletedOnboarding: true,
      isLoggedIn: true,
    );
    state = next;
    await _persist(next);
  }

  Future<void> updatePassword(String newPassword) async {
    final next = state.copyWith(userPassword: newPassword);
    state = next;
    await _persist(next);
  }

  Future<void> updateProfile({
    required String userName,
    required String userEmail,
    required String userPhone,
    required String userJob,
    required String userBio,
    String? userAvatarBase64,
    bool clearAvatar = false,
    int? userAvatarColorValue,
  }) async {
    final cleanName = userName.trim();
    final cleanEmail = userEmail.trim();
    final next = state.copyWith(
      userName: cleanName.isNotEmpty ? cleanName : state.userName,
      userEmail: cleanEmail.isNotEmpty ? cleanEmail : state.userEmail,
      userPhone: userPhone.trim(),
      userJob: userJob.trim(),
      userBio: userBio.trim(),
      userAvatarBase64: userAvatarBase64,
      clearAvatar: clearAvatar,
      userAvatarColorValue: userAvatarColorValue,
    );
    state = next;
    await _persist(next);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final next = state.copyWith(biometricEnabled: enabled);
    state = next;
    await _persist(next);
  }

  Future<void> logout() async {
    final next = state.copyWith(isLoggedIn: false);
    state = next;
    await _persist(next);
  }

  List<WalletItem> _applyWalletDelta(
    List<WalletItem> wallets,
    TransactionItem tx, {
    required bool reverse,
  }) {
    final factor = reverse ? -1 : 1;
    return wallets.map((w) {
      if (tx.type == TransactionType.expense && w.id == tx.walletId) {
        return w.copyWith(balance: w.balance - tx.amount * factor);
      }
      if (tx.type == TransactionType.income && w.id == tx.walletId) {
        return w.copyWith(balance: w.balance + tx.amount * factor);
      }
      if (tx.type == TransactionType.transfer) {
        if (w.id == tx.walletId) {
          return w.copyWith(balance: w.balance - tx.amount * factor);
        }
        if (w.id == tx.toWalletId) {
          return w.copyWith(balance: w.balance + tx.amount * factor);
        }
      }
      return w;
    }).toList();
  }

  FinanceState _seedState({required bool isLoading}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monthKey = AppDateUtils.monthKey(now);

    final wallets = const [
      WalletItem(
        id: 'w_main',
        name: 'Dompet Utama (BCA)',
        balance: 8450000,
        iconKey: 'account_balance',
      ),
      WalletItem(
        id: 'w_ewallet',
        name: 'Dompet Digital',
        balance: 1850000,
        iconKey: 'wallet',
      ),
      WalletItem(
        id: 'w_cash',
        name: 'Uang Tunai',
        balance: 2150000,
        iconKey: 'payments',
      ),
    ];

    final transactions = [
      TransactionItem(
        id: 'tx_1',
        type: TransactionType.expense,
        amount: 35000,
        categoryId: 'cat_food',
        walletId: 'w_main',
        date: today.add(const Duration(hours: 12, minutes: 45)),
        note: 'Makan Siang - Warteg Bu Kris',
      ),
      TransactionItem(
        id: 'tx_2',
        type: TransactionType.expense,
        amount: 45000,
        categoryId: 'cat_entertainment',
        walletId: 'w_ewallet',
        date: today.add(const Duration(hours: 9, minutes: 15)),
        note: 'Kopi & Cemilan',
      ),
      TransactionItem(
        id: 'tx_3',
        type: TransactionType.income,
        amount: 8000000,
        categoryId: 'cat_salary',
        walletId: 'w_main',
        date: today.add(const Duration(hours: 8)),
        note: 'Gaji Bulanan - PT Teknologi Maju',
      ),
      TransactionItem(
        id: 'tx_4',
        type: TransactionType.expense,
        amount: 620000,
        categoryId: 'cat_shopping',
        walletId: 'w_main',
        date: today.add(const Duration(hours: 10, minutes: 30)),
        note: 'Belanja Bulanan - Supermarket',
      ),
      TransactionItem(
        id: 'tx_5',
        type: TransactionType.expense,
        amount: 250000,
        categoryId: 'cat_bills',
        walletId: 'w_ewallet',
        date: today.add(const Duration(hours: 11, minutes: 15)),
        note: 'Tagihan Listrik PLN',
      ),
      TransactionItem(
        id: 'tx_6',
        type: TransactionType.expense,
        amount: 120000,
        categoryId: 'cat_transport',
        walletId: 'w_ewallet',
        date: today.subtract(const Duration(days: 4, hours: -18)),
        note: 'Isi Bensin & Parkir',
      ),
      TransactionItem(
        id: 'tx_7',
        type: TransactionType.expense,
        amount: 185000,
        categoryId: 'cat_food',
        walletId: 'w_cash',
        date: today.subtract(const Duration(days: 5, hours: -19)),
        note: 'Makan Malam Keluarga',
      ),
    ];

    final budgets = [
      BudgetItem(
        id: 'b_food',
        categoryId: 'cat_food',
        monthKey: monthKey,
        limitAmount: 1500000,
      ),
      BudgetItem(
        id: 'b_shopping',
        categoryId: 'cat_shopping',
        monthKey: monthKey,
        limitAmount: 800000,
      ),
      BudgetItem(
        id: 'b_bills',
        categoryId: 'cat_bills',
        monthKey: monthKey,
        limitAmount: 500000,
      ),
      BudgetItem(
        id: 'b_transport',
        categoryId: 'cat_transport',
        monthKey: monthKey,
        limitAmount: 400000,
      ),
    ];

    final goals = [
      SavingGoalItem(
        id: 'g_emergency',
        name: 'Dana Darurat',
        iconKey: 'shield',
        targetAmount: 20000000,
        savedAmount: 12500000,
        deadline: now.add(const Duration(days: 120)),
        entries: [
          GoalEntryItem(
            id: 'ge_1',
            amount: 2500000,
            isDeposit: true,
            date: today.subtract(const Duration(days: 5)),
            note: 'Sisihan gaji bulan ini',
          ),
        ],
      ),
      SavingGoalItem(
        id: 'g_laptop',
        name: 'MacBook Pro Baru',
        iconKey: 'laptop',
        targetAmount: 18000000,
        savedAmount: 7200000,
        deadline: now.add(const Duration(days: 180)),
        entries: [
          GoalEntryItem(
            id: 'ge_2',
            amount: 1200000,
            isDeposit: true,
            date: today.subtract(const Duration(days: 10)),
            note: 'Bonus proyek freelance',
          ),
        ],
      ),
    ];

    return FinanceState(
      isLoading: isLoading,
      userName: 'Akbar',
      userEmail: 'akbar@duitku.id',
      userPassword: '123456',
      hasCompletedOnboarding: false,
      isLoggedIn: false,
      biometricEnabled: true,
      themeMode: ThemeMode.system,
      wallets: wallets,
      categories: CategoryIcons.defaultCategories(),
      transactions: transactions,
      budgets: budgets,
      goals: goals,
    );
  }
}

final financeProvider = NotifierProvider<FinanceNotifier, FinanceState>(
  FinanceNotifier.new,
);
