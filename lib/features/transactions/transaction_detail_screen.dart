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
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/category_icon_box.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  final String transactionId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    TransactionItem tx,
  ) async {
    final semantic = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Transaksi?'),
          content: const Text(
            'Transaksi ini akan dihapus dan saldo dompet akan disesuaikan kembali.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: semantic.expense,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final notifier = ref.read(financeProvider.notifier);
    await notifier.deleteTransaction(tx.id);

    if (!context.mounted) return;
    AppToast.show(
      context,
      message: 'Transaksi dihapus',
      subtitle: CurrencyFormatter.format(tx.amount),
      type: AppToastType.danger,
      actionLabel: 'Urungkan',
      onAction: () => notifier.restoreTransaction(tx),
      duration: const Duration(seconds: 1),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    TransactionItem? tx;
    for (final item in state.transactions) {
      if (item.id == transactionId) {
        tx = item;
        break;
      }
    }

    if (tx == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Transaksi')),
        body: Center(
          child: Text(
            'Transaksi tidak ditemukan.',
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    final category = state.findCategory(tx.categoryId);
    final wallet = state.findWallet(tx.walletId);
    final toWallet =
        tx.toWalletId != null ? state.findWallet(tx.toWalletId!) : null;

    final (amountText, typeLabel, typeColor) = switch (tx.type) {
      TransactionType.income => (
          CurrencyFormatter.format(tx.amount, signed: true),
          'Pemasukan',
          semantic.income,
        ),
      TransactionType.expense => (
          CurrencyFormatter.format(-tx.amount, signed: true),
          'Pengeluaran',
          semantic.expense,
        ),
      TransactionType.transfer => (
          CurrencyFormatter.format(tx.amount),
          'Transfer',
          semantic.saving,
        ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hero Nominal
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.xxl,
                      ),
                      child: Column(
                        children: [
                          CategoryIconBox(
                            icon: CategoryIcons.resolve(
                              category?.iconKey ?? 'more_horiz',
                            ),
                            color: category?.color ?? AppColors.categoryOther,
                            size: 56,
                            iconSize: 28,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: 0.12),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.chip),
                            ),
                            child: Text(
                              typeLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: typeColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              amountText,
                              style: theme.textTheme.displayLarge?.copyWith(
                                color: typeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // Rincian Transaksi
                    AppCard(
                      child: Column(
                        children: [
                          _DetailRow(
                            label: 'Kategori',
                            value: category?.name ?? 'Lainnya',
                          ),
                          const Divider(height: AppSpacing.xl),
                          _DetailRow(
                            label: tx.type == TransactionType.transfer
                                ? 'Dari Dompet'
                                : 'Dompet',
                            value: wallet?.name ?? 'Dompet',
                          ),
                          if (tx.type == TransactionType.transfer &&
                              toWallet != null) ...[
                            const Divider(height: AppSpacing.xl),
                            _DetailRow(
                              label: 'Ke Dompet',
                              value: toWallet.name,
                            ),
                          ],
                          const Divider(height: AppSpacing.xl),
                          _DetailRow(
                            label: 'Tanggal',
                            value: AppDateUtils.fullDate(tx.date),
                          ),
                          const Divider(height: AppSpacing.xl),
                          _DetailRow(
                            label: 'Waktu',
                            value: AppDateUtils.timeLabel(tx.date),
                          ),
                          const Divider(height: AppSpacing.xl),
                          _DetailRow(
                            label: 'Catatan',
                            value: tx.note.isNotEmpty ? tx.note : '-',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Aksi Edit & Hapus
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmDelete(context, ref, tx!),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: semantic.expense,
                        side: BorderSide(color: semantic.expense),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      label: const Text('Hapus'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          context.push('/transactions/${tx!.id}/edit'),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text('Edit'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: theme.textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}
