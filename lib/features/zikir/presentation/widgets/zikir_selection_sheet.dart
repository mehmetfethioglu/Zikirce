import 'dart:async';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/zikir_seed_data.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/zikir_providers.dart';
import 'add_edit_zikir_sheet.dart';
import 'zikir_selection_carousel_footer.dart';
import 'zikir_selection_header_and_filters.dart';
import 'zikir_vakur_card.dart';

/// Card-based Dhikr Selection BottomSheet for ZikirCounterScreen with
/// "Add New Dhikr" & "Import from Tasbeeh" actions, search, and category filters.
class ZikirSelectionSheet extends ConsumerStatefulWidget {
  final FutureOr<void> Function()? onBeforeSelectZikir;

  const ZikirSelectionSheet({
    super.key,
    this.onBeforeSelectZikir,
  });

  static Future<void> show(
    BuildContext context, {
    FutureOr<void> Function()? onBeforeSelectZikir,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ZikirSelectionSheet(
        onBeforeSelectZikir: onBeforeSelectZikir,
      ),
    );
  }

  @override
  ConsumerState<ZikirSelectionSheet> createState() =>
      _ZikirSelectionSheetState();
}

class _ZikirSelectionSheetState extends ConsumerState<ZikirSelectionSheet> {
  int _selectedCategoryIndex = 0;
  String _searchQuery = '';
  int _currentPage = 0;
  bool _didAlignInitialZikir = false;
  int? _pendingFocusZikirId;
  final Set<int> _expandedZikirIds = <int>{};

