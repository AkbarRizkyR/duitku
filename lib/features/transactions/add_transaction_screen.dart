import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_models.dart';
import '../../core/data/finance_store.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/add_wallet_sheet.dart';
import '../../shared/widgets/app_segmented_control.dart';
import '../../shared/widgets/app_toast.dart';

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
  final _noteFocusNode = FocusNode();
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
    _noteFocusNode.dispose();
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
    HapticFeedback.selectionClick();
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
    HapticFeedback.selectionClick();
    setState(() {
      if (_rawAmount.length <= 1) {
        _rawAmount = '0';
      } else {
        _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1);
      }
    });
  }

  void _clearAmount() {
    HapticFeedback.mediumImpact();
    setState(() => _rawAmount = '0');
  }

  void _addPreset(int value) {
    HapticFeedback.selectionClick();
    setState(() {
      final next = _amount + value;
      if (next.toString().length <= 12) {
        _rawAmount = next.toString();
      }
    });
  }

  Future<void> _pickDate() async {
    _noteFocusNode.unfocus();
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
    _noteFocusNode.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                for (final wallet in wallets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor:
                          (wallet.color ?? theme.colorScheme.primary)
                              .withValues(alpha: 0.14),
                      foregroundColor:
                          wallet.color ?? theme.colorScheme.primary,
                      child: Icon(
                        CategoryIcons.resolve(wallet.iconKey),
                        size: 20,
                      ),
                    ),
                    title: Text(wallet.name, style: theme.textTheme.titleMedium),
                    subtitle: Text(
                      '${CategoryIcons.walletTypeLabel(wallet.iconKey)} · ${CurrencyFormatter.format(wallet.balance)}',
                      style: theme.textTheme.bodySmall,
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
                const Divider(height: AppSpacing.lg),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    child: const Icon(Icons.add_rounded, size: 20),
                  ),
                  title: Text(
                    'Tambah Dompet Baru',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  subtitle: Text(
                    'Bank, E-Money, Tunai, Kartu, Investasi',
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final created = await showAddWalletSheet(
                      context,
                      ref,
                      showInitialBalance: false,
                    );
                    if (created != null && mounted) {
                      onSelected(created.id);
                    }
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
    AppToast.show(
      context,
      message: _isEditing ? 'Transaksi diperbarui' : 'Transaksi disimpan',
      subtitle: CurrencyFormatter.format(_amount),
      type: AppToastType.success,
      duration: const Duration(seconds: 1),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(financeProvider);
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final typeColor = _activeTypeColor(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final filteredCategories =
        state.categories.where((c) => c.type == _type).toList();
    final activeCategory = filteredCategories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => filteredCategories.first,
    );

    final wallets = state.wallets;
    WalletItem? activeWallet;
    if (wallets.isNotEmpty) {
      activeWallet = wallets.firstWhere(
        (w) => w.id == _selectedWalletId,
        orElse: () => wallets.first,
      );
    }
    WalletItem? activeToWallet;
    if (wallets.isNotEmpty && activeWallet != null) {
      final fallbackToWallet = wallets.length > 1
          ? wallets.firstWhere(
              (w) => w.id != activeWallet!.id,
              orElse: () => wallets.first,
            )
          : wallets.first;
      activeToWallet = wallets.firstWhere(
        (w) => w.id == _toWalletId && w.id != activeWallet!.id,
        orElse: () => fallbackToWallet,
      );
    }

    final canSave = _amount > 0 && !_isSaving && activeWallet != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Tutup',
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(_isEditing ? 'Edit Transaksi' : 'Catat Transaksi'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: AppSegmentedControl<TransactionType>(
                selected: _type,
                onChanged: (nextType) {
                  setState(() {
                    _type = nextType;
                    _selectedCategoryId = null;
                  });
                },
                items: [
                  AppSegmentItem(
                    value: TransactionType.expense,
                    label: 'Pengeluaran',
                    activeColor: semantic.expense,
                  ),
                  AppSegmentItem(
                    value: TransactionType.income,
                    label: 'Pemasukan',
                    activeColor: semantic.income,
                  ),
                  AppSegmentItem(
                    value: TransactionType.transfer,
                    label: 'Transfer',
                    activeColor: semantic.saving,
                  ),
                ],
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => _noteFocusNode.unfocus(),
                behavior: HitTestBehavior.translucent,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Amount (borderless, crisp)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Column(
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 120),
                                transitionBuilder: (child, animation) {
                                  return ScaleTransition(
                                    scale: Tween<double>(begin: 0.96, end: 1.0)
                                        .animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeOutCubic,
                                      ),
                                    ),
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Text(
                                  CurrencyFormatter.format(_amount),
                                  key: ValueKey('$_rawAmount-${_type.name}'),
                                  style:
                                      theme.textTheme.displayLarge?.copyWith(
                                    fontSize: 40,
                                    color: _amount == 0
                                        ? semantic.textDisabled
                                        : typeColor,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              children: [
                                _PresetChip(
                                  label: '+25rb',
                                  onTap: () => _addPreset(25000),
                                ),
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
                      // Metadata chips (Dompet & Tanggal)
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          if (activeWallet != null)
                            _MetaChip(
                              icon: CategoryIcons.resolve(activeWallet.iconKey),
                              label: switch (_type) {
                                TransactionType.income =>
                                  'Masuk ke: ${activeWallet.name}',
                                TransactionType.expense =>
                                  'Dari: ${activeWallet.name}',
                                TransactionType.transfer =>
                                  'Dari: ${activeWallet.name}',
                              },
                              onTap: () => _pickWallet(
                                wallets: wallets,
                                currentId: activeWallet!.id,
                                title: _type == TransactionType.income
                                    ? 'Pilih Dompet Tujuan'
                                    : 'Pilih Sumber Dana',
                                onSelected: (id) {
                                  setState(() => _selectedWalletId = id);
                                },
                              ),
                            ),
                          if (activeWallet == null ||
                              _type == TransactionType.income)
                            _MetaChip(
                              icon: Icons.add_rounded,
                              label: activeWallet == null
                                  ? 'Tambah Dompet Dulu'
                                  : 'Dompet Baru',
                              showChevron: false,
                              highlighted: true,
                              onTap: () async {
                                _noteFocusNode.unfocus();
                                final created = await showAddWalletSheet(
                                  context,
                                  ref,
                                  showInitialBalance: false,
                                );
                                if (created != null && mounted) {
                                  setState(
                                    () => _selectedWalletId = created.id,
                                  );
                                }
                              },
                            ),
                          if (_type == TransactionType.transfer &&
                              activeToWallet != null)
                            _MetaChip(
                              icon:
                                  CategoryIcons.resolve(activeToWallet.iconKey),
                              label: 'Ke: ${activeToWallet.name}',
                              onTap: () => _pickWallet(
                                wallets: wallets,
                                currentId: activeToWallet!.id,
                                title: 'Pilih Dompet Tujuan',
                                onSelected: (id) {
                                  setState(() => _toWalletId = id);
                                },
                              ),
                            ),
                          _MetaChip(
                            icon: Icons.calendar_today_outlined,
                            label: AppDateUtils.dateGroupHeader(_selectedDate),
                            onTap: _pickDate,
                          ),
                        ],
                      ),
                      if (_type != TransactionType.transfer) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Kategori',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: filteredCategories.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              final cat = filteredCategories[index];
                              return _CategoryPillChip(
                                category: cat,
                                selected: cat.id == activeCategory.id,
                                onTap: () {
                                  setState(() => _selectedCategoryId = cat.id);
                                },
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _noteController,
                        focusNode: _noteFocusNode,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.notes_rounded, size: 20),
                          hintText: 'Tambah catatan (opsional)...',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Docked Keypad + Save CTA (keypad auto-hides when OS keyboard opens)
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm + 2,
                AppSpacing.screenHorizontal,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isKeyboardOpen) ...[
                    _NumericKeypad(
                      onKey: _pressKey,
                      onBackspace: _pressBackspace,
                      onClear: _clearAmount,
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                  ],
                  ElevatedButton(
                    onPressed: canSave
                        ? () => _saveTransaction(
                              state,
                              activeCategory.id,
                              activeWallet!.id,
                              activeToWallet?.id,
                            )
                        : null,
                    child: Text(
                      _isSaving
                          ? 'Menyimpan...'
                          : (_isEditing
                              ? 'Simpan Perubahan'
                              : 'Simpan Transaksi'),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: semantic.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showChevron = true,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showChevron;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: highlighted
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: highlighted
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: highlighted
                  ? theme.colorScheme.primary
                  : semantic.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: highlighted ? theme.colorScheme.primary : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (showChevron) ...[
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: semantic.textSecondary,
              ),
            ],
          ],
        ),
      ),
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
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.only(left: 6, right: 12),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surface,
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
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                CategoryIcons.resolve(category.iconKey),
                size: 15,
                color: category.color,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              category.shortName,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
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
    required this.onClear,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['000', '0', 'BACK'],
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int r = 0; r < _rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 6),
          Row(
            children: [
              for (int c = 0; c < _rows[r].length; c++) ...[
                if (c > 0) const SizedBox(width: 6),
                Expanded(
                  child: _KeyButton(
                    value: _rows[r][c],
                    background: semantic.surfaceSubtle,
                    textColor: theme.colorScheme.onSurface,
                    onTap: () {
                      final key = _rows[r][c];
                      if (key == 'BACK') {
                        onBackspace();
                      } else {
                        onKey(key);
                      }
                    },
                    onLongPress: _rows[r][c] == 'BACK' ? onClear : null,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.value,
    required this.background,
    required this.textColor,
    required this.onTap,
    this.onLongPress,
  });

  final String value;
  final Color background;
  final Color textColor;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBack = value == 'BACK';

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 46,
          child: Center(
            child: isBack
                ? Icon(Icons.backspace_outlined, size: 20, color: textColor)
                : Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: value == '000' ? 15 : 18,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
