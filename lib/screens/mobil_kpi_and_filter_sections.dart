import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';
import '../features/pdks/presentation/screens/hasibu_settings_view.dart';
import '../providers/mobil_arayuz_iyilestirme_provider.dart';

/// Arama ve Şube Filtreleme Bölümü.
class MobileFilterAndSearchSection extends ConsumerStatefulWidget {
  const MobileFilterAndSearchSection({super.key});

  @override
  ConsumerState<MobileFilterAndSearchSection> createState() =>
      _MobileFilterAndSearchSectionState();
}

class _MobileFilterAndSearchSectionState
    extends ConsumerState<MobileFilterAndSearchSection> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(pdksDashboardProvider).searchQuery;
    _searchController = TextEditingController(text: initial);
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (!mounted) return;
    final text = _searchController.text;
    final normalized = text.trim().isEmpty ? '' : text;
    if (ref.read(pdksDashboardProvider).searchQuery != normalized) {
      ref.read(pdksDashboardProvider.notifier).setSearchQuery(text);
    }
    if (ref.read(mobileUiProvider).quickSearchQuery != normalized) {
      ref.read(mobileUiProvider.notifier).setQuickSearchQuery(normalized);
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(
      pdksDashboardProvider.select((s) => s.searchQuery),
      (_, next) {
        if (_searchController.text != next) {
          _searchController.value = TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          );
        }
      },
    );

    final branches = ref.watch(pdksDashboardProvider.select((s) => s.branches));
    final activeQuery =
        ref.watch(pdksDashboardProvider.select((s) => s.searchQuery));
    final isBranchScoped =
        ref.watch(pdksDashboardProvider.select((s) => s.isBranchScoped));
    final isSingleBranchScoped = ref.watch(
      pdksDashboardProvider.select((s) => s.isSingleBranchScoped),
    );
    final selectedBranchId = ref.watch(
      pdksDashboardProvider.select((s) => s.effectiveSelectedBranchId),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MobileBranchFilterRow(
            branches: branches,
            isBranchScoped: isBranchScoped,
            isSingleBranchScoped: isSingleBranchScoped,
            selectedBranchId: selectedBranchId,
            onSelectBranch: (id) =>
                ref.read(pdksDashboardProvider.notifier).setBranchFilter(id),
          ),
          const SizedBox(height: 8),
          _MobileSearchField(
            controller: _searchController,
            hasQuery: activeQuery.isNotEmpty,
            onChanged: (val) {
              ref.read(pdksDashboardProvider.notifier).setSearchQuery(val);
              ref.read(mobileUiProvider.notifier).setQuickSearchQuery(val);
            },
            onClear: () {
              _searchController.clear();
              ref.read(pdksDashboardProvider.notifier).clearSearchQuery();
              ref.read(mobileUiProvider.notifier).clearSearch();
            },
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _MobileBranchFilterRow extends StatelessWidget {
  final List<Branch> branches;
  final bool isBranchScoped;
  final bool isSingleBranchScoped;
  final int? selectedBranchId;
  final ValueChanged<int?> onSelectBranch;

  const _MobileBranchFilterRow({
    required this.branches,
    required this.isBranchScoped,
    required this.isSingleBranchScoped,
    required this.selectedBranchId,
    required this.onSelectBranch,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (isSingleBranchScoped)
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.lock_outline_rounded, size: 13),
              label: Text(
                branches
                        .where((b) => b.id == selectedBranchId)
                        .map((b) => b.name)
                        .firstOrNull ??
                    'Yetkili Şube #$selectedBranchId',
                style: const TextStyle(fontSize: 11.5),
              ),
              selected: true,
              onSelected: null,
            )
          else ...[
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              avatar: isBranchScoped
                  ? const Icon(Icons.lock_outline_rounded, size: 13)
                  : null,
              label: Text(
                isBranchScoped ? 'Yetkili (${branches.length})' : 'Tümü',
                style: const TextStyle(fontSize: 11.5),
              ),
              selected: selectedBranchId == null,
              onSelected: (_) => onSelectBranch(null),
            ),
            const SizedBox(width: 6),
            for (final b in branches) ...[
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  b.hasTerminal
                      ? Icons.face_retouching_natural
                      : Icons.storefront,
                  size: 13,
                ),
                label: Text(b.name, style: const TextStyle(fontSize: 11.5)),
                selected: selectedBranchId == b.id,
                onSelected: (_) => onSelectBranch(b.id),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ],
      ),
    );
  }
}

class _MobileSearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _MobileSearchField({
    required this.controller,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return TextField(
      key: const ValueKey('mobile_pdks_search_field'),
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Personel adı, kart no veya bölüm ara...',
        hintStyle: TextStyle(fontSize: 12.5, color: pal.textMuted),
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        suffixIcon: hasQuery
            ? IconButton(
                key: const ValueKey('mobile_pdks_clear_search_button'),
                tooltip: 'Aramayı Temizle',
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: onClear,
              )
            : null,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        fillColor: pal.card,
      ),
    );
  }
}
