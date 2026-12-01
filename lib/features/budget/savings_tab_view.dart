import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/app_card.dart';

enum _GoalFilter { all, urgent, completed }

class SavingsTabView extends ConsumerStatefulWidget {
  const SavingsTabView({super.key});

  @override
  ConsumerState<SavingsTabView> createState() => _SavingsTabViewState();
}

class _SavingsTabViewState extends ConsumerState<SavingsTabView> {
  _GoalFilter _filter = _GoalFilter.all;

  static const _goalIcons = [
    ('shield', 'Darurat'),
    ('flight', 'Liburan'),
    ('laptop', 'Gadget'),
    ('home', 'Rumah'),
    ('savings', 'Lainnya'),
  ];

  Future<void> _showAddGoalSheet() async {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    String selectedIcon = 'savings';
    DateTime deadline = DateTime.now().add(const Duration(days: 90));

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
                    Text('Target Tabungan Baru', style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Target',
                        hintText: 'Contoh: Liburan ke Bali',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: targetController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Nominal Target (Rp)',
                        prefixText: 'Rp ',
                        hintText: 'Contoh: 10000000',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Ikon', style: theme.textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final (key, label) in _goalIcons)
                          ChoiceChip(
                            avatar: Icon(CategoryIcons.resolve(key), size: 18),
                            label: Text(label),
                            selected: selectedIcon == key,
                            onSelected: (_) {
                              setSheetState(() => selectedIcon = key);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_outlined),
                      title: const Text('Target Tanggal'),
                      subtitle: Text(AppDateUtils.fullDate(deadline)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: deadline,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                        );
                        if (picked != null) {
                          setSheetState(() => deadline = picked);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final target =
                            int.tryParse(targetController.text) ?? 0;
                        if (name.isEmpty || target <= 0) return;

                        await ref.read(financeProvider.notifier).addGoal(
                              name: name,
                              iconKey: selectedIcon,
                              targetAmount: target,
                              deadline: deadline,
                            );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child: const Text('Simpan Target'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    targetController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final now = DateTime.now();

    final allGoals = state.goals;
    final totalSaved = allGoals.fold<int>(0, (s, g) => s + g.savedAmount);
    final totalTarget = allGoals.fold<int>(0, (s, g) => s + g.targetAmount);
    final totalRemaining = (totalTarget - totalSaved).clamp(0, totalTarget);
    final overallProgress =
        totalTarget <= 0 ? 0.0 : (totalSaved / totalTarget).clamp(0.0, 1.0);

    final filteredGoals = allGoals.where((g) {
      final daysLeft = g.deadline.difference(now).inDays;
      final isDone = g.savedAmount >= g.targetAmount && g.targetAmount > 0;
      return switch (_filter) {
        _GoalFilter.all => true,
        _GoalFilter.urgent => !isDone && daysLeft <= 60,
        _GoalFilter.completed => isDone,
      };
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kartu Ringkasan Total Tabungan
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: theme.brightness == Brightness.dark
                  ? const [Color(0xFF134E4A), Color(0xFF0A2E2B)]
                  : const [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: theme.brightness == Brightness.dark
                ? Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                  )
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'RINGKASAN TABUNGAN',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      '${(overallProgress * 100).round()}% Tercapai',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Total Tabungan Terkumpul',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                CurrencyFormatter.format(totalSaved),
                style: theme.textTheme.displayMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'dari target total ${CurrencyFormatter.format(totalTarget)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.chip),
                child: SizedBox(
                  height: 8,
                  child: LinearProgressIndicator(
                    value: overallProgress,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Terkumpul ${(overallProgress * 100).round()}%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    'Sisa ${CurrencyFormatter.format(totalRemaining)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Filter Cepat
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _GoalFilterChip(
                label: 'Semua (${allGoals.length})',
                selected: _filter == _GoalFilter.all,
                onTap: () => setState(() => _filter = _GoalFilter.all),
              ),
              const SizedBox(width: AppSpacing.sm),
              _GoalFilterChip(
                label: 'Mendesak',
                selected: _filter == _GoalFilter.urgent,
                onTap: () => setState(() => _filter = _GoalFilter.urgent),
              ),
              const SizedBox(width: AppSpacing.sm),
              _GoalFilterChip(
                label: 'Tercapai',
                selected: _filter == _GoalFilter.completed,
                onTap: () => setState(() => _filter = _GoalFilter.completed),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (filteredGoals.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              children: [
                Icon(
                  Icons.savings_outlined,
                  size: 40,
                  color: semantic.textDisabled,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Belum ada target tabungan di kategori ini.',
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
              for (int i = 0; i < filteredGoals.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                _GoalCard(
                  goal: filteredGoals[i],
                  onTap: () => context.push('/savings/${filteredGoals[i].id}'),
                ),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton.icon(
          onPressed: _showAddGoalSheet,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Target Baru'),
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onTap,
  });

  final SavingGoalItem goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final daysLeft = goal.deadline.difference(DateTime.now()).inDays;
    final isDone = goal.savedAmount >= goal.targetAmount && goal.targetAmount > 0;
    final isUrgent = !isDone && daysLeft <= 45;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: semantic.saving.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.categoryIcon),
                ),
                child: Icon(
                  CategoryIcons.resolve(goal.iconKey),
                  color: semantic.saving,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      'Tenggat ${AppDateUtils.fullDate(goal.deadline)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDone
                      ? semantic.income.withValues(alpha: 0.14)
                      : (isUrgent
                          ? semantic.expense.withValues(alpha: 0.14)
                          : theme.scaffoldBackgroundColor),
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  isDone
                      ? 'Tercapai'
                      : (daysLeft > 0 ? '$daysLeft hari lagi' : 'Lewat tenggat'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDone
                        ? semantic.income
                        : (isUrgent ? semantic.expense : semantic.textSecondary),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text.rich(
                  TextSpan(
                    text: CurrencyFormatter.format(goal.savedAmount),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    children: [
                      TextSpan(
                        text: ' / ${CurrencyFormatter.format(goal.targetAmount)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${(goal.progress * 100).round()}%',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: semantic.saving,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: SizedBox(
              height: 8,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: goal.progress),
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                builder: (context, animatedValue, _) {
                  return LinearProgressIndicator(
                    value: animatedValue,
                    backgroundColor:
                        theme.colorScheme.outline.withValues(alpha: 0.45),
                    valueColor: AlwaysStoppedAnimation<Color>(semantic.saving),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalFilterChip extends StatelessWidget {
  const _GoalFilterChip({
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

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected
                ? theme.colorScheme.primary
                : semantic.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
