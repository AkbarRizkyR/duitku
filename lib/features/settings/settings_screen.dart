import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/biometric_auth.dart';
import '../../core/utils/currency_formatter.dart';
import '../../shared/widgets/add_wallet_sheet.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/user_avatar.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final semantic = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kosongkan Semua Data?'),
        content: const Text(
          'Semua dompet, transaksi, anggaran, dan tabungan akan dihapus menjadi kosong (Rp 0). Akun profil kamu tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: semantic.expense),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(financeProvider.notifier).resetToEmptyData();
    if (!context.mounted) return;
    AppToast.show(
      context,
      message: 'Semua data dikosongkan',
      subtitle: 'Saldo, dompet, & transaksi kembali ke 0',
      type: AppToastType.info,
      duration: const Duration(seconds: 2),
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
              // Profil & Data Diri
              _SectionTitle(title: 'Profil & Data Diri'),
              AppCard(
                onTap: () => context.push('/settings/profile'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          name: state.userName,
                          avatarBase64: state.userAvatarBase64,
                          colorValue: state.userAvatarColorValue,
                          size: 56,
                          borderColor: theme.colorScheme.outline,
                        ),
                        const SizedBox(width: AppSpacing.md + 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: semantic.textSecondary,
                                ),
                              ),
                              if (state.userJob.isNotEmpty ||
                                  state.userPhone.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (state.userJob.isNotEmpty) state.userJob,
                                    if (state.userPhone.isNotEmpty)
                                      state.userPhone,
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: semantic.textSecondary,
                        ),
                      ],
                    ),
                    if (state.userBio.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Divider(height: 1, color: theme.colorScheme.outline),
                      const SizedBox(height: AppSpacing.sm + 2),
                      Text(
                        state.userBio,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ],
                  ],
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
                    onPressed: () => showAddWalletSheet(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              AppCard(
                padding: state.wallets.isEmpty
                    ? const EdgeInsets.all(AppSpacing.lg)
                    : EdgeInsets.zero,
                child: state.wallets.isEmpty
                    ? Text(
                        'Belum ada dompet. Ketuk + Tambah untuk membuat dompet pertama.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      )
                    : Column(
                        children: [
                          for (int i = 0; i < state.wallets.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (state.wallets[i].color ??
                                        theme.colorScheme.primary)
                                    .withValues(alpha: 0.14),
                                foregroundColor: state.wallets[i].color ??
                                    theme.colorScheme.primary,
                                child: Icon(
                                  CategoryIcons.resolve(
                                    state.wallets[i].iconKey,
                                  ),
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                state.wallets[i].name,
                                style: theme.textTheme.titleMedium,
                              ),
                              subtitle: Text(
                                CategoryIcons.walletTypeLabel(
                                  state.wallets[i].iconKey,
                                ),
                                style: theme.textTheme.bodySmall,
                              ),
                              trailing: Text(
                                CurrencyFormatter.format(
                                  state.wallets[i].balance,
                                ),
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
                      onChanged: (value) async {
                        if (value) {
                          final result = await BiometricAuth.authenticate(
                            reason:
                                'Verifikasi biometrik untuk mengaktifkan login cepat',
                            isRegistration: true,
                            userEmail: state.userEmail,
                          );
                          if (!context.mounted) return;
                          if (!result.authenticated) {
                            if (result.errorMessage != null) {
                              AppToast.show(
                                context,
                                message: 'Biometrik Gagal',
                                subtitle: result.errorMessage!,
                                type: AppToastType.danger,
                                duration: const Duration(seconds: 3),
                              );
                            }
                            return;
                          }
                        }
                        await ref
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
                      onTap: () => context.push('/onboarding?preview=1'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.delete_sweep_outlined,
                        color: semantic.warning,
                      ),
                      title: Text(
                        'Reset / Kosongkan Semua Data',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Hapus semua dompet, transaksi, anggaran, dan tabungan jadi 0',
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
