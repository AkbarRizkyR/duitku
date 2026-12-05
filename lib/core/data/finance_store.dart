import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/date_utils.dart';
import 'finance_models.dart';

const _prefsThemeKey = 'duitku_theme_mode';
const _prefsOnboardingKey = 'duitku_onboarding_done';
const _prefsBiometricKey = 'duitku_biometric_enabled';

class FinanceState {
  const FinanceState({
    required this.isLoading,
    required this.userName,
    required this.userEmail,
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
  SupabaseClient get _db => Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;
  bool get canLoginWithBiometric =>
      _db.auth.currentUser != null && state.biometricEnabled;

  @override
  FinanceState build() {
    Future.microtask(_bootstrap);
    return _emptyState(isLoading: true);
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final themeName = prefs.getString(_prefsThemeKey) ?? 'system';
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == themeName,
      orElse: () => ThemeMode.system,
    );
    final onboardingDone = prefs.getBool(_prefsOnboardingKey) ?? false;
    final biometricEnabled = prefs.getBool(_prefsBiometricKey) ?? false;

    final user = _db.auth.currentUser;
    if (user == null) {
      state = _emptyState(
        isLoading: false,
        themeMode: themeMode,
        hasCompletedOnboarding: onboardingDone,
        biometricEnabled: biometricEnabled,
      );
      return;
    }

    // Jika biometrik aktif, tahan di halaman login sampai user verifikasi Face ID / Sidik Jari
    if (biometricEnabled) {
      state = _emptyState(
        isLoading: false,
        themeMode: themeMode,
        hasCompletedOnboarding: true,
        isLoggedIn: false,
        biometricEnabled: true,
        userEmail: user.email ?? '',
      );
      return;
    }

    await _loadUserCloudData(
      user: user,
      themeMode: themeMode,
      hasCompletedOnboarding: true,
    );
  }

  Future<void> _loadUserCloudData({
    required User user,
    ThemeMode? themeMode,
    bool hasCompletedOnboarding = true,
  }) async {
    try {
      final profileRow = await _db
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final walletRows = await _db
          .from('wallets')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: true);

      final txRows = await _db
          .from('transactions')
          .select()
          .eq('user_id', user.id)
          .order('occurred_at', ascending: false);

      final budgetRows = await _db
          .from('budgets')
          .select()
          .eq('user_id', user.id);

      final goalRows = await _db
          .from('saving_goals')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      final entryRows = await _db
          .from('goal_entries')
          .select()
          .eq('user_id', user.id)
          .order('occurred_at', ascending: false);

      final entriesByGoal = <String, List<GoalEntryItem>>{};
      for (final row in entryRows) {
        final goalId = row['goal_id'] as String;
        entriesByGoal.putIfAbsent(goalId, () => []).add(
              GoalEntryItem(
                id: row['id'] as String,
                amount: (row['amount'] as num).toInt(),
                isDeposit: row['is_deposit'] as bool? ?? true,
                date: DateTime.parse(row['occurred_at'] as String).toLocal(),
                note: row['note'] as String? ?? '',
              ),
            );
      }

      final wallets = walletRows
          .map(
            (r) => WalletItem(
              id: r['id'] as String,
              name: r['name'] as String,
              balance: (r['balance'] as num).toInt(),
              iconKey: r['icon_key'] as String? ?? 'wallet',
              colorValue: r['color_value'] as int?,
            ),
          )
          .toList();

      final transactions = txRows
          .map(
            (r) => TransactionItem(
              id: r['id'] as String,
              type: TransactionType.values.firstWhere(
                (t) => t.name == r['type'],
                orElse: () => TransactionType.expense,
              ),
              amount: (r['amount'] as num).toInt(),
              categoryId: r['category_id'] as String,
              walletId: r['wallet_id'] as String,
              toWalletId: r['to_wallet_id'] as String?,
              date: DateTime.parse(r['occurred_at'] as String).toLocal(),
              note: r['note'] as String? ?? '',
            ),
          )
          .toList();

      final budgets = budgetRows
          .map(
            (r) => BudgetItem(
              id: r['id'] as String,
              categoryId: r['category_id'] as String,
              monthKey: r['month_key'] as String,
              limitAmount: (r['limit_amount'] as num).toInt(),
            ),
          )
          .toList();

      final goals = goalRows
          .map(
            (r) => SavingGoalItem(
              id: r['id'] as String,
              name: r['name'] as String,
              iconKey: r['icon_key'] as String? ?? 'savings',
              targetAmount: (r['target_amount'] as num).toInt(),
              savedAmount: (r['saved_amount'] as num).toInt(),
              deadline: DateTime.parse(r['deadline'] as String).toLocal(),
              entries: entriesByGoal[r['id'] as String] ?? const [],
            ),
          )
          .toList();

      final biometricEnabled = profileRow?['biometric_enabled'] as bool? ?? false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsBiometricKey, biometricEnabled);

      final fallbackName =
          (user.userMetadata?['full_name'] as String?)?.trim();
      state = FinanceState(
        isLoading: false,
        userName: (profileRow?['full_name'] as String?) ??
            (fallbackName != null && fallbackName.isNotEmpty
                ? fallbackName
                : 'Pengguna'),
        userEmail: (profileRow?['email'] as String?) ?? (user.email ?? ''),
        userPhone: profileRow?['phone'] as String? ?? '',
        userJob: profileRow?['job'] as String? ?? '',
        userBio: profileRow?['bio'] as String? ?? '',
        userAvatarBase64: profileRow?['avatar_url'] as String?,
        userAvatarColorValue: profileRow?['avatar_color'] as int?,
        hasCompletedOnboarding: hasCompletedOnboarding,
        isLoggedIn: true,
        biometricEnabled: biometricEnabled,
        themeMode: themeMode ?? state.themeMode,
        wallets: wallets,
        categories: CategoryIcons.defaultCategories(),
        transactions: transactions,
        budgets: budgets,
        goals: goals,
      );
    } catch (_) {
      state = _emptyState(
        isLoading: false,
        themeMode: themeMode ?? state.themeMode,
        hasCompletedOnboarding: hasCompletedOnboarding,
        isLoggedIn: true,
        userEmail: user.email ?? '',
      );
    }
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
    final uid = _uid;
    if (uid == null) return;

