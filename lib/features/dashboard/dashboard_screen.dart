import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/transaction_row.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _hideBalance = false;
  int? _selectedDayIndex;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final now = DateTime.now();

    final monthlyIncome = state.monthlyIncome(now);
    final monthlyExpense = state.monthlyExpense(now);
    final recentTransactions = state.transactions.take(5).toList();

    return Scaffold(
      body: SafeArea(
        child: state.isLoading
            ? _DashboardSkeleton()
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                  AppSpacing.screenHorizontal,
                  48,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _GreetingHeader(
                      userName: state.userName,
                      isDark: theme.brightness == Brightness.dark,
                      onToggleTheme: () {
                        final nextMode = theme.brightness == Brightness.dark
                            ? ThemeMode.light
                            : ThemeMode.dark;
                        ref
                            .read(financeProvider.notifier)
                            .setThemeMode(nextMode);
                      },
                      onOpenSettings: () => context.push('/settings'),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _BalanceCard(
                      totalBalance: state.totalBalance,
                      monthlyIncome: monthlyIncome,
                      monthlyExpense: monthlyExpense,
                      hideBalance: _hideBalance,
                      onToggleVisibility: () {
                        setState(() => _hideBalance = !_hideBalance);
                      },
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
                    _SevenDaySpendingCard(
                      transactions: state.transactions,
                      selectedDayIndex: _selectedDayIndex,
                      onSelectDay: (index) {
                        setState(() => _selectedDayIndex = index);
                      },
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Transaksi Terakhir',
                          style: theme.textTheme.titleMedium,
                        ),
                        TextButton(
                          onPressed: () => context.go('/history'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            minimumSize: const Size(0, 36),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lihat semua',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (recentTransactions.isEmpty)
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 40,
                              color: semantic.textDisabled,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Belum ada transaksi. Catat yang pertama.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: semantic.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ElevatedButton(
                              onPressed: () => context.push('/transactions/add'),
                              child: const Text('Tambah Transaksi'),
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (int i = 0; i < recentTransactions.length; i++) ...[
                            if (i > 0)
                              const SizedBox(height: AppSpacing.sm + 2),
                            TransactionRow(
                              transaction: recentTransactions[i],
                              category: state.findCategory(
                                recentTransactions[i].categoryId,
                              ),
                              walletName: state
                                      .findWallet(recentTransactions[i].walletId)
                                      ?.name ??
                                  'Dompet',
                              toWalletName: recentTransactions[i].toWalletId !=
                                      null
                                  ? state
                                      .findWallet(
                                        recentTransactions[i].toWalletId!,
                                      )
                                      ?.name
                                  : null,
                              onTap: () => context.push(
                                '/transactions/${recentTransactions[i].id}',
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({
    required this.userName,
    required this.isDark,
    required this.onToggleTheme,
    required this.onOpenSettings,
  });

  final String userName;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final initial = userName.isNotEmpty ? userName[0].toUpperCase() : 'D';

    return Row(
      children: [
        Stack(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.categorySalary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selamat Datang Kembali',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
              Text(
                'Halo, $userName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: isDark ? 'Ganti ke mode terang' : 'Ganti ke mode gelap',
          child: Material(
            color: theme.colorScheme.surface,
            shape: CircleBorder(
              side: BorderSide(color: theme.colorScheme.outline),
            ),
            child: InkWell(
              onTap: onToggleTheme,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Pengaturan',
          child: Material(
            color: theme.colorScheme.surface,
            shape: CircleBorder(
              side: BorderSide(color: theme.colorScheme.outline),
            ),
            child: InkWell(
              onTap: onOpenSettings,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(Icons.settings_rounded, size: 20),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.hideBalance,
    required this.onToggleVisibility,
  });

  final int totalBalance;
  final int monthlyIncome;
  final int monthlyExpense;
  final bool hideBalance;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Gradien teal gelap di mode gelap agar teks putih tetap kontras tinggi
    final gradientColors = isDark
        ? const [Color(0xFF134E4A), Color(0xFF0A2E2B)]
        : const [AppColors.primary, AppColors.primaryDark];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: isDark
            ? Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.25),
              )
            : null,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -24,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 40,
            top: -32,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Total Saldo',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        IconButton(
                          onPressed: onToggleVisibility,
                          tooltip: hideBalance
                              ? 'Tampilkan saldo'
                              : 'Sembunyikan saldo',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          icon: Icon(
                            hideBalance
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md - 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Text(
                        'Bulan Ini',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.15),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: hideBalance
                      ? Text(
                          'Rp ••••••••',
                          key: const ValueKey('balance_hidden'),
                          style: theme.textTheme.displayMedium?.copyWith(
                            color: Colors.white,
                          ),
                        )
                      : TweenAnimationBuilder<int>(
                          key: const ValueKey('balance_visible'),
                          tween: IntTween(begin: 0, end: totalBalance),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          builder: (context, animatedBalance, _) {
                            return Text(
                              CurrencyFormatter.format(animatedBalance),
                              style: theme.textTheme.displayMedium?.copyWith(
                                color: Colors.white,
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _FlowSubCard(
                        label: 'Pemasukan',
                        value: hideBalance
                            ? 'Rp ••••••'
                            : CurrencyFormatter.format(
                                monthlyIncome,
                                signed: true,
                              ),
                        icon: Icons.arrow_upward_rounded,
                        badgeColor: AppColors.income.withValues(alpha: 0.35),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _FlowSubCard(
                        label: 'Pengeluaran',
                        value: hideBalance
                            ? 'Rp ••••••'
                            : CurrencyFormatter.format(
                                -monthlyExpense,
                                signed: true,
                              ),
                        icon: Icons.arrow_downward_rounded,
                        badgeColor: AppColors.expense.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowSubCard extends StatelessWidget {
  const _FlowSubCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.badgeColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 13, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SevenDaySpendingCard extends StatelessWidget {
  const _SevenDaySpendingCard({
    required this.transactions,
    required this.selectedDayIndex,
    required this.onSelectDay,
  });

  final List<TransactionItem> transactions;
  final int? selectedDayIndex;
  final ValueChanged<int> onSelectDay;

  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Hitung total pengeluaran 7 hari terakhir (index 6 = hari ini)
    final days = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );
    final totals = List.generate(7, (i) {
      final d = days[i];
      return transactions
          .where(
            (t) =>
                t.type == TransactionType.expense &&
                t.date.year == d.year &&
                t.date.month == d.month &&
                t.date.day == d.day,
          )
          .fold(0, (sum, t) => sum + t.amount);
    });

    final totalWeek = totals.fold(0, (a, b) => a + b);
    final avgPerDay = (totalWeek / 7).round();
    final maxVal = totals.fold(0, (a, b) => a > b ? a : b);
    final activeIndex = selectedDayIndex ?? 6;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengeluaran 7 Hari Terakhir',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        text: 'Rata-rata ',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantic.textSecondary,
                        ),
                        children: [
                          TextSpan(
                            text: CurrencyFormatter.format(avgPerDay),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const TextSpan(text: '/hari'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.categoryIcon),
                ),
                child: Icon(
                  Icons.insights_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (context, reveal, _) {
              return SizedBox(
                height: 132,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final amount = totals[index];
                    final isSelected = index == activeIndex;
                    final ratio = maxVal <= 0
                        ? 0.12
                        : (amount / maxVal).clamp(0.12, 1.0);
                    final barHeight = 84 * ratio * reveal;
                    final dayLabel = _dayLabels[days[index].weekday - 1];

                    return Expanded(
                      child: GestureDetector(
                        onTap: () => onSelectDay(index),
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SizedBox(
                              height: 18,
                              child: isSelected && amount > 0
                                  ? Text(
                                      _compactAmount(amount),
                                      maxLines: 1,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.primary,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              width: 26,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primaryContainer,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              dayLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : semantic.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  totalWeek == 0
                      ? 'Belum ada pengeluaran dalam 7 hari terakhir.'
                      : 'Total 7 hari terakhir: ${CurrencyFormatter.format(totalWeek)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _compactAmount(int amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}jt';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).round()}k';
    }
    return '$amount';
  }
}

class _DashboardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outline.withValues(alpha: 0.4);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      child: Column(
        children: [
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
        ],
      ),
    );
  }
}
