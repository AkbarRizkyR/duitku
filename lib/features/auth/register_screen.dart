import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_toast.dart';

class _SetupWalletPreset {
  const _SetupWalletPreset({
    required this.name,
    required this.iconKey,
    required this.color,
  });

  final String name;
  final String iconKey;
  final Color color;
}

class _SetupWalletKind {
  const _SetupWalletKind({
    required this.iconKey,
    required this.label,
    required this.color,
    required this.presets,
  });

  final String iconKey;
  final String label;
  final Color color;
  final List<_SetupWalletPreset> presets;
}

const _setupWalletKinds = [
  _SetupWalletKind(
    iconKey: 'account_balance',
    label: 'Bank',
    color: Color(0xFF2563EB),
    presets: [
      _SetupWalletPreset(
        name: 'BCA',
        iconKey: 'account_balance',
        color: Color(0xFF0066AE),
      ),
      _SetupWalletPreset(
        name: 'Mandiri',
        iconKey: 'account_balance',
        color: Color(0xFF003D79),
      ),
      _SetupWalletPreset(
        name: 'BRI',
        iconKey: 'account_balance',
        color: Color(0xFF00529C),
      ),
      _SetupWalletPreset(
        name: 'BNI',
        iconKey: 'account_balance',
        color: Color(0xFFF15A23),
      ),
      _SetupWalletPreset(
        name: 'Bank Jago',
        iconKey: 'account_balance',
        color: Color(0xFFE59500),
      ),
      _SetupWalletPreset(
        name: 'SeaBank',
        iconKey: 'account_balance',
        color: Color(0xFFEE4D2D),
      ),
    ],
  ),
  _SetupWalletKind(
    iconKey: 'ewallet',
    label: 'E-Money',
    color: Color(0xFF0B8767),
    presets: [
      _SetupWalletPreset(
        name: 'GoPay',
        iconKey: 'ewallet',
        color: Color(0xFF00AED6),
      ),
      _SetupWalletPreset(
        name: 'OVO',
        iconKey: 'ewallet',
        color: Color(0xFF6C47B6),
      ),
      _SetupWalletPreset(
        name: 'DANA',
        iconKey: 'smartphone',
        color: Color(0xFF118EEA),
      ),
      _SetupWalletPreset(
        name: 'ShopeePay',
        iconKey: 'ewallet',
        color: Color(0xFFEE4D2D),
      ),
    ],
  ),
  _SetupWalletKind(
    iconKey: 'payments',
    label: 'Tunai',
    color: Color(0xFF16A34A),
    presets: [
      _SetupWalletPreset(
        name: 'Uang Tunai',
        iconKey: 'payments',
        color: Color(0xFF16A34A),
      ),
      _SetupWalletPreset(
        name: 'Dompet Saku',
        iconKey: 'wallet',
        color: Color(0xFF059669),
      ),
    ],
  ),
  _SetupWalletKind(
    iconKey: 'credit_card',
    label: 'Kartu',
    color: Color(0xFF7C3AED),
    presets: [
      _SetupWalletPreset(
        name: 'Kartu Debit',
        iconKey: 'credit_card',
        color: Color(0xFF2563EB),
      ),
      _SetupWalletPreset(
        name: 'Kartu Kredit',
        iconKey: 'credit_card',
        color: Color(0xFF7C3AED),
      ),
    ],
  ),
];

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  int _step = 0; // 0: Daftar Akun, 1: Dompet Utama, 2: Face ID / Biometrik

  // Step 1: Account
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorText;

  // Step 2: Main Wallet
  int _walletKindIndex = 0;
  _SetupWalletPreset _selectedPreset = _setupWalletKinds[0].presets.first;
  late final TextEditingController _walletNameController =
      TextEditingController(text: _setupWalletKinds[0].presets.first.name);
  final _walletBalanceController = TextEditingController();

  // Step 3: Face ID / Biometric
  bool _useFaceId = true;
  bool _isScanning = false;
  bool _biometricRegistered = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _walletNameController.dispose();
    _walletBalanceController.dispose();
    super.dispose();
  }

  void _nextFromAccount() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _errorText = 'Lengkapi semua kolom terlebih dahulu.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _errorText = 'Masukkan alamat email yang valid.');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorText = 'Kata sandi minimal 6 karakter.');
      return;
    }
    if (password != confirm) {
      setState(() => _errorText = 'Konfirmasi kata sandi tidak cocok.');
      return;
    }

    setState(() {
      _errorText = null;
      _step = 1;
    });
  }

  void _nextFromWallet() {
    if (_walletNameController.text.trim().isEmpty) {
      setState(() => _errorText = 'Masukkan nama dompet utamamu.');
      return;
    }
    setState(() {
      _errorText = null;
      _step = 2;
    });
  }

  Future<void> _scanBiometric() async {
    if (_isScanning || _biometricRegistered) return;
    setState(() => _isScanning = true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _isScanning = false;
      _biometricRegistered = true;
    });
  }

  Future<void> _completeSetup({required bool enableBiometric}) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final balance = CurrencyFormatter.parse(_walletBalanceController.text);
    final error = await ref.read(financeProvider.notifier).registerAccount(
          name: _nameController.text,
          identifier: _emailController.text,
          password: _passwordController.text,
          biometricEnabled: enableBiometric,
          initialWalletName: _walletNameController.text,
          initialWalletBalance: balance,
          initialWalletIconKey: _selectedPreset.iconKey,
          initialWalletColorValue: _selectedPreset.color.toARGB32(),
        );

    if (!mounted) return;
    if (error != null) {
      setState(() => _isSubmitting = false);
      final isVerificationNotice = error.toLowerCase().contains('cek email');
      AppToast.show(
        context,
        message: isVerificationNotice ? 'Cek Email Kamu' : 'Pendaftaran Gagal',
        subtitle: error,
        type: isVerificationNotice ? AppToastType.info : AppToastType.danger,
        duration: const Duration(seconds: 3),
      );
      if (isVerificationNotice) {
        context.go('/login');
      }
      return;
    }

    AppToast.show(
      context,
      message: 'Akun siap digunakan',
      subtitle: 'Selamat datang, ${_nameController.text.trim()}!',
      type: AppToastType.success,
      duration: const Duration(seconds: 2),
    );
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final stepTitles = [
      'Daftar Akun',
      'Dompet Utama',
      'Keamanan Face ID',
    ];

    return Scaffold(
      appBar: AppBar(
        leading: _step > 0
            ? IconButton(
                onPressed: () {
                  setState(() {
                    _errorText = null;
                    _step--;
                  });
                },
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        automaticallyImplyLeading: false,
        title: Text(stepTitles[_step]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.screenHorizontal),
            child: Center(
              child: Text(
                'Langkah ${_step + 1}/3',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                // Progress Bar 3 langkah
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                  ),
                  child: Row(
                    children: List.generate(3, (i) {
                      final active = i <= _step;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 4,
                          margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active
                                ? theme.colorScheme.primary
                                : semantic.surfaceSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: switch (_step) {
                        0 => _buildAccountStep(theme, semantic),
                        1 => _buildWalletStep(theme, semantic),
                        _ => _buildBiometricStep(theme, semantic),
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountStep(ThemeData theme, AppSemanticColors semantic) {
    return Column(
      key: const ValueKey('step_account'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Buat Akun Duitku',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Daftar dulu untuk mulai mencatat keuanganmu dari 0.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Label(text: 'Nama Lengkap'),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  hintText: 'Contoh: Akbar Rabbani',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _Label(text: 'Email atau No. Handphone'),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                  hintText: 'contoh@email.com',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _Label(text: 'Kata Sandi'),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  hintText: 'Minimal 6 karakter',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _Label(text: 'Konfirmasi Kata Sandi'),
              TextField(
                controller: _confirmController,
                obscureText: _obscurePassword,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.lock_reset_rounded, size: 20),
                  hintText: 'Ulangi kata sandi',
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
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: _nextFromAccount,
                child: const Text('Lanjut ke Dompet Utama'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Sudah punya akun?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('Masuk'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWalletStep(ThemeData theme, AppSemanticColors semantic) {
    final activeKind = _setupWalletKinds[_walletKindIndex];

    return Column(
      key: const ValueKey('step_wallet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Atur Dompet Utamamu',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Pilih rekening bank, e-money, atau tunai yang paling sering kamu pakai.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (int i = 0; i < _setupWalletKinds.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _walletKindIndex = i;
                            _selectedPreset =
                                _setupWalletKinds[i].presets.first;
                            _walletNameController.text = _selectedPreset.name;
                            _walletNameController.selection =
                                TextSelection.collapsed(
                              offset: _selectedPreset.name.length,
                            );
                          });
                        },
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: 68,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: i == _walletKindIndex
                                ? _setupWalletKinds[i]
                                    .color
                                    .withValues(alpha: 0.14)
                                : semantic.surfaceSubtle,
                            borderRadius:
                                BorderRadius.circular(AppRadius.input),
                            border: Border.all(
                              color: i == _walletKindIndex
                                  ? _setupWalletKinds[i].color
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                CategoryIcons.resolve(
                                  _setupWalletKinds[i].iconKey,
                                ),
                                size: 20,
                                color: i == _walletKindIndex
                                    ? _setupWalletKinds[i].color
                                    : semantic.textSecondary,
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _setupWalletKinds[i].label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 11,
                                    color: i == _walletKindIndex
                                        ? _setupWalletKinds[i].color
                                        : semantic.textSecondary,
                                    fontWeight: i == _walletKindIndex
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Pilihan Cepat (${activeKind.label})',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final preset in activeKind.presets)
                    InkWell(
                      onTap: () {
                        setState(() {
                          _selectedPreset = preset;
                          _walletNameController.text = preset.name;
                          _walletNameController.selection =
                              TextSelection.collapsed(
                            offset: preset.name.length,
                          );
                        });
                      },
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                        decoration: BoxDecoration(
                          color:
                              _walletNameController.text.trim() == preset.name
                                  ? preset.color.withValues(alpha: 0.14)
                                  : semantic.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                          border: Border.all(
                            color: _walletNameController.text.trim() ==
                                    preset.name
                                ? preset.color
                                : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: preset.color.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                CategoryIcons.resolve(preset.iconKey),
                                size: 14,
                                color: preset.color,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              preset.name,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _walletNameController.text.trim() ==
                                        preset.name
                                    ? preset.color
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _Label(text: 'Nama Dompet'),
              TextField(
                controller: _walletNameController,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Contoh: BCA / GoPay / Uang Tunai',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _selectedPreset.color.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        CategoryIcons.resolve(_selectedPreset.iconKey),
                        size: 16,
                        color: _selectedPreset.color,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _Label(text: 'Saldo Awal (Rp)'),
              TextField(
                controller: _walletBalanceController,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                decoration: const InputDecoration(
                  prefixText: 'Rp ',
                  hintText: '0',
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
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: _nextFromWallet,
                child: const Text('Lanjut ke Face ID'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBiometricStep(ThemeData theme, AppSemanticColors semantic) {
    final statusColor = _biometricRegistered
        ? semantic.income
        : theme.colorScheme.primary;

    return Column(
      key: const ValueKey('step_biometric'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Daftarkan Face ID / Sidik Jari',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Masuk lebih cepat dan jaga keamanan data keuanganmu dengan biometrik.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.face_rounded, size: 18),
                    label: const Text('Face ID'),
                    selected: _useFaceId,
                    onSelected: _isScanning || _biometricRegistered
                        ? null
                        : (_) => setState(() => _useFaceId = true),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ChoiceChip(
                    avatar: const Icon(Icons.fingerprint_rounded, size: 18),
                    label: const Text('Sidik Jari'),
                    selected: !_useFaceId,
                    onSelected: _isScanning || _biometricRegistered
                        ? null
                        : (_) => setState(() => _useFaceId = false),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              Center(
                child: GestureDetector(
                  onTap: _scanBiometric,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 104,
                    height: 104,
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
                            padding: const EdgeInsets.all(30),
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: statusColor,
                            ),
                          )
                        : Icon(
                            _biometricRegistered
                                ? Icons.check_rounded
                                : (_useFaceId
                                    ? Icons.face_rounded
                                    : Icons.fingerprint_rounded),
                            size: 48,
                            color: statusColor,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _biometricRegistered
                    ? (_useFaceId
                        ? 'Face ID berhasil didaftarkan!'
                        : 'Sidik jari berhasil didaftarkan!')
                    : (_isScanning
                        ? (_useFaceId
                            ? 'Memindai wajah...'
                            : 'Memindai sidik jari...')
                        : 'Ketuk ikon di atas untuk mendaftarkan biometrik'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: _biometricRegistered
                      ? semantic.income
                      : semantic.textSecondary,
                  fontWeight: _biometricRegistered
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (!_biometricRegistered)
                ElevatedButton(
                  onPressed: _isScanning ? null : _scanBiometric,
                  child: Text(
                    _useFaceId ? 'Daftarkan Face ID' : 'Daftarkan Sidik Jari',
                  ),
                )
              else
                ElevatedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _completeSetup(enableBiometric: true),
                  child: Text(
                    _isSubmitting ? 'Menyiapkan akun...' : 'Masuk ke Duitku',
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              if (!_biometricRegistered)
                TextButton(
                  onPressed: _isScanning || _isSubmitting
                      ? null
                      : () => _completeSetup(enableBiometric: false),
                  child: const Text('Lewati dulu, aktifkan nanti'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: semantic.textSecondary,
        ),
      ),
    );
  }
}
