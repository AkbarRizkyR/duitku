import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/category_icon_box.dart';

class BudgetTabView extends ConsumerStatefulWidget {
  const BudgetTabView({super.key});

  @override
  ConsumerState<BudgetTabView> createState() => _BudgetTabViewState();
}

class _BudgetTabViewState extends ConsumerState<BudgetTabView> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
  }

  Color _progressColor(BuildContext context, double ratio) {
    final semantic = context.semanticColors;
    if (ratio > 1.0) return semantic.expense;
    if (ratio >= 0.8) return semantic.warning;
    return semantic.income;
  }

  Future<void> _showBudgetSheet({
    required FinanceState state,
    BudgetItem? existing,
  }) async {
    final expenseCategories = state.categories
        .where((c) => c.type == TransactionType.expense)
        .toList();
    String selectedCategoryId =
        existing?.categoryId ?? expenseCategories.first.id;
    final amountController = TextEditingController(
      text: existing != null ? existing.limitAmount.toString() : '',
    );
    final monthKey = AppDateUtils.monthKey(_selectedMonth);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomSheet),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final theme = Theme.of(context);
            final semantic = context.semanticColors;
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg + bottomInset,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      existing != null ? 'Edit Anggaran' : 'Tambah Anggaran',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Kategori',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final cat in expenseCategories)
                          ChoiceChip(
                            label: Text(cat.shortName),
                            selected: cat.id == selectedCategoryId,
                            onSelected: existing != null
                                ? null
                                : (_) {
                                    setSheetState(
                                      () => selectedCategoryId = cat.id,
                                    );
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Batas Bulanan (Rp)',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        prefixText: 'Rp ',
                        hintText: 'Contoh: 1500000',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        if (existing != null) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await ref
                                    .read(financeProvider.notifier)
                                    .deleteBudget(existing.id);
                                if (sheetContext.mounted) {
                                  Navigator.of(sheetContext).pop();
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: semantic.expense,
                                side: BorderSide(color: semantic.expense),
                              ),
                              child: const Text('Hapus'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                        ],
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final amount =
                                  int.tryParse(amountController.text) ?? 0;
                              if (amount <= 0) return;
                              await ref
                                  .read(financeProvider.notifier)
                                  .upsertBudget(
                                    categoryId: selectedCategoryId,
                                    monthKey: monthKey,
                                    limitAmount: amount,
                                  );
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                            child: const Text('Simpan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    amountController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final monthKey = AppDateUtils.monthKey(_selectedMonth);

    final monthBudgets =
        state.budgets.where((b) => b.monthKey == monthKey).toList();

    // Hitung pengeluaran per kategori pada bulan terpilih
    final spentByCategory = <String, int>{};
    for (final tx in state.transactions) {
      if (tx.type == TransactionType.expense &&
          AppDateUtils.monthKey(tx.date) == monthKey) {
        spentByCategory[tx.categoryId] =
            (spentByCategory[tx.categoryId] ?? 0) + tx.amount;
      }
    }

    final totalLimit = monthBudgets.fold<int>(0, (s, b) => s + b.limitAmount);
    final totalSpent = monthBudgets.fold<int>(
      0,
      (s, b) => s + (spentByCategory[b.categoryId] ?? 0),
    );
    final remaining = totalLimit - totalSpent;
    final overallRatio = totalLimit <= 0 ? 0.0 : totalSpent / totalLimit;
    final overallColor = _progressColor(context, overallRatio);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Pemilih Bulan
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _CircleNavButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Bulan sebelumnya',
              onTap: () => _changeMonth(-1),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    AppDateUtils.monthLabel(_selectedMonth),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            _CircleNavButton(
              icon: Icons.chevron_right_rounded,
              tooltip: 'Bulan berikutnya',
              onTap: () => _changeMonth(1),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        // Kartu Ringkasan Sisa Anggaran
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    remaining >= 0
                        ? 'Sisa Anggaran Bulan Ini'
                        : 'Melebihi Anggaran',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: overallColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      '${(overallRatio * 100).round()}% Terpakai',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: overallColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                CurrencyFormatter.format(remaining.abs()),
                style: theme.textTheme.displayMedium?.copyWith(
                  color: remaining >= 0
                      ? theme.colorScheme.primary
                      : semantic.expense,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Terpakai ${CurrencyFormatter.format(totalSpent)} dari total ${CurrencyFormatter.format(totalLimit)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _AnimatedProgressBar(
                value: overallRatio.clamp(0.0, 1.0),
                color: overallColor,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Anggaran per Kategori', style: theme.textTheme.titleMedium),
            Text(
              '${monthBudgets.length} kategori',
              style: theme.textTheme.labelSmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (monthBudgets.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 40,
                  color: semantic.textDisabled,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Belum ada anggaran untuk bulan ini.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (int i = 0; i < monthBudgets.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                _BudgetCategoryCard(
                  budget: monthBudgets[i],
                  category: state.findCategory(monthBudgets[i].categoryId),
                  spent: spentByCategory[monthBudgets[i].categoryId] ?? 0,
                  onTap: () => _showBudgetSheet(
                    state: state,
                    existing: monthBudgets[i],
                  ),
                ),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton.icon(
          onPressed: () => _showBudgetSheet(state: state),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Tambah Anggaran'),
        ),
      ],
    );
  }
}

class _BudgetCategoryCard extends StatelessWidget {
  const _BudgetCategoryCard({
    required this.budget,
    required this.category,
    required this.spent,
    required this.onTap,
  });

  final BudgetItem budget;
  final CategoryItem? category;
  final int spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final ratio = budget.limitAmount <= 0 ? 0.0 : spent / budget.limitAmount;
    final remaining = budget.limitAmount - spent;
    final barColor = ratio > 1.0
        ? semantic.expense
        : (ratio >= 0.8 ? semantic.warning : semantic.income);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIconBox(
                icon: CategoryIcons.resolve(category?.iconKey ?? 'more_horiz'),
                color: category?.color ?? AppColors.categoryOther,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category?.name ?? 'Kategori',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      remaining >= 0
                          ? 'Sisa ${CurrencyFormatter.format(remaining)}'
                          : 'Lebih ${CurrencyFormatter.format(remaining.abs())}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: remaining >= 0
                            ? semantic.textSecondary
                            : semantic.expense,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: barColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _AnimatedProgressBar(
            value: ratio.clamp(0.0, 1.0),
            color: barColor,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Terpakai ${CurrencyFormatter.format(spent)} dari ${CurrencyFormatter.format(budget.limitAmount)}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedProgressBar extends StatelessWidget {
  const _AnimatedProgressBar({
    required this.value,
    required this.color,
  });

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final trackColor =
        Theme.of(context).colorScheme.outline.withValues(alpha: 0.45);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: SizedBox(
        height: 8,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          builder: (context, animatedValue, _) {
            return LinearProgressIndicator(
              value: animatedValue,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            );
          },
        ),
      ),
    );
  }
}

class _CircleNavButton extends StatelessWidget {
  const _CircleNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: CircleBorder(side: BorderSide(color: theme.colorScheme.outline)),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 22),
          ),
        ),
      ),
    );
  }
}
