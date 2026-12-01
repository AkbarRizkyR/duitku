import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/app_card.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.initialTransaction,
  });

  final TransactionItem? initialTransaction;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  late TransactionType _type;
  late String _rawAmount;
  String? _selectedCategoryId;
  String? _selectedWalletId;
  String? _toWalletId;
  late DateTime _selectedDate;
  late final TextEditingController _noteController;
  bool _isSaving = false;

  bool get _isEditing => widget.initialTransaction != null;
  int get _amount => int.tryParse(_rawAmount) ?? 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTransaction;
    _type = initial?.type ?? TransactionType.expense;
    _rawAmount = initial != null ? initial.amount.toString() : '0';
    _selectedCategoryId = initial?.categoryId;
    _selectedWalletId = initial?.walletId;
    _toWalletId = initial?.toWalletId;
    _selectedDate = initial?.date ?? DateTime.now();
    _noteController = TextEditingController(text: initial?.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Color _activeTypeColor(BuildContext context) {
    final semantic = context.semanticColors;
    return switch (_type) {
      TransactionType.expense => semantic.expense,
      TransactionType.income => semantic.income,
      TransactionType.transfer => semantic.saving,
    };
  }

  void _pressKey(String key) {
    setState(() {
      if (_rawAmount == '0') {
        if (key == '000' || key == '0') return;
        _rawAmount = key;
      } else {
        if (_rawAmount.length + key.length > 12) return;
        _rawAmount += key;
      }
    });
  }

  void _pressBackspace() {
    setState(() {
      if (_rawAmount.length <= 1) {
        _rawAmount = '0';
      } else {
        _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1);
      }
    });
  }

  void _addPreset(int value) {
    setState(() {
      final next = _amount + value;
      if (next.toString().length <= 12) {
        _rawAmount = next.toString();
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      final now = DateTime.now();
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
        );
      });
    }
  }

  Future<void> _pickWallet({
    required List<WalletItem> wallets,
    required String? currentId,
    required String title,
    required ValueChanged<String> onSelected,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomSheet),
        ),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                for (final wallet in wallets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.primary,
                      child: Icon(CategoryIcons.resolve(wallet.iconKey)),
                    ),
                    title: Text(wallet.name, style: theme.textTheme.titleMedium),
                    subtitle: Text(
                      CurrencyFormatter.format(wallet.balance),
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: wallet.id == currentId
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                    onTap: () {
                      onSelected(wallet.id);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveTransaction(
    FinanceState state,
    String categoryId,
    String walletId,
    String? toWalletId,
  ) async {
    if (_amount <= 0 || _isSaving) return;
    if (_type == TransactionType.transfer &&
        (toWalletId == null || toWalletId == walletId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih dompet tujuan yang berbeda dari sumber dana.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    if (_isEditing) {
      await ref.read(financeProvider.notifier).updateTransaction(
            widget.initialTransaction!.copyWith(
              type: _type,
              amount: _amount,
              categoryId: categoryId,
              walletId: walletId,
              toWalletId: _type == TransactionType.transfer ? toWalletId : null,
              date: _selectedDate,
              note: _noteController.text.trim(),
            ),
          );
    } else {
      await ref.read(financeProvider.notifier).addTransaction(
            type: _type,
            amount: _amount,
            categoryId: categoryId,
            walletId: walletId,
            toWalletId: _type == TransactionType.transfer ? toWalletId : null,
            date: _selectedDate,
            note: _noteController.text,
          );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Perubahan transaksi berhasil disimpan.'
              : 'Transaksi ${CurrencyFormatter.format(_amount)} berhasil disimpan.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final typeColor = _activeTypeColor(context);

    final filteredCategories =
        state.categories.where((c) => c.type == _type).toList();
    final activeCategory = filteredCategories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => filteredCategories.first,
    );

    final wallets = state.wallets;
    final activeWallet = wallets.firstWhere(
      (w) => w.id == _selectedWalletId,
      orElse: () => wallets.first,
    );
    final fallbackToWallet = wallets.length > 1
        ? wallets.firstWhere(
            (w) => w.id != activeWallet.id,
            orElse: () => wallets.first,
          )
        : wallets.first;
    final activeToWallet = wallets.firstWhere(
      (w) => w.id == _toWalletId && w.id != activeWallet.id,
      orElse: () => fallbackToWallet,
    );

    final canSave = _amount > 0 && !_isSaving;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Tutup',
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(_isEditing ? 'Edit Transaksi' : 'Tambah Transaksi'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TypeSegmentedToggle(
                      selected: _type,
                      onChanged: (nextType) {
                        setState(() {
                          _type = nextType;
                          _selectedCategoryId = null;
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Kartu Nominal
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.xl,
                      ),
                      child: Column(
                        children: [
                          Text(
                            'NOMINAL TRANSAKSI',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: semantic.textSecondary,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 140),
                              transitionBuilder: (child, animation) {
                                return ScaleTransition(
                                  scale: Tween<double>(begin: 0.94, end: 1.0)
                                      .animate(animation),
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                );
                              },
                              child: Text(
                                CurrencyFormatter.format(_amount),
                                key: ValueKey('$_rawAmount-${_type.name}'),
                                style: theme.textTheme.displayLarge?.copyWith(
                                  color: typeColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            children: [
                              _PresetChip(
                                label: '+50rb',
                                onTap: () => _addPreset(50000),
                              ),
                              _PresetChip(
                                label: '+100rb',
                                onTap: () => _addPreset(100000),
                              ),
                              _PresetChip(
                                label: '+500rb',
                                onTap: () => _addPreset(500000),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Pilih Kategori (untuk pengeluaran & pemasukan)
                    if (_type != TransactionType.transfer) ...[
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pilih Kategori',
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  activeCategory.name,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final cat in filteredCategories)
                                  _CategoryPillChip(
                                    category: cat,
                                    selected: cat.id == activeCategory.id,
                                    onTap: () {
                                      setState(
                                        () => _selectedCategoryId = cat.id,
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // Form Metadata (Dompet, Tanggal, Catatan)
                    AppCard(
                      child: Column(
                        children: [
                          _MetadataTile(
                            icon: Icons.account_balance_wallet_outlined,
                            iconBg: theme.colorScheme.primaryContainer,
                            iconColor: theme.colorScheme.primary,
                            label: _type == TransactionType.transfer
                                ? 'Dari Dompet'
                                : 'Sumber Dana',
                            value: activeWallet.name,
                            trailingText:
                                CurrencyFormatter.format(activeWallet.balance),
                            onTap: () => _pickWallet(
                              wallets: wallets,
                              currentId: activeWallet.id,
                              title: 'Pilih Sumber Dana',
                              onSelected: (id) {
                                setState(() => _selectedWalletId = id);
                              },
                            ),
                          ),
                          if (_type == TransactionType.transfer) ...[
                            const SizedBox(height: AppSpacing.sm + 2),
                            _MetadataTile(
                              icon: Icons.swap_horiz_rounded,
                              iconBg: semantic.saving.withValues(alpha: 0.14),
                              iconColor: semantic.saving,
                              label: 'Ke Dompet',
                              value: activeToWallet.name,
                              trailingText: CurrencyFormatter.format(
                                activeToWallet.balance,
                              ),
                              onTap: () => _pickWallet(
                                wallets: wallets,
                                currentId: activeToWallet.id,
                                title: 'Pilih Dompet Tujuan',
                                onSelected: (id) {
                                  setState(() => _toWalletId = id);
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm + 2),
                          _MetadataTile(
                            icon: Icons.calendar_today_outlined,
                            iconBg: theme.colorScheme.primaryContainer,
                            iconColor: theme.colorScheme.primary,
                            label: 'Tanggal Transaksi',
                            value:
                                '${AppDateUtils.dateGroupHeader(_selectedDate)}, ${AppDateUtils.fullDate(_selectedDate)}',
                            onTap: _pickDate,
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          TextField(
                            controller: _noteController,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.edit_note_rounded),
                              hintText: 'Tulis catatan transaksi (opsional)...',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Keypad Numerik Kustom
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: _NumericKeypad(
                        onKey: _pressKey,
                        onBackspace: _pressBackspace,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Tombol Simpan menempel di bawah
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: ElevatedButton.icon(
                onPressed: canSave
                    ? () => _saveTransaction(
                          state,
                          activeCategory.id,
                          activeWallet.id,
                          activeToWallet.id,
                        )
                    : null,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: Text(
                  _isSaving
                      ? 'Menyimpan...'
                      : (_isEditing ? 'Simpan Perubahan' : 'Simpan Transaksi'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeSegmentedToggle extends StatelessWidget {
  const _TypeSegmentedToggle({
    required this.selected,
    required this.onChanged,
  });

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.outline.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Row(
        children: [
          _SegmentButton(
            label: 'Pengeluaran',
            icon: Icons.trending_down_rounded,
            activeColor: semantic.expense,
            selected: selected == TransactionType.expense,
            onTap: () => onChanged(TransactionType.expense),
          ),
          _SegmentButton(
            label: 'Pemasukan',
            icon: Icons.trending_up_rounded,
            activeColor: semantic.income,
            selected: selected == TransactionType.income,
            onTap: () => onChanged(TransactionType.income),
          ),
          _SegmentButton(
            label: 'Transfer',
            icon: Icons.sync_alt_rounded,
            activeColor: semantic.saving,
            selected: selected == TransactionType.transfer,
            onTap: () => onChanged(TransactionType.transfer),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.activeColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color activeColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.input - 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? activeColor : semantic.textSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    color: selected ? activeColor : semantic.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ActionChip(
      label: Text(label, style: theme.textTheme.labelSmall),
      onPressed: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
    );
  }
}

class _CategoryPillChip extends StatelessWidget {
  const _CategoryPillChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryItem category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 40,
        padding: const EdgeInsets.only(left: 6, right: 12),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer
              : theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                CategoryIcons.resolve(category.iconKey),
                size: 16,
                color: category.color,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              category.shortName,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataTile extends StatelessWidget {
  const _MetadataTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    this.trailingText,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                trailingText!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: semantic.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({
    required this.onKey,
    required this.onBackspace,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;

  static const _keys = [
    '1', '2', '3',
    '4', '5', '6',
    '7', '8', '9',
    '000', '0', 'BACK',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _keys.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 48,
      ),
      itemBuilder: (context, index) {
        final key = _keys[index];
        final isBackspace = key == 'BACK';
        return _KeypadButton(
          onTap: isBackspace ? onBackspace : () => onKey(key),
          child: isBackspace
              ? const Icon(Icons.backspace_outlined, size: 22)
              : Text(
                  key,
                  style: key == '000'
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.titleLarge,
                ),
        );
      },
    );
  }
}

class _KeypadButton extends StatefulWidget {
  const _KeypadButton({
    required this.onTap,
    required this.child,
  });

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<_KeypadButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedScale(
      scale: (_pressed && !reduceMotion) ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: Material(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (v) {
            if (_pressed != v) setState(() => _pressed = v);
          },
          borderRadius: BorderRadius.circular(AppRadius.input),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}
