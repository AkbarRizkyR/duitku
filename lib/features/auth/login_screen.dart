import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/biometric_auth.dart';
import '../../shared/widgets/app_card.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  bool _isBiometricLoading = false;
  bool _hasFaceBiometric = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final savedEmail = ref.read(financeProvider).userEmail;
    if (savedEmail.isNotEmpty) {
      _identifierController.text = savedEmail;
    }
    _detectBiometricType();
  }

  Future<void> _detectBiometricType() async {
    final hasFace = await BiometricAuth.hasFaceBiometric();
    if (!mounted) return;
    setState(() => _hasFaceBiometric = hasFace);
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isSubmitting) return;
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      setState(() {
        _errorText = 'Masukkan email/no. HP dan kata sandi terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final error = await ref.read(financeProvider.notifier).loginWithCredentials(
          identifier: identifier,
          password: password,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isSubmitting = false;
        _errorText = error;
      });
      return;
    }

    setState(() => _isSubmitting = false);
    context.go('/dashboard');
  }

  Future<void> _handleBiometricLogin() async {
    if (_isBiometricLoading) return;
    final finance = ref.read(financeProvider);
    if (!finance.biometricEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Login biometrik sedang nonaktif. Aktifkan di Pengaturan setelah masuk.',
          ),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final notifier = ref.read(financeProvider.notifier);
    if (!notifier.canLoginWithBiometric) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sesi telah berakhir. Masuk dengan email dan kata sandi terlebih dahulu.',
          ),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isBiometricLoading = true);
    final result = await BiometricAuth.authenticate(
      reason: 'Verifikasi identitas untuk masuk ke Duitku',
      userEmail: finance.userEmail,
    );
    if (!mounted) return;
    setState(() => _isBiometricLoading = false);

    if (!result.authenticated) {
      if (result.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.errorMessage!),
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    final error = await notifier.loginWithBiometric();
    if (!mounted) return;
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Selamat Datang Kembali',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Masuk untuk mengelola keuangan dan memantau anggaran harianmu.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Email atau No. Handphone',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: _identifierController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                            hintText: 'contoh@email.com',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text('Kata Sandi', style: theme.textTheme.labelLarge),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            hintText: 'Masukkan kata sandi',
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Tampilkan kata sandi'
                                  : 'Sembunyikan kata sandi',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                          ),
                        ),
                        if (_errorText != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _errorText!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: semantic.expense,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: _rememberMe,
                                  onChanged: (v) {
                                    setState(() => _rememberMe = v ?? true);
                                  },
                                ),
                                Text(
                                  'Ingat saya',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () => context.push('/forgot-password'),
                              child: const Text('Lupa Kata Sandi?'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _handleLogin,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_isSubmitting ? 'Memproses...' : 'Masuk'),
                              const SizedBox(width: AppSpacing.sm),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        OutlinedButton.icon(
                          onPressed:
                              _isBiometricLoading ? null : _handleBiometricLogin,
                          icon: Icon(
                            _hasFaceBiometric
                                ? Icons.face_rounded
                                : Icons.fingerprint_rounded,
                            size: 22,
                          ),
                          label: Text(
                            _hasFaceBiometric
                                ? 'Masuk dengan Face ID'
                                : 'Masuk dengan Sidik Jari / Face ID',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Belum punya akun?',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/register'),
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
