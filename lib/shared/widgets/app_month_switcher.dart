import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

class AppMonthSwitcher extends StatelessWidget {
  const AppMonthSwitcher({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: 'Periode sebelumnya',
            onPressed: enabled ? onPrevious : null,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_left_rounded,
              color: enabled
                  ? theme.colorScheme.onSurface
                  : semantic.textDisabled,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.titleSmall,
          ),
          IconButton(
            tooltip: 'Periode berikutnya',
            onPressed: enabled ? onNext : null,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_right_rounded,
              color: enabled
                  ? theme.colorScheme.onSurface
                  : semantic.textDisabled,
            ),
          ),
        ],
      ),
    );
  }
}
