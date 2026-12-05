import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/add_wallet_sheet.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/transaction_row.dart';
import '../../shared/widgets/user_avatar.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _hideBalance = true;
  int? _selectedDayIndex;
  TransactionType _chartType = TransactionType.expense;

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
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _GreetingHeader(
                      userName: state.userName,
                      avatarBase64: state.userAvatarBase64,
                      avatarColorValue: state.userAvatarColorValue,
                      isDark: theme.brightness == Brightness.dark,
                      onOpenProfile: () => context.push('/settings/profile'),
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
                    const SizedBox(height: AppSpacing.lg),
                    _BalanceCard(
                      monthLabel: AppDateUtils.monthLabel(now),
                      totalBalance: state.totalBalance,
                      monthlyIncome: monthlyIncome,
                      monthlyExpense: monthlyExpense,
                      hideBalance: _hideBalance,
                      onToggleVisibility: () {
                        setState(() => _hideBalance = !_hideBalance);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (state.wallets.isNotEmpty)
                      _WalletsStrip(
                        wallets: state.wallets,
                        hideBalance: _hideBalance,
                        onOpenSettings: () => context.push('/settings'),
                      )
                    else
                      AppCard(
                        onTap: () => showAddWalletSheet(context, ref),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Belum ada dompet',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    'Tambah Bank, E-Money, atau Tunai dulu',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Tambah',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    _SevenDayActivityCard(
                      transactions: state.transactions,
                      chartType: _chartType,
                      selectedDayIndex: _selectedDayIndex,
                      onChangeType: (type) {
                        setState(() => _chartType = type);
                      },
                      onSelectDay: (index) {
                        setState(() => _selectedDayIndex = index);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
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
                            minimumSize: const Size(0, 34),
                          ),
                          child: const Text('Lihat semua'),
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
                              size: 36,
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
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (int i = 0; i < recentTransactions.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 68,
                                  color: theme.colorScheme.outline,
                                ),
                              TransactionRow(
                                transaction: recentTransactions[i],
                                category: state.findCategory(
                                  recentTransactions[i].categoryId,
                                ),
                                walletName: state
                                        .findWallet(
                                          recentTransactions[i].walletId,
                                        )
                                        ?.name ??
                                    'Dompet',
                                toWalletName:
                                    recentTransactions[i].toWalletId != null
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
    this.avatarBase64,
    this.avatarColorValue,
    required this.isDark,
    required this.onOpenProfile,
    required this.onToggleTheme,
    required this.onOpenSettings,
  });

  final String userName;
  final String? avatarBase64;
  final int? avatarColorValue;
  final bool isDark;
  final VoidCallback onOpenProfile;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Row(
      children: [
        GestureDetector(
          onTap: onOpenProfile,
          child: UserAvatar(
            name: userName,
            avatarBase64: avatarBase64,
            colorValue: avatarColorValue,
            size: 42,
            borderColor: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, $userName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
              Text(
                'Ringkasan keuanganmu',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
            ],
          ),
        ),
        _HeaderIconButton(
          icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          label: isDark ? 'Ganti ke mode terang' : 'Ganti ke mode gelap',
          onTap: onToggleTheme,
        ),
        const SizedBox(width: AppSpacing.sm),
        _HeaderIconButton(
          icon: Icons.settings_outlined,
          label: 'Pengaturan',
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: semantic.surfaceSubtle,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20),
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.monthLabel,
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.hideBalance,
    required this.onToggleVisibility,
  });

  final String monthLabel;
  final int totalBalance;
  final int monthlyIncome;
  final int monthlyExpense;
  final bool hideBalance;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: semantic.heroSurface,
        borderRadius: BorderRadius.circular(AppRadius.card + 2),
        border: Border.all(color: semantic.heroDivider),
      ),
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
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: semantic.heroMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onToggleVisibility,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        hideBalance
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 16,
                        color: semantic.heroMuted,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                monthLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.heroMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.14),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    child: child,
                  ),
                );
              },
              child: hideBalance
                  ? Text(
                      'Rp ••••••••',
                      key: const ValueKey('balance_hidden'),
                      style: theme.textTheme.displayLarge?.copyWith(
                        color: semantic.heroOnSurface,
                      ),
                    )
                  : TweenAnimationBuilder<int>(
                      key: const ValueKey('balance_visible'),
                      tween: IntTween(begin: 0, end: totalBalance),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedBalance, _) {
                        return Text(
                          CurrencyFormatter.format(animatedBalance),
                          style: theme.textTheme.displayLarge?.copyWith(
                            color: semantic.heroOnSurface,
                          ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Divider(height: 1, color: semantic.heroDivider),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _HeroFlowMetric(
                  label: 'Pemasukan',
                  value: hideBalance
                      ? 'Rp ••••••'
                      : CurrencyFormatter.format(monthlyIncome, signed: true),
                  icon: Icons.south_west_rounded,
                  iconColor: const Color(0xFF4ADE80),
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: semantic.heroDivider,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
              Expanded(
                child: _HeroFlowMetric(
                  label: 'Pengeluaran',
                  value: hideBalance
                      ? 'Rp ••••••'
                      : CurrencyFormatter.format(-monthlyExpense, signed: true),
                  icon: Icons.north_east_rounded,
                  iconColor: const Color(0xFFF87171),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroFlowMetric extends StatelessWidget {
  const _HeroFlowMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: semantic.heroMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            color: semantic.heroOnSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _WalletsStrip extends StatelessWidget {
  const _WalletsStrip({
    required this.wallets,
    required this.hideBalance,
    required this.onOpenSettings,
  });

  final List<WalletItem> wallets;
  final bool hideBalance;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Dompet', style: theme.textTheme.titleMedium),
            TextButton(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('Kelola'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: wallets.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm + 2),
            itemBuilder: (context, index) {
              final wallet = wallets[index];
              return SizedBox(
                width: 156,
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md + 2,
                    vertical: AppSpacing.md,
                  ),
                  onTap: onOpenSettings,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            CategoryIcons.resolve(wallet.iconKey),
                            size: 16,
                            color: wallet.color ?? theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              wallet.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: semantic.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        hideBalance
                            ? 'Rp ••••••'
                            : CurrencyFormatter.format(wallet.balance),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SevenDayActivityCard extends StatelessWidget {
  const _SevenDayActivityCard({
    required this.transactions,
    required this.chartType,
    required this.selectedDayIndex,
    required this.onChangeType,
    required this.onSelectDay,
  });

  final List<TransactionItem> transactions;
  final TransactionType chartType;
  final int? selectedDayIndex;
  final ValueChanged<TransactionType> onChangeType;
  final ValueChanged<int> onSelectDay;

  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isIncome = chartType == TransactionType.income;
    final accentColor = isIncome ? semantic.income : theme.colorScheme.primary;

    final days = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );
    final totals = List.generate(7, (i) {
      final d = days[i];
      return transactions
          .where(
            (t) =>
                t.type == chartType &&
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
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isIncome ? 'Pemasukan 7 Hari' : 'Pengeluaran 7 Hari',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${CurrencyFormatter.format(totalWeek)} · rata-rata ${CurrencyFormatter.format(avgPerDay)}/hari',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: semantic.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniChartToggle(
                      label: 'Keluar',
                      selected: !isIncome,
                      onTap: () => onChangeType(TransactionType.expense),
                    ),
                    _MiniChartToggle(
                      label: 'Masuk',
                      selected: isIncome,
                      onTap: () => onChangeType(TransactionType.income),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TweenAnimationBuilder<double>(
            key: ValueKey('chart_${chartType.name}'),
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (context, reveal, _) {
              return SizedBox(
                height: 120,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final amount = totals[index];
                    final isSelected = index == activeIndex;
                    final ratio = maxVal <= 0
                        ? 0.1
                        : (amount / maxVal).clamp(0.1, 1.0);
                    final barHeight = 72 * ratio * reveal;
                    final dayLabel = _dayLabels[days[index].weekday - 1];

                    return Expanded(
                      child: GestureDetector(
                        onTap: () => onSelectDay(index),
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SizedBox(
                              height: 16,
                              child: isSelected && amount > 0
                                  ? Text(
                                      _compactAmount(amount),
                                      maxLines: 1,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: accentColor,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                              width: 22,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? accentColor
                                    : semantic.surfaceSubtle,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              dayLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                color: isSelected
                                    ? theme.colorScheme.onSurface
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

class _MiniChartToggle extends StatelessWidget {
  const _MiniChartToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? theme.colorScheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 11,
            color: selected
                ? theme.colorScheme.onSurface
                : semantic.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = context.semanticColors.surfaceSubtle;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      child: Column(
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            height: 170,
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