    final inserted = await _db
        .from('transactions')
        .insert({
          'user_id': uid,
          'type': type.name,
          'amount': amount,
          'category_id': categoryId,
          'wallet_id': walletId,
          'to_wallet_id': type == TransactionType.transfer ? toWalletId : null,
          'occurred_at': date.toUtc().toIso8601String(),
          'note': note.trim(),
        })
        .select()
        .single();

    final tx = TransactionItem(
      id: inserted['id'] as String,
      type: type,
      amount: amount,
      categoryId: categoryId,
      walletId: walletId,
      toWalletId: type == TransactionType.transfer ? toWalletId : null,
      date: date,
      note: note.trim(),
    );

    final updatedWallets = _applyWalletDelta(state.wallets, tx, reverse: false);
    await _syncWalletBalances(updatedWallets);

    final updatedTransactions = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    state = state.copyWith(
      wallets: updatedWallets,
      transactions: updatedTransactions,
    );
  }

  Future<void> deleteTransaction(String id) async {
    final uid = _uid;
    if (uid == null) return;

    TransactionItem? target;
    for (final tx in state.transactions) {
      if (tx.id == id) {
        target = tx;
        break;
      }
    }
    if (target == null) return;

    await _db
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('user_id', uid);

    final updatedWallets =
        _applyWalletDelta(state.wallets, target, reverse: true);
    await _syncWalletBalances(updatedWallets);

    final updatedTransactions =
        state.transactions.where((t) => t.id != id).toList();

    state = state.copyWith(
      wallets: updatedWallets,
      transactions: updatedTransactions,
    );
  }

  Future<void> restoreTransaction(TransactionItem tx) async {
    await addTransaction(
      type: tx.type,
      amount: tx.amount,
      categoryId: tx.categoryId,
      walletId: tx.walletId,
      toWalletId: tx.toWalletId,
      date: tx.date,
      note: tx.note,
    );
  }

  Future<void> updateTransaction(TransactionItem updated) async {
    final uid = _uid;
    if (uid == null) return;

    TransactionItem? previous;
    for (final tx in state.transactions) {
      if (tx.id == updated.id) {
        previous = tx;
        break;
      }
    }
    if (previous == null) return;

    await _db
        .from('transactions')
        .update({
          'type': updated.type.name,
          'amount': updated.amount,
          'category_id': updated.categoryId,
          'wallet_id': updated.walletId,
          'to_wallet_id':
              updated.type == TransactionType.transfer ? updated.toWalletId : null,
          'occurred_at': updated.date.toUtc().toIso8601String(),
          'note': updated.note.trim(),
        })
        .eq('id', updated.id)
        .eq('user_id', uid);

    var wallets = _applyWalletDelta(state.wallets, previous, reverse: true);
    wallets = _applyWalletDelta(wallets, updated, reverse: false);
    await _syncWalletBalances(wallets);

    final updatedList = state.transactions
        .map((tx) => tx.id == updated.id ? updated : tx)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    state = state.copyWith(
      wallets: wallets,
      transactions: updatedList,
    );
  }

  Future<void> upsertBudget({
    required String categoryId,
    required String monthKey,
    required int limitAmount,
  }) async {
    final uid = _uid;
    if (uid == null) return;

    final row = await _db
        .from('budgets')
        .upsert(
          {
            'user_id': uid,
            'category_id': categoryId,
            'month_key': monthKey,
            'limit_amount': limitAmount,
          },
          onConflict: 'user_id,category_id,month_key',
        )
        .select()
        .single();

    final item = BudgetItem(
      id: row['id'] as String,
      categoryId: categoryId,
      monthKey: monthKey,
      limitAmount: limitAmount,
    );

    final updated = [
      ...state.budgets.where(
        (b) => !(b.categoryId == categoryId && b.monthKey == monthKey),
      ),
      item,
    ];
    state = state.copyWith(budgets: updated);
  }

  Future<void> deleteBudget(String id) async {
    final uid = _uid;
    if (uid == null) return;
    await _db.from('budgets').delete().eq('id', id).eq('user_id', uid);
    state = state.copyWith(
      budgets: state.budgets.where((b) => b.id != id).toList(),
    );
  }

  Future<void> addGoal({
    required String name,
    required String iconKey,
    required int targetAmount,
    required DateTime deadline,
  }) async {
    final uid = _uid;
    if (uid == null) return;

    final row = await _db
        .from('saving_goals')
        .insert({
          'user_id': uid,
          'name': name.trim(),
          'icon_key': iconKey,
          'target_amount': targetAmount,
          'saved_amount': 0,
          'deadline': deadline.toUtc().toIso8601String(),
        })
        .select()
        .single();

    final goal = SavingGoalItem(
      id: row['id'] as String,
      name: name.trim(),
      iconKey: iconKey,
      targetAmount: targetAmount,
      savedAmount: 0,
      deadline: deadline,
      entries: const [],
    );

    state = state.copyWith(goals: [goal, ...state.goals]);
  }

  Future<void> deleteGoal(String id) async {
    final uid = _uid;
    if (uid == null) return;
    await _db.from('saving_goals').delete().eq('id', id).eq('user_id', uid);
    state = state.copyWith(
      goals: state.goals.where((g) => g.id != id).toList(),
    );
  }

  Future<void> addGoalEntry({
    required String goalId,
    required int amount,
    required bool isDeposit,
    required String note,
  }) async {
    final uid = _uid;
    if (uid == null) return;

    final now = DateTime.now();
    final row = await _db
        .from('goal_entries')
        .insert({
          'user_id': uid,
          'goal_id': goalId,
          'amount': amount,
          'is_deposit': isDeposit,
          'occurred_at': now.toUtc().toIso8601String(),
          'note': note.trim(),
        })
        .select()
        .single();

    final entry = GoalEntryItem(
      id: row['id'] as String,
      amount: amount,
      isDeposit: isDeposit,
      date: now,
      note: note.trim(),
    );

    int nextSaved = 0;
    final updatedGoals = state.goals.map((g) {
      if (g.id != goalId) return g;
      nextSaved = isDeposit
          ? g.savedAmount + amount
          : (g.savedAmount - amount).clamp(0, g.savedAmount);
      return g.copyWith(
        savedAmount: nextSaved,
        entries: [entry, ...g.entries],
      );
    }).toList();

    await _db
        .from('saving_goals')
        .update({'saved_amount': nextSaved})
        .eq('id', goalId)
        .eq('user_id', uid);

    state = state.copyWith(goals: updatedGoals);
  }

  Future<WalletItem> addWallet({
    required String name,
    required int balance,
    required String iconKey,
    int? colorValue,
  }) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Pengguna belum masuk.');
    }

    final row = await _db
        .from('wallets')
        .insert({
          'user_id': uid,
          'name': name.trim(),
          'balance': balance,
          'icon_key': iconKey,
          'color_value': colorValue,
        })
        .select()
        .single();

    final wallet = WalletItem(
      id: row['id'] as String,
      name: row['name'] as String,
      balance: (row['balance'] as num).toInt(),
      iconKey: row['icon_key'] as String? ?? iconKey,
      colorValue: row['color_value'] as int?,
    );
    state = state.copyWith(wallets: [...state.wallets, wallet]);
    return wallet;
  }

  Future<void> resetToEmptyData() async {
    final uid = _uid;
    if (uid != null) {
      await _db.from('goal_entries').delete().eq('user_id', uid);
      await _db.from('saving_goals').delete().eq('user_id', uid);
      await _db.from('budgets').delete().eq('user_id', uid);
      await _db.from('transactions').delete().eq('user_id', uid);
      await _db.from('wallets').delete().eq('user_id', uid);
    }

    state = state.copyWith(
      wallets: const [],
      transactions: const [],
      budgets: const [],
      goals: const [],
    );
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsOnboardingKey, true);
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsThemeKey, mode.name);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setUserName(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final uid = _uid;
    if (uid != null) {
      await _db
          .from('profiles')
          .update({'full_name': clean, 'updated_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', uid);
    }
    state = state.copyWith(userName: clean);
  }

  /// Mendaftarkan akun baru melalui Supabase Auth (password di-hash aman di server).
  /// Mengembalikan null jika berhasil, atau pesan error jika gagal.
  Future<String?> registerAccount({
    required String name,
    required String identifier,
    required String password,
    bool? biometricEnabled,
    String? initialWalletName,
    int initialWalletBalance = 0,
    String initialWalletIconKey = 'account_balance',
    int? initialWalletColorValue,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = identifier.trim().toLowerCase();

    try {
      final res = await _db.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'full_name': cleanName},
      );

      final user = res.user;
      if (user == null) {
        return 'Gagal mendaftar. Coba lagi.';
      }

      // Supabase mengembalikan identities kosong jika email sudah terdaftar
      if (user.identities != null && user.identities!.isEmpty) {
        return 'Email ini sudah terdaftar. Silakan masuk.';
      }

      if (res.session == null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_prefsOnboardingKey, true);
        state = state.copyWith(
          hasCompletedOnboarding: true,
          userEmail: cleanEmail,
        );
        return 'Akun dibuat! Cek email kamu untuk verifikasi lalu masuk.';
      }

      try {
        await _db.from('profiles').upsert({
          'id': user.id,
          'full_name': cleanName.isNotEmpty ? cleanName : 'Pengguna',
          'email': cleanEmail,
          'biometric_enabled': biometricEnabled ?? false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });

        if (initialWalletName != null && initialWalletName.trim().isNotEmpty) {
          await _db.from('wallets').insert({
            'user_id': user.id,
            'name': initialWalletName.trim(),
            'balance': initialWalletBalance,
            'icon_key': initialWalletIconKey,
            'color_value': initialWalletColorValue,
          });
        }
      } catch (_) {
        // Jangan gagalkan login jika sinkronisasi awal profil/dompet terkendala
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsOnboardingKey, true);
      await prefs.setBool(_prefsBiometricKey, biometricEnabled ?? false);

      await _loadUserCloudData(
        user: user,
        hasCompletedOnboarding: true,
      );
      return null;
    } on AuthException catch (e) {
      return _friendlyAuthError(e.message);
    } catch (_) {
      return 'Terjadi kesalahan koneksi. Periksa internet kamu dan coba lagi.';
    }
  }

  /// Login via Supabase Auth. Mengembalikan null jika berhasil, atau pesan error.
  Future<String?> loginWithCredentials({
    required String identifier,
    required String password,
  }) async {
    final cleanEmail = identifier.trim().toLowerCase();
    try {
      final res = await _db.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        return 'Email atau kata sandi salah.';
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsOnboardingKey, true);

      await _loadUserCloudData(
        user: user,
        hasCompletedOnboarding: true,
      );
      return null;
    } on AuthException catch (e) {
      return _friendlyAuthError(e.message);
    } catch (_) {
      return 'Gagal terhubung ke server. Periksa koneksi internet kamu.';
    }
  }

  Future<String?> loginWithBiometric() async {
    final user = _db.auth.currentUser;
    if (user == null) {
      return 'Sesi telah berakhir. Masuk dengan email dan kata sandi terlebih dahulu.';
    }
    await _loadUserCloudData(
      user: user,
      hasCompletedOnboarding: true,
    );
    return null;
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _db.auth.resetPasswordForEmail(email.trim().toLowerCase());
      return null;
    } on AuthException catch (e) {
      return _friendlyAuthError(e.message);
    } catch (_) {
      return 'Gagal mengirim tautan reset kata sandi.';
    }
  }

  Future<void> updatePassword(String newPassword) async {
    if (_db.auth.currentUser == null) return;
    await _db.auth.updateUser(UserAttributes(password: newPassword));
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
    final uid = _uid;
    final cleanName = userName.trim();
    final cleanEmail = userEmail.trim();
    String? finalAvatarValue = clearAvatar ? null : userAvatarBase64;

    // Jika user mengunggah foto baru (base64), simpan aman ke Supabase Storage bucket `avatars`
    if (uid != null &&
        !clearAvatar &&
        userAvatarBase64 != null &&
        userAvatarBase64.isNotEmpty &&
        !userAvatarBase64.startsWith('http')) {
      try {
        final bytes = base64Decode(userAvatarBase64);
        final path = '$uid/avatar.jpg';
        await _db.storage.from('avatars').uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );
        final publicUrl = _db.storage.from('avatars').getPublicUrl(path);
        // Tambahkan cache-buster timestamp agar foto terbaru langsung tampil
        finalAvatarValue =
            '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
      } catch (_) {
        // Fallback ke base64 jika upload storage gagal
        finalAvatarValue = userAvatarBase64;
      }
    } else if (uid != null && clearAvatar) {
      try {
        await _db.storage.from('avatars').remove(['$uid/avatar.jpg']);
      } catch (_) {}
    }

    if (uid != null) {
      await _db.from('profiles').upsert({
        'id': uid,
        'full_name': cleanName.isNotEmpty ? cleanName : state.userName,
        'email': cleanEmail.isNotEmpty ? cleanEmail : state.userEmail,
        'phone': userPhone.trim(),
        'job': userJob.trim(),
        'bio': userBio.trim(),
        'avatar_url': finalAvatarValue,
        'avatar_color': userAvatarColorValue,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }

    state = state.copyWith(
      userName: cleanName.isNotEmpty ? cleanName : state.userName,
      userEmail: cleanEmail.isNotEmpty ? cleanEmail : state.userEmail,
      userPhone: userPhone.trim(),
      userJob: userJob.trim(),
      userBio: userBio.trim(),
      userAvatarBase64: finalAvatarValue,
      clearAvatar: clearAvatar,
      userAvatarColorValue: userAvatarColorValue,
    );
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsBiometricKey, enabled);

    final uid = _uid;
    if (uid != null) {
      await _db
          .from('profiles')
          .update({
            'biometric_enabled': enabled,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', uid);
    }
    state = state.copyWith(biometricEnabled: enabled);
  }

  Future<void> logout() async {
    await _db.auth.signOut();
    state = _emptyState(
      isLoading: false,
      themeMode: state.themeMode,
      hasCompletedOnboarding: true,
      isLoggedIn: false,
    );
  }

  Future<void> _syncWalletBalances(List<WalletItem> wallets) async {
    final uid = _uid;
    if (uid == null) return;
    for (final w in wallets) {
      await _db
          .from('wallets')
          .update({'balance': w.balance})
          .eq('id', w.id)
          .eq('user_id', uid);
    }
  }

  String _friendlyAuthError(String raw) {
    final msg = raw.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (msg.contains('invalid email') || msg.contains('unable to validate email')) {
      return 'Masukkan alamat email yang valid.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Cek kotak masuk email kamu.';
    }
    if (msg.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    return raw;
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

  FinanceState _emptyState({
    required bool isLoading,
    ThemeMode themeMode = ThemeMode.system,
    bool hasCompletedOnboarding = false,
    bool isLoggedIn = false,
    bool biometricEnabled = false,
    String userEmail = '',
  }) {
    return FinanceState(
      isLoading: isLoading,
      userName: 'Pengguna',
      userEmail: userEmail,
      hasCompletedOnboarding: hasCompletedOnboarding,
      isLoggedIn: isLoggedIn,
      biometricEnabled: biometricEnabled,
      themeMode: themeMode,
      wallets: const [],
      categories: CategoryIcons.defaultCategories(),
      transactions: const [],
      budgets: const [],
      goals: const [],
    );
  }
}

final financeProvider = NotifierProvider<FinanceNotifier, FinanceState>(
  FinanceNotifier.new,
);
