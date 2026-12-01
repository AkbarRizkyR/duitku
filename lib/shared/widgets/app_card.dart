import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';

class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final decoration = BoxDecoration(
      color: widget.color ?? theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(
        color: widget.borderColor ?? theme.colorScheme.outline,
        width: 1,
      ),
    );

    if (widget.onTap == null) {
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: decoration,
        padding: widget.padding,
        child: widget.child,
      );
    }

    return AnimatedScale(
      scale: (_pressed && !reduceMotion) ? 0.988 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: decoration,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) {
              if (_pressed != value) setState(() => _pressed = value);
            },
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
