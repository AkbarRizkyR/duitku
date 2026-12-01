import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_month_switcher.dart';
import '../../shared/widgets/app_segmented_control.dart';
import '../../shared/widgets/category_icon_box.dart';

enum _ReportPeriod { weekly, monthly, yearly }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  _ReportPeriod _period = _ReportPeriod.monthly;

  void _shiftPeriod(int delta) {
    setState(() {
      if (_period == _ReportPeriod.yearly) {
        _selectedMonth = DateTime(_selectedMonth.year + delta, _selectedMonth.month);
      } else {
        _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta);
      }
    });
  }

  List<TransactionItem> _filterTransactions(List<TransactionItem> all) {
    final now = DateTime.now();
    switch (_period) {
      case _ReportPeriod.weekly:
        final cutoff = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 6));
        return all.where((t) => !t.date.isBefore(cutoff)).toList();
      case _ReportPeriod.monthly:
        final key = AppDateUtils.monthKey(_selectedMonth);
        return all.where((t) => AppDateUtils.monthKey(t.date) == key).toList();
      case _ReportPeriod.yearly:
        return all.where((t) => t.date.year == _selectedMonth.year).toList();
    }
  }

  String _periodLabel() {
    return switch (_period) {
      _ReportPeriod.weekly => '7 Hari Terakhir',
      _ReportPeriod.monthly => AppDateUtils.monthLabel(_selectedMonth),
      _ReportPeriod.yearly => 'Tahun ${_selectedMonth.year}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final filtered = _filterTransactions(state.transactions);
    final totalIncome = filtered
        .where((t) => t.type == TransactionType.income)
        .fold<int>(0, (s, t) => s + t.amount);
    final totalExpense = filtered
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (s, t) => s + t.amount);
    final netCashflow = totalIncome - totalExpense;
    final savingRate = totalIncome <= 0
        ? 0.0
        : ((netCashflow / totalIncome) * 100).clamp(-999.0, 100.0);

    // Hitung pengeluaran per kategori
    final expenseByCategory = <String, int>{};
    for (final tx in filtered) {
      if (tx.type == TransactionType.expense) {
        expenseByCategory[tx.categoryId] =
            (expenseByCategory[tx.categoryId] ?? 0) + tx.amount;
      }
    }

    final categoryBreakdown = expenseByCategory.entries.map((entry) {
      final cat = state.findCategory(entry.key);
      return _CategorySlice(
        category: cat,
        amount: entry.value,
        percent: totalExpense <= 0 ? 0.0 : entry.value / totalExpense,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final topCategory =
        categoryBreakdown.isNotEmpty ? categoryBreakdown.first : null;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xxxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Laporan Keuangan', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              // Pemilih Periode
              AppMonthSwitcher(
                label: _periodLabel(),
                enabled: _period != _ReportPeriod.weekly,
                onPrevious: () => _shiftPeriod(-1),
                onNext: () => _shiftPeriod(1),
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              // Toggle Periode: Mingguan | Bulanan | Tahunan
              AppSegmentedControl<_ReportPeriod>(
                selected: _period,
                onChanged: (next) => setState(() => _period = next),
                items: const [
                  AppSegmentItem(
                    value: _ReportPeriod.weekly,
                    label: 'Mingguan',
                  ),
                  AppSegmentItem(
                    value: _ReportPeriod.monthly,
                    label: 'Bulanan',
                  ),
                  AppSegmentItem(
                    value: _ReportPeriod.yearly,
                    label: 'Tahunan',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              // Kartu Ringkasan Arus Kas Bersih
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Arus Kas Bersih',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                netCashflow >= 0 ? 'Surplus' : 'Defisit',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: semantic.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  CurrencyFormatter.format(
                                    netCashflow,
                                    signed: true,
                                  ),
                                  style: theme.textTheme.displayMedium?.copyWith(
                                    color: netCashflow >= 0
                                        ? semantic.income
                                        : semantic.expense,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Tingkat Tabungan',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: semantic.textSecondary,
                              ),
                            ),
                            Text(
                              '${savingRate.toStringAsFixed(1)}%',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: _FlowMetricTile(
                            label: 'Pemasukan',
                            amount: totalIncome,
                            icon: Icons.arrow_upward_rounded,
                            color: semantic.income,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _FlowMetricTile(
                            label: 'Pengeluaran',
                            amount: totalExpense,
                            icon: Icons.arrow_downward_rounded,
                            color: semantic.expense,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Donut Chart Pengeluaran per Kategori
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengeluaran per Kategori',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total ${CurrencyFormatter.format(totalExpense)} dialokasikan',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (categoryBreakdown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xl,
                        ),
                        child: Center(
                          child: Text(
                            'Belum ada data pengeluaran pada periode ini.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        ),
                      )
                    else ...[
                      Center(
                        child: SizedBox(
                          width: 190,
                          height: 190,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOut,
                            builder: (context, t, _) {
                              return CustomPaint(
                                painter: _DonutChartPainter(
                                  slices: categoryBreakdown,
                                  progress: t,
                                  emptyColor: theme.colorScheme.outline,
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(28),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Total Keluar',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: semantic.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            CurrencyFormatter.format(
                                              totalExpense,
                                            ),
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      for (int i = 0; i < categoryBreakdown.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        _CategoryLegendRow(slice: categoryBreakdown[i]),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Tren 6 Bulan (Pemasukan vs Pengeluaran)
              _SixMonthTrendCard(transactions: state.transactions),
              if (topCategory != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Row(
                    children: [
                      CategoryIconBox(
                        icon: CategoryIcons.resolve(
                          topCategory.category?.iconKey ?? 'more_horiz',
                        ),
                        color:
                            topCategory.category?.color ?? AppColors.categoryOther,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kategori Pengeluaran Terbesar',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: semantic.textSecondary,
                              ),
                            ),
                            Text(
                              topCategory.category?.name ?? 'Lainnya',
                              style: theme.textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(topCategory.amount),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: semantic.expense,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategorySlice {
  const _CategorySlice({
    required this.category,
    required this.amount,
    required this.percent,
  });

  final CategoryItem? category;
  final int amount;
  final double percent;
}

class _FlowMetricTile extends StatelessWidget {
  const _FlowMetricTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String label;
  final int amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
                Text(
                  CurrencyFormatter.format(amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 14,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLegendRow extends StatelessWidget {
  const _CategoryLegendRow({required this.slice});

  final _CategorySlice slice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final color = slice.category?.color ?? AppColors.categoryOther;

    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            slice.category?.name ?? 'Lainnya',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          '${(slice.percent * 100).toStringAsFixed(1)}%',
          style: theme.textTheme.labelSmall?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          CurrencyFormatter.format(slice.amount),
          style: theme.textTheme.labelLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SixMonthTrendCard extends StatelessWidget {
  const _SixMonthTrendCard({required this.transactions});

  final List<TransactionItem> transactions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final now = DateTime.now();

    final months = List.generate(
      6,
      (i) => DateTime(now.year, now.month - (5 - i)),
    );

    final incomes = <int>[];
    final expenses = <int>[];
    int maxVal = 0;

    for (final month in months) {
      final key = AppDateUtils.monthKey(month);
      final inc = transactions
          .where(
            (t) =>
                t.type == TransactionType.income &&
                AppDateUtils.monthKey(t.date) == key,
          )
          .fold<int>(0, (s, t) => s + t.amount);
      final exp = transactions
          .where(
            (t) =>
                t.type == TransactionType.expense &&
                AppDateUtils.monthKey(t.date) == key,
          )
          .fold<int>(0, (s, t) => s + t.amount);
      incomes.add(inc);
      expenses.add(exp);
      maxVal = math.max(maxVal, math.max(inc, exp));
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tren 6 Bulan', style: theme.textTheme.titleMedium),
              Row(
                children: [
                  _LegendDot(color: semantic.income, label: 'Masuk'),
                  const SizedBox(width: AppSpacing.md),
                  _LegendDot(color: semantic.expense, label: 'Keluar'),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            builder: (context, reveal, _) {
              return SizedBox(
                height: 130,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(6, (i) {
                    final incRatio = maxVal <= 0
                        ? 0.08
                        : (incomes[i] / maxVal).clamp(0.08, 1.0);
                    final expRatio = maxVal <= 0
                        ? 0.08
                        : (expenses[i] / maxVal).clamp(0.08, 1.0);
                    final monthShort =
                        DateFormat('MMM', 'id_ID').format(months[i]);

                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                width: 11,
                                height: 92 * incRatio * reveal,
                                decoration: BoxDecoration(
                                  color: semantic.income,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 11,
                                height: 92 * expRatio * reveal,
                                decoration: BoxDecoration(
                                  color: semantic.expense,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            monthShort,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        ],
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
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  const _DonutChartPainter({
    required this.slices,
    required this.progress,
    required this.emptyColor,
  });

  final List<_CategorySlice> slices;
  final double progress;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 22.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (slices.isEmpty) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = emptyColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      return;
    }

    double startAngle = -math.pi / 2;
    const gap = 0.03;

    for (final slice in slices) {
      final sweep = math.max(0.0, (2 * math.pi * slice.percent * progress) - gap);
      final paint = Paint()
        ..color = slice.category?.color ?? AppColors.categoryOther
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += 2 * math.pi * slice.percent * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.slices != slices || oldDelegate.progress != progress;
  }
}
