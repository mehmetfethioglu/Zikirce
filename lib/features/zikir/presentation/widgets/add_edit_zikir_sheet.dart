import 'dart:async';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/zikir_providers.dart';
import 'add_edit_zikir_form_tab.dart';
import 'add_edit_zikir_header.dart';
import 'transfer_zikir_form_tab.dart';

class AddEditZikirSheet extends ConsumerStatefulWidget {
  final Zikir? zikir;
  final int initialTabIndex;
  final FutureOr<void> Function(drift.Insertable<Zikir>)? onSave;
  final FutureOr<void> Function(Zikir targetZikir, int amount)? onTransfer;

  const AddEditZikirSheet({
    super.key,
    this.zikir,
    this.initialTabIndex = 0,
    this.onSave,
    this.onTransfer,
  });

  static Future<void> show(
    BuildContext context, {
    Zikir? zikir,
    int initialTabIndex = 0,
    FutureOr<void> Function(drift.Insertable<Zikir>)? onSave,
    FutureOr<void> Function(Zikir targetZikir, int amount)? onTransfer,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddEditZikirSheet(
        zikir: zikir,
        initialTabIndex: initialTabIndex,
        onSave: onSave,
        onTransfer: onTransfer,
      ),
    );
  }

  @override
  ConsumerState<AddEditZikirSheet> createState() => _AddEditZikirSheetState();
}

