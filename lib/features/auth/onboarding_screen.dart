import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_store.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentIndex = 0;

  static const _slides = [
    _OnboardingSlideData(
      badge: 'Kemudahan Harian',
      title: 'Catat semua transaksi dengan cepat',
      description:
          'Pantau pengeluaran dan pemasukan harianmu hanya dalam beberapa ketukan dengan kategorisasi rapi.',
      chipLabel: 'Transaksi',
      statusLeft: 'Pencatatan Cepat',
      statusRight: 'Instan',
      icon: Icons.bolt_rounded,
      accentColor: AppColors.primary,
    ),
    _OnboardingSlideData(
      badge: 'Smart Budgeting',
      title: 'Atur anggaran & pantau pengeluaran',
      description:
          'Kendalikan batas belanja bulanan dengan visualisasi progres real-time dan indikator pintar anti-boncos.',
      chipLabel: 'Anggaran',
      statusLeft: 'Batas Aman Belanja',
      statusRight: 'Terkontrol',
      icon: Icons.analytics_outlined,
      accentColor: AppColors.saving,
    ),
    _OnboardingSlideData(
      badge: 'Masa Depan Finansial',
      title: 'Capai target tabunganmu',
      description:
          'Wujudkan impian finansial, dana darurat, dan liburan idaman dengan setoran terencana dan menyenangkan.',
      chipLabel: 'Tabungan',
      statusLeft: 'Target Impian',
      statusRight: '100% Siap',
      icon: Icons.savings_outlined,
      accentColor: AppColors.income,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final state = ref.read(financeProvider);
    if (state.isLoggedIn) {
      await ref.read(financeProvider.notifier).completeOnboarding();
      if (!mounted) return;
      context.go('/dashboard');
    } else if (state.userEmail.isEmpty) {
      context.go('/register');
    } else {
      await ref.read(financeProvider.notifier).completeOnboarding();
      if (!mounted) return;
      context.go('/login');
    }
  }

  void _nextSlide() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _goToSlide(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: theme.colorScheme.onPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('Duitku', style: theme.textTheme.titleMedium),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _finishOnboarding,
            child: const Text('Lewati'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Ilustrasi kartu modern
                        Container(
                          width: 260,
                          height: 240,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(24),
                            border:
                                Border.all(color: theme.colorScheme.outline),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: slide.accentColor
                                      .withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  slide.icon,
                                  size: 56,
                                  color: slide.accentColor,
                                ),
                              ),
                              Positioned(
                                left: 16,
                                right: 16,
                                bottom: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.scaffoldBackgroundColor,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.chip,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        slide.statusLeft,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: semantic.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        slide.statusRight,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius:
                                BorderRadius.circular(AppRadius.chip),
                          ),
                          child: Text(
                            slide.badge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 310),
                          child: Text(
                            slide.description,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              // Dot Indicators
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) {
                  final active = i == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              // Quick Preview Chips
              Wrap(
                spacing: AppSpacing.sm,
                children: List.generate(_slides.length, (i) {
                  final active = i == _currentIndex;
                  return ChoiceChip(
                    label: Text(_slides[i].chipLabel),
                    selected: active,
                    onSelected: (_) => _goToSlide(i),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: _nextSlide,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _currentIndex == _slides.length - 1
                          ? 'Mulai Sekarang'
                          : 'Lanjut',
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.badge,
    required this.title,
    required this.description,
    required this.chipLabel,
    required this.statusLeft,
    required this.statusRight,
    required this.icon,
    required this.accentColor,
  });

  final String badge;
  final String title;
  final String description;
  final String chipLabel;
  final String statusLeft;
  final String statusRight;
  final IconData icon;
  final Color accentColor;
}
