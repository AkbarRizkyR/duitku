import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../shared/widgets/app_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _editNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Nama'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nama panggilan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              await ref
                  .read(financeProvider.notifier)
                  .setUserName(controller.text);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _showAddWalletSheet(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final balanceController = TextEditingController(text: '0');
    String selectedIcon = 'wallet';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomSheet),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final theme = Theme.of(context);
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg + bottomInset,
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
                    Text('Tambah Dompet', style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Dompet',
                        hintText: 'Contoh: Rekening Mandiri / GoPay',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: balanceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Saldo Awal (Rp)',
                        prefixText: 'Rp ',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        ChoiceChip(
                          label: const Text('Dompet'),
                          selected: selectedIcon == 'wallet',
                          onSelected: (_) =>
                              setSheetState(() => selectedIcon = 'wallet'),
                        ),
                        ChoiceChip(
                          label: const Text('Bank'),
                          selected: selectedIcon == 'account_balance',
                          onSelected: (_) => setSheetState(
                            () => selectedIcon = 'account_balance',
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Tunai'),
                          selected: selectedIcon == 'payments',
                          onSelected: (_) =>
                              setSheetState(() => selectedIcon = 'payments'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    ElevatedButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final balance =
                            int.tryParse(balanceController.text) ?? 0;
                        if (name.isEmpty) return;

                        await ref.read(financeProvider.notifier).addWallet(
                              name: name,
                              balance: balance,
                              iconKey: selectedIcon,
                            );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child: const Text('Simpan Dompet'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    balanceController.dispose();
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final semantic = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Data?'),
        content: const Text(
          'Semua transaksi, anggaran, dan tabungan akan dikembalikan ke data contoh awal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: semantic.expense),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(financeProvider.notifier).resetToSeedData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data berhasil dikembalikan ke contoh awal.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            AppSpacing.xxxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profil
              _SectionTitle(title: 'Profil'),
              AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.primary,
                    child: Text(
                      state.userName.isNotEmpty
                          ? state.userName[0].toUpperCase()
                          : 'D',
                    ),
                  ),
                  title: Text(state.userName, style: theme.textTheme.titleMedium),
                  subtitle: const Text('Ketuk untuk ubah nama'),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => _editNameDialog(context, ref, state.userName),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // Tampilan (Tema)
              _SectionTitle(title: 'Tampilan'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode Tema',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        _ThemeOptionChip(
                          label: 'Sistem',
                          icon: Icons.brightness_auto_outlined,
                          selected: state.themeMode == ThemeMode.system,
                          onTap: () => ref
                              .read(financeProvider.notifier)
                              .setThemeMode(ThemeMode.system),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _ThemeOptionChip(
                          label: 'Terang',
                          icon: Icons.light_mode_outlined,
                          selected: state.themeMode == ThemeMode.light,
                          onTap: () => ref
                              .read(financeProvider.notifier)
                              .setThemeMode(ThemeMode.light),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _ThemeOptionChip(
                          label: 'Gelap',
                          icon: Icons.dark_mode_outlined,
                          selected: state.themeMode == ThemeMode.dark,
                          onTap: () => ref
                              .read(financeProvider.notifier)
                              .setThemeMode(ThemeMode.dark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // Dompet
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SectionTitle(title: 'Dompet (${state.wallets.length})'),
                  TextButton.icon(
                    onPressed: () => _showAddWalletSheet(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < state.wallets.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundColor: theme.colorScheme.primary,
                          child: Icon(
                            CategoryIcons.resolve(state.wallets[i].iconKey),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          state.wallets[i].name,
                          style: theme.textTheme.titleMedium,
                        ),
                        trailing: Text(
                          CurrencyFormatter.format(state.wallets[i].balance),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // Data & Akun
              _SectionTitle(title: 'Data & Akun'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        Icons.fingerprint_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        'Login Sidik Jari / Face ID',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Aktifkan verifikasi biometrik saat masuk',
                      ),
                      value: state.biometricEnabled,
                      onChanged: (value) {
                        ref
                            .read(financeProvider.notifier)
                            .setBiometricEnabled(value);
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.slideshow_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        'Lihat Onboarding',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text('Buka panduan awal aplikasi'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.go('/onboarding'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.restart_alt_rounded,
                        color: semantic.warning,
                      ),
                      title: Text(
                        'Reset ke Data Contoh',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Kembalikan saldo, transaksi, anggaran, dan tabungan awal',
                      ),
                      onTap: () => _confirmReset(context, ref),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.logout_rounded,
                        color: semantic.expense,
                      ),
                      title: Text(
                        'Keluar',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: semantic.expense,
                        ),
                      ),
                      subtitle: Text(state.userEmail),
                      onTap: () async {
                        await ref.read(financeProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      },
                    ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 2),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: semantic.textSecondary,
        ),
      ),
    );
  }
}

class _ThemeOptionChip extends StatelessWidget {
  const _ThemeOptionChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer
                : theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected
                    ? theme.colorScheme.primary
                    : semantic.textSecondary,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected
                      ? theme.colorScheme.primary
                      : semantic.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