  final TextEditingController _searchController = TextEditingController();
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    final initialList = ref.read(zikirListStreamProvider).valueOrNull;
    final selectedId = ref.read(selectedZikirIdProvider);
    int initialIndex = 0;
    if (initialList != null && initialList.isNotEmpty && selectedId != null) {
      final sorted = ZikirSeedData.sortBySeedOrder(initialList);
      final foundIdx = sorted.indexWhere((z) => z.id == selectedId);
      if (foundIdx >= 0) {
        initialIndex = foundIdx;
        _didAlignInitialZikir = true;
      }
    }
    _currentPage = initialIndex;
    _pageController = PageController(
      viewportFraction: 0.90,
      initialPage: initialIndex,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _resetCarouselToFirstPage() {
    _currentPage = 0;
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _goToPage(int targetPage, int maxLength) {
    if (maxLength <= 0) return;
    final clamped = targetPage.clamp(0, maxLength - 1);
    if (clamped == _currentPage) return;
    HapticService.selectionClick();
    setState(() => _currentPage = clamped);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        clamped,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleExplanation(int zikirId) {
    HapticService.selectionClick();
    setState(() {
      if (_expandedZikirIds.contains(zikirId)) {
        _expandedZikirIds.remove(zikirId);
      } else {
        _expandedZikirIds.add(zikirId);
      }
    });
  }

  Future<void> _saveNewZikir(Insertable<Zikir> comp) async {
    await widget.onBeforeSelectZikir?.call();
    final newId = await ref.read(zikirCrudProvider).insertZikir(comp);
    await ref.read(selectedZikirIdProvider.notifier).select(newId);
    if (mounted) {
      setState(() {
        _selectedCategoryIndex = 0;
        _searchQuery = '';
        _searchController.clear();
        _pendingFocusZikirId = newId;
      });
    }
  }

  Future<void> _modifyZikir(
    int zikirId,
    Insertable<Zikir> comp,
    AppLocalizations l10n, {
    bool rethrowOnError = false,
  }) async {
    try {
      await ref.read(zikirCrudProvider).updateZikir(zikirId, comp);
    } catch (e) {
      debugPrint('[ZikirSelectionSheet] Zikir güncelleme hatası: $e');
      if (rethrowOnError) rethrow;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isTurkish ? 'Güncellenemedi: $e' : 'Update failed: $e',
            ),
          ),
        );
      }
    }
  }

  Future<void> _removeZikir(int zikirId, AppLocalizations l10n) async {
    try {
      await ref.read(zikirCrudProvider).deleteZikir(zikirId);
      if (mounted && _currentPage > 0) {
        setState(() => _currentPage = _currentPage - 1);
      }
    } catch (e) {
      debugPrint('[ZikirSelectionSheet] Zikir silme hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isTurkish ? 'Silinemedi: $e' : 'Delete failed: $e',
            ),
          ),
        );
      }
    }
  }

  void _alignCarouselIfNeeded(List<Zikir> filtered, int? selectedZikirId) {
    final targetId = _pendingFocusZikirId ??
        (!_didAlignInitialZikir ? selectedZikirId : null);
    if (targetId == null || filtered.isEmpty) return;

    final idx = filtered.indexWhere((z) => z.id == targetId);
    if (idx < 0) return;

    _didAlignInitialZikir = true;
    _pendingFocusZikirId = null;
    if (idx == _currentPage) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _currentPage = idx);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(idx);
      }
    });
  }

  Future<void> _openImportSheet(Zikir? activeCardZikir) async {
    HapticService.selectionClick();
    if (activeCardZikir != null) {
      await ref
          .read(zikirCounterNotifierProvider(activeCardZikir.id).notifier)
          .flushPending();
    }
    if (!mounted) return;
    await AddEditZikirSheet.show(
      context,
      zikir: activeCardZikir,
      initialTabIndex: 1,
      onSave: _saveNewZikir,
    );
  }

  Future<void> _selectAndClose(Zikir zikir) async {
    HapticService.selectionClick();
    await widget.onBeforeSelectZikir?.call();
    await ref.read(selectedZikirIdProvider.notifier).select(zikir.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isFocusMode = ref.watch(isZikirFocusModeProvider.select((v) => v));
    final isDark = Theme.of(context).brightness == Brightness.dark || isFocusMode;
    final zikirsAsync = ref.watch(zikirListStreamProvider);
    final selectedZikirId = ref.watch(selectedZikirIdProvider.select((v) => v));
    final mediaQuery = MediaQuery.of(context);
    final maxHeight =
        (mediaQuery.size.height - mediaQuery.padding.top - 12).clamp(220.0, 780.0);
    final sheetHeight = (mediaQuery.size.height * 0.86).clamp(220.0, maxHeight);
    final isKeyboardOpen = mediaQuery.viewInsets.bottom > 40;
    final filtered = ZikirCardStyleHelper.filterAndSort(
      zikirs: zikirsAsync.valueOrNull ?? const <Zikir>[],
      selectedCategoryIndex: _selectedCategoryIndex,
      searchQuery: _searchQuery,
    );
    if (zikirsAsync.hasValue && filtered.isNotEmpty) {
      _alignCarouselIfNeeded(filtered, selectedZikirId);
    }
    final activeCardZikir = filtered.isNotEmpty
        ? filtered[_currentPage.clamp(0, filtered.length - 1)]
        : ref.read(currentZikirProvider);

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: sheetHeight),
        child: Container(
          height: sheetHeight,
          padding: const EdgeInsets.only(top: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F1A17) : colors.bottomSheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: colors.borderStroke, width: 1.2)),
          ),
          child: SafeArea(
            top: false,
            bottom: !isKeyboardOpen,
            child: Column(
              children: [
                ZikirSelectionHeader(
                  colors: colors,
                  l10n: l10n,
                  isKeyboardOpen: isKeyboardOpen,
                  onAddNewTap: () {
                    HapticService.selectionClick();
                    AddEditZikirSheet.show(
                      context,
                      initialTabIndex: 0,
                      onSave: _saveNewZikir,
                    );
                  },
                  onImportTap: () => _openImportSheet(activeCardZikir),
                ),
                ZikirSelectionSearchAndFilters(
                  colors: colors,
                  l10n: l10n,
                  searchController: _searchController,
                  searchQuery: _searchQuery,
                  categories: ZikirCardStyleHelper.getCategories(l10n),
                  selectedCategoryIndex: _selectedCategoryIndex,
                  onSearchChanged: (val) => setState(() {
                    _searchQuery = val.trim().toLowerCase();
                    _resetCarouselToFirstPage();
                  }),
                  onClearSearch: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _resetCarouselToFirstPage();
                    });
                  },
                  onCategorySelected: (idx) {
                    if (_selectedCategoryIndex == idx) return;
                    HapticService.selectionClick();
                    setState(() {
                      _selectedCategoryIndex = idx;
                      _resetCarouselToFirstPage();
                    });
                  },
                ),
                Expanded(
                  child: ZikirSelectionCarouselArea(
                    zikirsAsync: zikirsAsync,
                    filtered: filtered,
                    currentPage: _currentPage,
                    selectedZikirId: selectedZikirId,
                    expandedZikirIds: _expandedZikirIds,
                    pageController: _pageController,
                    colors: colors,
                    l10n: l10n,
                    isDark: isDark,
                    isKeyboardOpen: isKeyboardOpen,
                    arabicFontFamily: ref.watch(arabicFontFamilyProvider.select((v) => v)),
                    isBoldArabic: ref.watch(isBoldArabicProvider.select((v) => v)),
                    highlightDivine: ref.watch(highlightDivineWordsProvider.select((v) => v)),
                    onPageChanged: (idx) {
                      HapticService.selectionClick();
                      setState(() => _currentPage = idx);
                    },
                    onGoToPage: _goToPage,
                    onToggleExpand: _toggleExplanation,
                    onToggleFavorite: (z) => _modifyZikir(
                      z.id,
                      ZikirsCompanion(isFavorite: Value(!z.isFavorite)),
                      l10n,
                    ),
                    onSaveEdit: (id, comp) =>
                        _modifyZikir(id, comp, l10n, rethrowOnError: true),
                    onResetCount: (id) => _modifyZikir(
                      id,
                      const ZikirsCompanion(currentCount: Value(0), lap: Value(0)),
                      l10n,
                    ),
                    onDelete: (id) => _removeZikir(id, l10n),
                    onStartZikir: _selectAndClose,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
