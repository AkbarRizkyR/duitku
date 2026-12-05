import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/data/finance_models.dart';
import '../core/data/finance_store.dart';
import '../features/auth/forgot_password_flow_screens.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/budget/budget_savings_screen.dart';
import '../features/budget/saving_goal_detail_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/history/history_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/edit_profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
import '../features/transactions/transaction_detail_screen.dart';
import 'main_shell_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

CustomTransitionPage<void> _slideUpPage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.14),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

CustomTransitionPage<void> _slideHorizontalPage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.08, 0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

const _publicAuthRoutes = {
  '/onboarding',
  '/login',
  '/register',
  '/forgot-password',
  '/otp',
  '/reset-password',
  '/password-reset-success',
};

final routerProvider = Provider<GoRouter>((ref) {
  final authRefresh = ValueNotifier<int>(0);
  ref.onDispose(authRefresh.dispose);

  // Picu pengecekan redirect hanya saat status loading/auth/onboarding berubah
  ref.listen<FinanceState>(financeProvider, (prev, next) {
    if (prev == null ||
        prev.isLoading != next.isLoading ||
        prev.isLoggedIn != next.isLoggedIn ||
        prev.hasCompletedOnboarding != next.hasCompletedOnboarding) {
      authRefresh.value++;
    }
  });

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/onboarding',
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final finance = ref.read(financeProvider);
      if (finance.isLoading) return null;

      final location = state.matchedLocation;
      final isPublicRoute = _publicAuthRoutes.contains(location);
      final isOnboardingPreview =
          state.uri.queryParameters['preview'] == '1';

      if (!finance.isLoggedIn) {
        if (!isPublicRoute) {
          return finance.hasCompletedOnboarding ? '/login' : '/onboarding';
        }
        // Jika onboarding sudah selesai, langsung arahkan ke login (jangan terjebak di onboarding)
        if (location == '/onboarding' &&
            finance.hasCompletedOnboarding &&
            !isOnboardingPreview) {
          return '/login';
        }
        return null;
      }

      // Sudah login: cegah balik ke halaman auth/onboarding (kecuali preview dari Pengaturan)
      if (location == '/login' ||
          location == '/register' ||
          (location == '/onboarding' && !isOnboardingPreview)) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return _AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budget',
                builder: (context, state) => const BudgetSavingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/transactions/add',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _slideUpPage(
          state,
          const AddTransactionScreen(),
        ),
      ),
      GoRoute(
        path: '/transactions/:id',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return _slideHorizontalPage(
            state,
            TransactionDetailScreen(transactionId: id),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          final txs = ref.read(financeProvider).transactions;
          TransactionItem? target;
          for (final item in txs) {
            if (item.id == id) {
              target = item;
              break;
            }
          }
          return _slideUpPage(
            state,
            AddTransactionScreen(initialTransaction: target),
          );
        },
      ),
      GoRoute(
        path: '/savings/:id',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return _slideHorizontalPage(
            state,
            SavingGoalDetailScreen(goalId: id),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _slideHorizontalPage(
          state,
          const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/profile',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _slideHorizontalPage(
          state,
          const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/otp',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final contact = (state.extra as String?) ?? '';
          return OtpVerificationScreen(contact: contact);
        },
      ),
      GoRoute(
        path: '/reset-password',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/password-reset-success',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PasswordResetSuccessScreen(),
      ),
    ],
  );
});

class _AnimatedBranchContainer extends StatefulWidget {
  const _AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<_AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<_AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  late final Animation<double> _fade;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    // Mulai dari opacity 0.55 agar tidak berkedip kosong saat pindah tab
    _fade = Tween<double>(begin: 0.55, end: 1.0).animate(_curved);
  }

  @override
  void didUpdateWidget(covariant _AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1 : -1;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = Tween<Offset>(
      begin: Offset(0.06 * _direction, 0),
      end: Offset.zero,
    ).animate(_curved);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: slide,
        child: IndexedStack(
          index: widget.currentIndex,
          children: widget.children,
        ),
      ),
    );
  }
}
