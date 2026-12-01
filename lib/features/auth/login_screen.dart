import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_store.dart';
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
  String? _errorText;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      setState(() {
        _errorText = 'Masukkan email/no. HP dan kata sandi terlebih dahulu.';
      });
      return;
    }

    final error = await ref.read(financeProvider.notifier).loginWithCredentials(
          identifier: identifier,
          password: password,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }

    setState(() => _errorText = null);
    context.go('/dashboard');
  }

  Future<void> _handleBiometricLogin() async {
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

    final verified = await showModalBottomSheet<bool>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomSheet),
        ),
      ),
      builder: (_) => _BiometricPromptSheet(userEmail: finance.userEmail),
    );

    if (verified != true || !mounted) return;
    await ref.read(financeProvider.notifier).loginWithBiometric();
    if (!mounted) return;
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
                          onPressed: _handleLogin,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Masuk'),
                              SizedBox(width: AppSpacing.sm),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        OutlinedButton.icon(
                          onPressed: _handleBiometricLogin,
                          icon: const Icon(Icons.fingerprint_rounded, size: 22),
                          label: const Text('Masuk dengan Sidik Jari / Face ID'),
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

class _BiometricPromptSheet extends StatefulWidget {
  const _BiometricPromptSheet({required this.userEmail});

  final String userEmail;

  @override
  State<_BiometricPromptSheet> createState() => _BiometricPromptSheetState();
}

class _BiometricPromptSheetState extends State<_BiometricPromptSheet> {
  bool _useFaceId = false;
  bool _isScanning = false;
  bool _isVerified = false;

  Future<void> _startVerification() async {
    if (_isScanning || _isVerified) return;
    setState(() => _isScanning = true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _isScanning = false;
      _isVerified = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final statusColor = _isVerified
        ? semantic.income
        : theme.colorScheme.primary;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _useFaceId ? 'Verifikasi Face ID' : 'Verifikasi Sidik Jari',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Masuk sebagai ${widget.userEmail}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  avatar: const Icon(Icons.fingerprint_rounded, size: 18),
                  label: const Text('Sidik Jari'),
                  selected: !_useFaceId,
                  onSelected: _isScanning
                      ? null
                      : (_) => setState(() => _useFaceId = false),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  avatar: const Icon(Icons.face_rounded, size: 18),
                  label: const Text('Face ID'),
                  selected: _useFaceId,
                  onSelected: _isScanning
                      ? null
                      : (_) => setState(() => _useFaceId = true),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: GestureDetector(
                onTap: _startVerification,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: statusColor,
                      width: _isScanning ? 3 : 1.5,
                    ),
                  ),
                  child: _isScanning
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: statusColor,
                          ),
                        )
                      : Icon(
                          _isVerified
                              ? Icons.check_rounded
                              : (_useFaceId
                                  ? Icons.face_rounded
                                  : Icons.fingerprint_rounded),
                          size: 42,
                          color: statusColor,
                        ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              _isVerified
                  ? 'Berhasil diverifikasi!'
                  : (_isScanning
                      ? (_useFaceId
                          ? 'Memindai wajah...'
                          : 'Memindai sidik jari...')
                      : 'Ketuk ikon atau tombol di bawah untuk verifikasi'),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: _isVerified ? semantic.income : semantic.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: _isScanning || _isVerified ? null : _startVerification,
              child: Text(
                _useFaceId ? 'Pindai Face ID' : 'Pindai Sidik Jari',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _isScanning
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }
}
