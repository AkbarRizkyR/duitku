import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import 'app_card.dart';
import 'category_icon_box.dart';

class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.transaction,
    required this.category,
    required this.walletName,
    this.toWalletName,
    this.onTap,
    this.wrappedInCard = false,
    this.showTimeOnly = false,
  });

  final TransactionItem transaction;
  final CategoryItem? category;
  final String walletName;
  final String? toWalletName;
  final VoidCallback? onTap;
  final bool wrappedInCard;
  final bool showTimeOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final title = transaction.note.isNotEmpty
        ? transaction.note
        : (category?.name ?? 'Transaksi');

    final subtitleLeft = transaction.type == TransactionType.transfer &&
            toWalletName != null
        ? '$walletName → $toWalletName'
        : walletName;
    final dateText = showTimeOnly
        ? AppDateUtils.timeLabel(transaction.date)
        : _formatShortDateOrTime(transaction.date);

    final (amountText, amountColor) = switch (transaction.type) {
      TransactionType.income => (
          CurrencyFormatter.format(transaction.amount, signed: true),
          semantic.income,
        ),
      TransactionType.expense => (
          CurrencyFormatter.format(-transaction.amount, signed: true),
          theme.colorScheme.onSurface,
        ),
      TransactionType.transfer => (
          CurrencyFormatter.format(transaction.amount),
          semantic.saving,
        ),
    };

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md + 2,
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
                Text(
                  showTimeOnly ? subtitleLeft : '$subtitleLeft · $dateText',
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
              if (showTimeOnly) ...[
                const SizedBox(height: 2),
                Text(
                  dateText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    if (wrappedInCard) {
      return AppCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: rowContent,
      );
    }

    return InkWell(
      onTap: onTap,
      child: rowContent,
    );
  }

  String _formatShortDateOrTime(DateTime date) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) {
      return AppDateUtils.timeLabel(date);
    }
    return AppDateUtils.dateGroupHeader(date, now: now);
  }
}