class _AddEditZikirSheetState extends ConsumerState<AddEditZikirSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late int _activeTabIndex;

  late TextEditingController _nameController;
  late TextEditingController _arabicController;
  late TextEditingController _targetController;
  String _selectedCategory = 'Hadislerden Zikirler';
  bool _isFavorite = false;

  late TextEditingController _transferAmountController;
  Zikir? _selectedTransferZikir;

  late List<String> _categories;
  static const List<String> _baseCategories = [
    'Hadislerden Zikirler',
    'Esmaül-Hüsna',
    'Dualar',
    'Tesbihat',
    'Tevhid',
    'Salavat',
    'İstiğfar',
    'Hazine',
    'Özel',
  ];

  final List<int> _quickTargets = [33, 99, 100, 500, 1000];
  final List<int> _quickTransferAmounts = [33, 99, 100, 500, 1000];

  @override
  void initState() {
    super.initState();
    final isEditMode = widget.zikir != null && widget.initialTabIndex == 0;
    _activeTabIndex = isEditMode ? 0 : widget.initialTabIndex.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: _activeTabIndex,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _activeTabIndex = _tabController.index);
      }
    });

    final editTarget = isEditMode ? widget.zikir : null;
    _nameController = TextEditingController(text: editTarget?.name ?? '');
    _arabicController = TextEditingController(text: editTarget?.arabic ?? '');
    _targetController = TextEditingController(
      text: (editTarget?.target ?? 33).toString(),
    );
    _selectedCategory = editTarget?.category ?? 'Hadislerden Zikirler';
    _categories = _baseCategories.contains(_selectedCategory)
        ? List<String>.from(_baseCategories)
        : [_selectedCategory, ..._baseCategories];
    _isFavorite = editTarget?.isFavorite ?? false;

    _transferAmountController = TextEditingController();
    _selectedTransferZikir = widget.zikir;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _arabicController.dispose();
    _targetController.dispose();
    _transferAmountController.dispose();
    super.dispose();
  }

  void _showSuccessSnackBar(BuildContext context, Color accent, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _handleSaveDhikr(
    BuildContext context,
    AppThemeColors colors,
    AppLocalizations l10n,
    bool isEditMode,
  ) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showErrorSnackBar(
        context,
        l10n.isTurkish ? 'Lütfen zikir adını girin.' : 'Please enter dhikr name.',
      );
      return;
    }

    final target = int.tryParse(_targetController.text.trim()) ?? 33;
    final arabic = _arabicController.text.trim();
    final comp = ZikirsCompanion(
      name: drift.Value(name),
      arabic:
          arabic.isNotEmpty ? drift.Value(arabic) : const drift.Value.absent(),
      target: drift.Value(target),
      category: drift.Value(_selectedCategory),
      isFavorite: drift.Value(_isFavorite),
    );

    try {
      if (widget.onSave != null) {
        await widget.onSave!(comp);
      } else {
        final crud = ref.read(zikirCrudProvider);
        if (isEditMode && widget.zikir != null) {
          await crud.updateZikir(widget.zikir!.id, comp);
        } else {
          final newId = await crud.insertZikir(comp);
          await ref.read(selectedZikirIdProvider.notifier).select(newId);
        }
      }
      HapticService.selectionClick();
      if (!context.mounted) return;
      Navigator.of(context).pop();
      _showSuccessSnackBar(
        context,
        colors.accent,
        isEditMode
            ? (l10n.isTurkish ? "'$name' güncellendi!" : "'$name' updated!")
            : (l10n.isTurkish ? "'$name' zikri eklendi!" : "'$name' dhikr added!"),
      );
    } catch (e) {
      debugPrint('[AddEditZikirSheet] _handleSaveDhikr error: $e');
      if (context.mounted) {
        _showErrorSnackBar(
          context,
          l10n.isTurkish
              ? 'Kayıt sırasında hata oluştu: $e'
              : 'Failed to save dhikr: $e',
        );
      }
    }
  }

  Future<void> _handleTransferDhikr(
    BuildContext context,
    AppThemeColors colors,
    AppLocalizations l10n,
  ) async {
    final fallback =
        ref.read(zikirListStreamProvider).whenOrNull(data: (l) => l.firstOrNull);
    final target = _selectedTransferZikir ?? fallback;
    if (target == null) {
      _showErrorSnackBar(
        context,
        l10n.isTurkish
            ? 'Lütfen listeden bir zikir seçin.'
            : 'Please select a dhikr.',
      );
      return;
    }

    final amount = int.tryParse(_transferAmountController.text.trim());
    if (amount == null || amount <= 0) {
      _showErrorSnackBar(
        context,
        l10n.isTurkish
            ? 'Lütfen geçerli bir çekilen zikir miktarı girin.'
            : 'Please enter a valid recited amount.',
      );
      return;
    }

    try {
      await ref
          .read(zikirCrudProvider)
          .transferZikirCount(target: target, amount: amount);
      if (widget.onTransfer != null) {
        await widget.onTransfer!(target, amount);
      }
      HapticService.targetReached();
      if (context.mounted) {
        Navigator.of(context).pop();
        _showSuccessSnackBar(
          context,
          colors.accent,
          l10n.isTurkish
              ? "'${target.name}' için $amount zikir aktarıldı!"
              : "$amount dhikr imported for '${target.name}'!",
        );
      }
    } catch (e) {
      debugPrint('[AddEditZikirSheet] _handleTransferDhikr error: $e');
      if (context.mounted) {
        _showErrorSnackBar(
          context,
          l10n.isTurkish
              ? 'Aktarım sırasında hata oluştu: $e'
              : 'Failed to import dhikr count: $e',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final zikirsAsync = ref.watch(zikirListStreamProvider);
    final isEditMode = widget.zikir != null && widget.initialTabIndex == 0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: colors.borderStroke, width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: 8 + bottomInset,
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AddEditZikirSheetHeader(
              colors: colors,
              l10n: l10n,
              isEditMode: isEditMode,
              activeTabIndex: _activeTabIndex,
              onClose: () => Navigator.of(context).pop(),
            ),
            if (!isEditMode) ...[
              const SizedBox(height: 14),
              AddEditZikirTabSwitcher(
                colors: colors,
                l10n: l10n,
                activeTabIndex: _activeTabIndex,
                onSelectTab: (idx) {
                  _tabController.animateTo(idx);
                  setState(() => _activeTabIndex = idx);
                },
              ),
            ],
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: isEditMode || _activeTabIndex == 0
                    ? AddEditZikirFormTab(
                        colors: colors,
                        l10n: l10n,
                        nameController: _nameController,
                        targetController: _targetController,
                        arabicController: _arabicController,
                        quickTargets: _quickTargets,
                        categories: _categories,
                        selectedCategory: _selectedCategory,
                        isFavorite: _isFavorite,
                        onQuickTargetTap: (q) =>
                            setState(() => _targetController.text = q.toString()),
                        onCategoryChanged: (val) =>
                            setState(() => _selectedCategory = val),
                        onFavoriteChanged: (val) =>
                            setState(() => _isFavorite = val),
                      )
                    : TransferZikirFormTab(
                        colors: colors,
                        l10n: l10n,
                        zikirsAsync: zikirsAsync,
                        selectedZikir: _selectedTransferZikir,
                        amountController: _transferAmountController,
                        quickTransferAmounts: _quickTransferAmounts,
                        onSelectZikir: (z) =>
                            setState(() => _selectedTransferZikir = z),
                        onQuickIncrement: (amt) {
                          final current = int.tryParse(
                                  _transferAmountController.text.trim()) ??
                              0;
                          setState(() => _transferAmountController.text =
                              (current + amt).toString());
                        },
                        onClearAmount: () =>
                            setState(() => _transferAmountController.clear()),
                        onAmountChanged: () => setState(() {}),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            AddEditZikirActionRow(
              colors: colors,
              cancelLabel: l10n.commonCancel,
              primaryLabel: isEditMode
                  ? l10n.commonSave
                  : (_activeTabIndex == 0 ? l10n.commonAdd : l10n.commonImport),
              onCancel: () => Navigator.of(context).pop(),
              onPrimaryAction: () {
                if (isEditMode || _activeTabIndex == 0) {
                  _handleSaveDhikr(context, colors, l10n, isEditMode);
                } else {
                  _handleTransferDhikr(context, colors, l10n);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
