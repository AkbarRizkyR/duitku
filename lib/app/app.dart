import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/finance_store.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class _NoScrollbarBehavior extends MaterialScrollBehavior {
  const _NoScrollbarBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class DuitkuApp extends ConsumerWidget {
  const DuitkuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(financeProvider.select((s) => s.themeMode));

    return MaterialApp.router(
      title: 'Duitku',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _NoScrollbarBehavior(),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            // Di layar lebar (Chrome/Desktop), batasi lebar ke proporsi mobile (430px)
            // agar layout tetap rapi sesuai desain 390x844.
            if (constraints.maxWidth <= 480) return child;
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;
            return ColoredBox(
              color: isDark
                  ? const Color(0xFF07090D)
                  : const Color(0xFFE9EDF2),
              child: Center(
                child: Container(
                  width: 430,
                  height: constraints.maxHeight,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border.symmetric(
                      vertical: BorderSide(color: theme.colorScheme.outline),
                    ),
                    boxShadow: isDark
                        ? null
                        : const [
                            BoxShadow(
                              color: Color(0x1A101828),
                              blurRadius: 32,
                              offset: Offset(0, 8),
                            ),
                          ],
                  ),
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      size: Size(430, constraints.maxHeight),
                    ),
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
