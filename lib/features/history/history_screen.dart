import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/category_icon_box.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  TransactionType? _typeFilter;
  String? _walletFilterId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _typeFilter = null;
      _walletFilterId = null;
    });
  }

  Future<void> _pickWalletFilter(List<WalletItem> wallets) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomSheet),
        ),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Text('Filter Dompet', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.primary,
                    child: const Icon(Icons.all_inclusive_rounded),
                  ),
                  title: const Text('Semua Dompet'),
                  trailing: _walletFilterId == null
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    setState(() => _walletFilterId = null);
                    Navigator.of(sheetContext).pop();
                  },
                ),
                for (final wallet in wallets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.primary,
                      child: Icon(CategoryIcons.resolve(wallet.iconKey)),
                    ),
                    title: Text(wallet.name),
                    subtitle: Text(CurrencyFormatter.format(wallet.balance)),
                    trailing: _walletFilterId == wallet.id
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                    onTap: () {
                      setState(() => _walletFilterId = wallet.id);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final filtered = state.transactions.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_walletFilterId != null &&
          tx.walletId != _walletFilterId &&
          tx.toWalletId != _walletFilterId) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final catName = state.findCategory(tx.categoryId)?.name.toLowerCase() ?? '';
        final walletName =
            state.findWallet(tx.walletId)?.name.toLowerCase() ?? '';
        final note = tx.note.toLowerCase();
        if (!note.contains(q) && !catName.contains(q) && !walletName.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    final netCashflow = filtered.fold<int>(0, (sum, tx) {
      if (tx.type == TransactionType.income) return sum + tx.amount;
      if (tx.type == TransactionType.expense) return sum - tx.amount;
      return sum;
    });

    final grouped = _groupByDate(filtered);
    final selectedWalletName = _walletFilterId != null
        ? (state.findWallet(_walletFilterId!)?.name ?? 'Dompet')
        : 'Semua';

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Riwayat Transaksi', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(
                      'Catatan keluar masuk dompetmu',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // Search bar
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value.trim()),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: 'Cari transaksi, catatan, atau kategori...',
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
                                icon: const Icon(Icons.cancel_outlined, size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Horizontal filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterPill(
                            label: 'Semua',
                            selected: _typeFilter == null,
                            onTap: () => setState(() => _typeFilter = null),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterPill(
                            label: 'Pemasukan',
                            dotColor: semantic.income,
                            selected: _typeFilter == TransactionType.income,
                            onTap: () => setState(
                              () => _typeFilter = TransactionType.income,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterPill(
                            label: 'Pengeluaran',
                            dotColor: semantic.expense,
                            selected: _typeFilter == TransactionType.expense,
                            onTap: () => setState(
                              () => _typeFilter = TransactionType.expense,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterPill(
                            label: 'Transfer',
                            dotColor: semantic.saving,
                            selected: _typeFilter == TransactionType.transfer,
                            onTap: () => setState(
                              () => _typeFilter = TransactionType.transfer,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterPill(
                            label: 'Dompet: $selectedWalletName',
                            selected: _walletFilterId != null,
                            trailingIcon: Icons.expand_more_rounded,
                            onTap: () => _pickWalletFilter(state.wallets),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Quick insight card
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md + 2),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.insights_rounded,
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
                                  'Arus Kas Bersih',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(
                                    netCashflow,
                                    signed: true,
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: netCashflow >= 0
                                        ? theme.colorScheme.primary
                                        : semantic.expense,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md - 2,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.chip),
                            ),
                            child: Text(
                              '${filtered.length} transaksi',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (grouped.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.colorScheme.outline),
                        ),
                        child: Icon(
                          Icons.receipt_long_outlined,
                          size: 32,
                          color: semantic.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Tidak ada transaksi ditemukan',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Coba ganti kata kunci atau atur ulang filter kamu.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      OutlinedButton(
                        onPressed: _resetFilters,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(160, 44),
                        ),
                        child: const Text('Reset Filter'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  0,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xxxl,
                ),
                sliver: SliverList.separated(
                  itemCount: grouped.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.lg),
                  itemBuilder: (context, groupIndex) {
                    final group = grouped[groupIndex];
                    final groupNet = group.items.fold<int>(0, (sum, tx) {
                      if (tx.type == TransactionType.income) {
                        return sum + tx.amount;
                      }
                      if (tx.type == TransactionType.expense) {
                        return sum - tx.amount;
                      }
                      return sum;
                    });
                    final headerTitle =
                        AppDateUtils.dateGroupHeader(group.date);
                    final isToday = headerTitle == 'Hari ini';

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isToday
                                          ? theme.colorScheme.primary
                                          : semantic.textSecondary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    headerTitle,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              if (groupNet != 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (groupNet > 0
                                            ? semantic.income
                                            : semantic.expense)
                                        .withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.chip),
                                  ),
                                  child: Text(
                                    CurrencyFormatter.format(
                                      groupNet,
                                      signed: true,
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: groupNet > 0
                                          ? semantic.income
                                          : semantic.expense,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (int i = 0; i < group.items.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    color: theme.colorScheme.outline,
                                  ),
                                _HistoryGroupedRow(
                                  transaction: group.items[i],
                                  category: state
                                      .findCategory(group.items[i].categoryId),
                                  walletName: state
                                          .findWallet(group.items[i].walletId)
                                          ?.name ??
                                      'Dompet',
                                  toWalletName:
                                      group.items[i].toWalletId != null
                                          ? state
                                              .findWallet(
                                                group.items[i].toWalletId!,
                                              )
                                              ?.name
                                          : null,
                                  onTap: () => context.push(
                                    '/transactions/${group.items[i].id}',
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<_DateGroup> _groupByDate(List<TransactionItem> items) {
    final map = <String, List<TransactionItem>>{};
    final dates = <String, DateTime>{};

    for (final tx in items) {
      final key = '${tx.date.year}-${tx.date.month}-${tx.date.day}';
      map.putIfAbsent(key, () => []).add(tx);
      dates.putIfAbsent(
        key,
        () => DateTime(tx.date.year, tx.date.month, tx.date.day),
      );
    }

    final keys = map.keys.toList()
      ..sort((a, b) => dates[b]!.compareTo(dates[a]!));

    return [
      for (final key in keys) _DateGroup(date: dates[key]!, items: map[key]!),
    ];
  }
}

class _DateGroup {
  const _DateGroup({required this.date, required this.items});

  final DateTime date;
  final List<TransactionItem> items;
}

class _HistoryGroupedRow extends StatelessWidget {
  const _HistoryGroupedRow({
    required this.transaction,
    required this.category,
    required this.walletName,
    this.toWalletName,
    required this.onTap,
  });

  final TransactionItem transaction;
  final CategoryItem? category;
  final String walletName;
  final String? toWalletName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final title = transaction.note.isNotEmpty
        ? transaction.note
        : (category?.name ?? 'Transaksi');
    final walletLabel =
        transaction.type == TransactionType.transfer && toWalletName != null
            ? '$walletName → $toWalletName'
            : walletName;

    final (amountText, amountColor) = switch (transaction.type) {
      TransactionType.income => (
          CurrencyFormatter.format(transaction.amount, signed: true),
          semantic.income,
        ),
      TransactionType.expense => (
          CurrencyFormatter.format(-transaction.amount, signed: true),
          semantic.expense,
        ),
      TransactionType.transfer => (
          CurrencyFormatter.format(transaction.amount),
          semantic.saving,
        ),
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            CategoryIconBox(
              icon: CategoryIcons.resolve(category?.iconKey ?? 'more_horiz'),
              color: category?.color ?? AppColors.categoryOther,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 13,
                        color: semantic.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          walletLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  amountText,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppDateUtils.timeLabel(transaction.date),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
    this.trailingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 2),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null && !selected) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected
                    ? theme.colorScheme.onPrimary
                    : semantic.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              Icon(
                trailingIcon,
                size: 16,
                color: selected
                    ? theme.colorScheme.onPrimary
                    : semantic.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
