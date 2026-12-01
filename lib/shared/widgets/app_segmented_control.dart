import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

class AppSegmentItem<T> {
  const AppSegmentItem({
    required this.value,
    required this.label,
    this.activeColor,
  });

  final T value;
  final String label;
  final Color? activeColor;
}

class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<AppSegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final selectedIndex = items
        .indexWhere((item) => item.value == selected)
        .clamp(0, items.length - 1);
    final alignmentX = items.length <= 1
        ? 0.0
        : -1.0 + (2.0 * selectedIndex / (items.length - 1));

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: semantic.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment(alignmentX, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / items.length,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.input - 4),
                  border: !isDark
                      ? Border.all(
                          color: theme.colorScheme.outline
                              .withValues(alpha: 0.7),
                        )
                      : null,
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final item in items)
                Expanded(
                  child: GestureDetector(
                    onTap: () => onChanged(item.value),
                    behavior: HitTestBehavior.opaque,
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 160),
                        style: (theme.textTheme.labelMedium ?? const TextStyle())
                            .copyWith(
                          color: item.value == selected
                              ? (item.activeColor ?? theme.colorScheme.onSurface)
                              : semantic.textSecondary,
                          fontWeight: item.value == selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
