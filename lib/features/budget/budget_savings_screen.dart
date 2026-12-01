import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../shared/widgets/app_segmented_control.dart';
import 'budget_tab_view.dart';
import 'savings_tab_view.dart';

class BudgetSavingsScreen extends StatefulWidget {
  const BudgetSavingsScreen({super.key});

  @override
  State<BudgetSavingsScreen> createState() => _BudgetSavingsScreenState();
}

class _BudgetSavingsScreenState extends State<BudgetSavingsScreen> {
  int _selectedSegment = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _selectedSegment == 0 ? 'Anggaran' : 'Tabungan',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              AppSegmentedControl<int>(
                selected: _selectedSegment,
                onChanged: (value) => setState(() => _selectedSegment = value),
                items: const [
                  AppSegmentItem(value: 0, label: 'Anggaran'),
                  AppSegmentItem(value: 1, label: 'Tabungan'),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.03),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _selectedSegment == 0
                    ? const BudgetTabView(key: ValueKey('budget_tab'))
                    : const SavingsTabView(key: ValueKey('savings_tab')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
