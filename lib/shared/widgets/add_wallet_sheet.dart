import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import 'app_toast.dart';

class _WalletPreset {
  const _WalletPreset({
    required this.name,
    required this.iconKey,
    required this.color,
  });

  final String name;
  final String iconKey;
  final Color color;
}

class _WalletKindOption {
  const _WalletKindOption({
    required this.iconKey,
    required this.label,
    required this.color,
    required this.presets,
    required this.hint,
  });

  final String iconKey;
  final String label;
  final Color color;
  final List<_WalletPreset> presets;
  final String hint;
}

const _walletKinds = [
  _WalletKindOption(
    iconKey: 'account_balance',
    label: 'Bank',
    color: Color(0xFF2563EB),
    hint: 'Contoh: Bank BCA / SeaBank',
    presets: [
      _WalletPreset(
        name: 'BCA',
        iconKey: 'account_balance',
        color: Color(0xFF0066AE),
      ),
      _WalletPreset(
        name: 'Mandiri',
        iconKey: 'account_balance',
        color: Color(0xFF003D79),
      ),
      _WalletPreset(
        name: 'BRI',
        iconKey: 'account_balance',
        color: Color(0xFF00529C),
      ),
      _WalletPreset(
        name: 'BNI',
        iconKey: 'account_balance',
        color: Color(0xFFF15A23),
      ),
      _WalletPreset(
        name: 'Bank Jago',
        iconKey: 'account_balance',
        color: Color(0xFFE59500),
      ),
      _WalletPreset(
        name: 'SeaBank',
        iconKey: 'account_balance',
        color: Color(0xFFEE4D2D),
      ),
      _WalletPreset(
        name: 'BSI',
        iconKey: 'account_balance',
        color: Color(0xFF00A39D),
      ),
    ],
  ),
  _WalletKindOption(
    iconKey: 'ewallet',
    label: 'E-Money',
    color: Color(0xFF0B8767),
    hint: 'Contoh: GoPay / DANA / Flazz',
    presets: [
      _WalletPreset(
        name: 'GoPay',
        iconKey: 'ewallet',
        color: Color(0xFF00AED6),
      ),
      _WalletPreset(
        name: 'OVO',
        iconKey: 'ewallet',
        color: Color(0xFF6C47B6),
      ),
      _WalletPreset(
        name: 'DANA',
        iconKey: 'smartphone',
        color: Color(0xFF118EEA),
      ),
      _WalletPreset(
        name: 'ShopeePay',
        iconKey: 'ewallet',
        color: Color(0xFFEE4D2D),
      ),
      _WalletPreset(
        name: 'Flazz',
        iconKey: 'contactless',
        color: Color(0xFF0066B3),
      ),
      _WalletPreset(
        name: 'e-Money',
        iconKey: 'contactless',
        color: Color(0xFFD99A00),
      ),
    ],
  ),
  _WalletKindOption(
    iconKey: 'payments',
    label: 'Tunai',
    color: Color(0xFF16A34A),
    hint: 'Contoh: Uang Tunai',
    presets: [
      _WalletPreset(
        name: 'Uang Tunai',
        iconKey: 'payments',
        color: Color(0xFF16A34A),
      ),
      _WalletPreset(
        name: 'Kas Harian',
        iconKey: 'wallet',
        color: Color(0xFF0D9488),
      ),
      _WalletPreset(
        name: 'Dompet Saku',
        iconKey: 'wallet',
        color: Color(0xFF059669),
      ),
    ],
  ),
  _WalletKindOption(
    iconKey: 'credit_card',
    label: 'Kartu',
    color: Color(0xFF7C3AED),
    hint: 'Contoh: Kartu Kredit BCA',
    presets: [
      _WalletPreset(
        name: 'Kartu Kredit',
        iconKey: 'credit_card',
        color: Color(0xFF7C3AED),
      ),
      _WalletPreset(
        name: 'Kartu Debit',
        iconKey: 'credit_card',
        color: Color(0xFF2563EB),
      ),
      _WalletPreset(
        name: 'Brizzi',
        iconKey: 'contactless',
        color: Color(0xFF00529C),
      ),
      _WalletPreset(
        name: 'TapCash',
        iconKey: 'contactless',
        color: Color(0xFFF15A23),
      ),
    ],
  ),
  _WalletKindOption(
    iconKey: 'trending_up',
    label: 'Investasi',
    color: Color(0xFFEA580C),
    hint: 'Contoh: Bibit / Reksa Dana',
    presets: [
      _WalletPreset(
        name: 'Bibit',
        iconKey: 'trending_up',
        color: Color(0xFF00AB6B),
      ),
      _WalletPreset(
        name: 'Reksa Dana',
        iconKey: 'trending_up',
        color: Color(0xFF2563EB),
      ),
      _WalletPreset(
        name: 'Deposito',
        iconKey: 'savings',
        color: Color(0xFF0B8767),
      ),
      _WalletPreset(
        name: 'Emas',
        iconKey: 'diamond',
        color: Color(0xFFD97706),
      ),
    ],
  ),
];

