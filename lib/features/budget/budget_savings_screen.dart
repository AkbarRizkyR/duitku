import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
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
    final semantic = context.semanticColors;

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
              Text(
                _selectedSegment == 0 ? 'Anggaran' : 'Tabungan',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              // Segmented Control: Anggaran | Tabungan
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    _SegmentPill(
                      label: 'Anggaran',
                      icon: Icons.account_balance_wallet_outlined,
                      selected: _selectedSegment == 0,
                      textSecondary: semantic.textSecondary,
                      onTap: () => setState(() => _selectedSegment = 0),
                    ),
                    _SegmentPill(
                      label: 'Tabungan',
                      icon: Icons.savings_outlined,
                      selected: _selectedSegment == 1,
                      textSecondary: semantic.textSecondary,
                      onTap: () => setState(() => _selectedSegment = 1),
                    ),
                  ],
                ),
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

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.textSecondary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color textSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.chip),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? theme.colorScheme.onPrimary : textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color:
                      selected ? theme.colorScheme.onPrimary : textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
