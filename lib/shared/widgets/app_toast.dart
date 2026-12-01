import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

enum AppToastType { success, danger, info }

class AppToast {
  AppToast._();

  static _ToastController? _active;

  static void show(
    BuildContext context, {
    required String message,
    String? subtitle,
    AppToastType type = AppToastType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 1),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _active?.dismissImmediate();

    late final OverlayEntry entry;
    final controller = _ToastController(
      onRemoved: () {
        if (entry.mounted) {
          entry.remove();
        }
      },
    );
    _active = controller;

    entry = OverlayEntry(
      builder: (overlayContext) => _AnimatedToastOverlay(
        controller: controller,
        message: message,
        subtitle: subtitle,
        type: type,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
      ),
    );

    overlay.insert(entry);
  }
}

class _ToastController {
  _ToastController({required this.onRemoved});

  final VoidCallback onRemoved;
  VoidCallback? _triggerDismiss;
  bool _removed = false;

  void dismiss() {
    _triggerDismiss?.call();
  }

  void dismissImmediate() {
    if (_removed) return;
    _removed = true;
    onRemoved();
  }

  void markRemoved() {
    if (_removed) return;
    _removed = true;
    onRemoved();
  }
}

class _AnimatedToastOverlay extends StatefulWidget {
  const _AnimatedToastOverlay({
    required this.controller,
    required this.message,
    required this.type,
    required this.duration,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final _ToastController controller;
  final String message;
  final String? subtitle;
  final AppToastType type;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<_AnimatedToastOverlay> createState() => _AnimatedToastOverlayState();
}

class _AnimatedToastOverlayState extends State<_AnimatedToastOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _animController;
  late final AnimationController _progressController;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;
  Timer? _timer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 300),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    final curve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(curve);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.32),
      end: Offset.zero,
    ).animate(curve);
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(curve);

    widget.controller._triggerDismiss = _dismiss;
    _animController.forward();
    _progressController.reverse(from: 1.0);
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _timer?.cancel();
    _progressController.stop();
    await _animController.reverse();
    widget.controller.markRemoved();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  (IconData, Color) _typeVisual() {
    return switch (widget.type) {
      AppToastType.success => (Icons.check_rounded, const Color(0xFF34D399)),
      AppToastType.danger => (
          Icons.delete_outline_rounded,
          const Color(0xFFF87171),
        ),
      AppToastType.info => (
          Icons.info_outline_rounded,
          const Color(0xFF60A5FA),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final (icon, accentColor) = _typeVisual();

    final bgColor = isDark ? const Color(0xFF1E2623) : AppColors.heroSurface;

    return Positioned(
      left: AppSpacing.screenHorizontal,
      right: AppSpacing.screenHorizontal,
      bottom: 80 + bottomInset,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: ScaleTransition(
                scale: _scale,
                child: GestureDetector(
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) > 120) {
                      _dismiss();
                    }
                  },
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x2E000000),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.md,
                              widget.actionLabel != null
                                  ? AppSpacing.md
                                  : AppSpacing.lg,
                              AppSpacing.md,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    icon,
                                    size: 18,
                                    color: accentColor,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        widget.message,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          color: AppColors.heroOnSurface,
                                        ),
                                      ),
                                      if (widget.subtitle != null) ...[
                                        const SizedBox(height: 1),
                                        Text(
                                          widget.subtitle!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: AppColors.heroMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (widget.actionLabel != null &&
                                    widget.onAction != null) ...[
                                  const SizedBox(width: AppSpacing.sm),
                                  InkWell(
                                    onTap: () {
                                      widget.onAction!.call();
                                      _dismiss();
                                    },
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.chip),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.chip,
                                        ),
                                      ),
                                      child: Text(
                                        widget.actionLabel!,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: const Color(0xFF6EE7B7),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Subtle animated countdown bar along the bottom edge
                          AnimatedBuilder(
                            animation: _progressController,
                            builder: (context, _) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: _progressController.value,
                                  child: Container(
                                    height: 2.5,
                                    color: accentColor.withValues(alpha: 0.85),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