Future<WalletItem?> showAddWalletSheet(
  BuildContext context,
  WidgetRef ref, {
  bool showInitialBalance = true,
}) async {
  int selectedKindIndex = 0;
  _WalletPreset selectedPreset = _walletKinds[0].presets.first;

  final nameController = TextEditingController(text: selectedPreset.name);
  final balanceController = TextEditingController(text: '0');

  final created = await showModalBottomSheet<WalletItem>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          final semantic = context.semanticColors;
          final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
          final activeKind = _walletKinds[selectedKindIndex];

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.lg + bottomInset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Tambah Dompet', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Pilih jenis akun (Bank, E-Money, Tunai, dll.)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  // 5 kolom merata agar semua jenis tampil utuh tanpa terpotong
                  Row(
                    children: [
                      for (int i = 0; i < _walletKinds.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _KindTile(
                            kind: _walletKinds[i],
                            selected: i == selectedKindIndex,
                            onTap: () {
                              setSheetState(() {
                                selectedKindIndex = i;
                                selectedPreset = _walletKinds[i].presets.first;
                                nameController.text = selectedPreset.name;
                                nameController.selection =
                                    TextSelection.collapsed(
                                  offset: selectedPreset.name.length,
                                );
                              });
                            },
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
                        _PresetWalletChip(
                          preset: preset,
                          selected: nameController.text.trim() == preset.name,
                          onTap: () {
                            setSheetState(() {
                              selectedPreset = preset;
                              nameController.text = preset.name;
                              nameController.selection =
                                  TextSelection.collapsed(
                                offset: preset.name.length,
                              );
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6, left: 2),
                    child: Text(
                      'Nama Dompet',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      hintText: activeKind.hint,
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: selectedPreset.color.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            CategoryIcons.resolve(selectedPreset.iconKey),
                            size: 16,
                            color: selectedPreset.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (showInitialBalance) ...[
                    const SizedBox(height: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, left: 2),
                      child: Text(
                        'Saldo Awal (Rp)',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ),
                    TextField(
                      controller: balanceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        prefixText: 'Rp ',
                        hintText: '0',
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final balance = showInitialBalance
                          ? (int.tryParse(balanceController.text) ?? 0)
                          : 0;

                      final newWallet =
                          await ref.read(financeProvider.notifier).addWallet(
                                name: name,
                                balance: balance,
                                iconKey: selectedPreset.iconKey,
                                colorValue: selectedPreset.color.toARGB32(),
                              );
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop(newWallet);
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

  if (created != null && context.mounted) {
    AppToast.show(
      context,
      message: 'Dompet ditambahkan',
      subtitle:
          '${created.name} (${CategoryIcons.walletTypeLabel(created.iconKey)})',
      type: AppToastType.success,
      duration: const Duration(seconds: 1),
    );
  }
  return created;
}

class _KindTile extends StatelessWidget {
  const _KindTile({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final _WalletKindOption kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? kind.color.withValues(alpha: 0.14)
              : semantic.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(
            color: selected ? kind.color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CategoryIcons.resolve(kind.iconKey),
              size: 20,
              color: selected ? kind.color : semantic.textSecondary,
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                kind.label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  color: selected ? kind.color : semantic.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetWalletChip extends StatelessWidget {
  const _PresetWalletChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final _WalletPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
        decoration: BoxDecoration(
          color: selected
              ? preset.color.withValues(alpha: 0.14)
              : semantic.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected ? preset.color : Colors.transparent,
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
                color: selected ? preset.color : theme.colorScheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
