import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../domain/recipe_models.dart';

class RecipeSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const RecipeSearchBar({
    super.key,
    required this.controller,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: TextStyle(color: context.textPrimaryColor, fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Tarif veya malzeme ara...',
        hintStyle: TextStyle(color: context.textSecondaryColor, fontSize: 12.5),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryEmerald, size: 20),
        suffixIcon: hasQuery
            ? IconButton(
                onPressed: onClear,
                tooltip: 'Aramayı Temizle',
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            : null,
        filled: true,
        fillColor: context.surfaceColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryEmerald, width: 1.5),
        ),
      ),
    );
  }
}

class SingleRowSmartFilterBar extends StatelessWidget {
  final RecipeFilterTab selectedFilter;
  final String? selectedRegion;
  final String? selectedCategory;
  final int readyNowCount;
  final int wasteSaverCount;
  final FamilyProfile? activeProfile;
  final VoidCallback onOpenFilterSheet;
  final ValueChanged<RecipeFilterTab> onFilterChanged;
  final ValueChanged<String?>? onRegionChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onClearAll;

  const SingleRowSmartFilterBar({
    super.key,
    required this.selectedFilter,
    required this.selectedRegion,
    required this.selectedCategory,
    required this.readyNowCount,
    required this.wasteSaverCount,
    required this.activeProfile,
    required this.onOpenFilterSheet,
    required this.onFilterChanged,
    required this.onRegionChanged,
    required this.onCategoryChanged,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasFilterTab = selectedFilter != RecipeFilterTab.all;
    final TurkishRegionMeta? regionMeta = (selectedRegion != null &&
            selectedRegion!.isNotEmpty &&
            selectedRegion != TurkishRegionRegistry.all)
        ? TurkishRegionRegistry.findById(selectedRegion)
        : null;
    final RecipeCategoryMeta? categoryMeta = RecipeCategoryRegistry.findById(selectedCategory);
    final int activeCount =
        (hasFilterTab ? 1 : 0) + (regionMeta != null ? 1 : 0) + (categoryMeta != null ? 1 : 0);

    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _FilterTriggerButton(activeCount: activeCount, onTap: onOpenFilterSheet),
            const SizedBox(width: 7),
            if (activeCount > 0) ...[
              if (hasFilterTab) ...[
                _SelectedFacetChip(
                  label: '${selectedFilter.label} ×',
                  accent: AppColors.primaryEmerald,
                  onTap: () => onFilterChanged(RecipeFilterTab.all),
                ),
                const SizedBox(width: 6),
              ],
              if (regionMeta != null) ...[
                _SelectedFacetChip(
                  label: '${regionMeta.emoji} ${regionMeta.shortLabel} ×',
                  accent: AppColors.cautionGold,
                  onTap: () => onRegionChanged?.call(null),
                ),
                const SizedBox(width: 6),
              ],
              if (categoryMeta != null) ...[
                _SelectedFacetChip(
                  label: '${categoryMeta.emoji} ${categoryMeta.shortLabel} ×',
                  accent: AppColors.primaryMint,
                  onTap: () => onCategoryChanged(null),
                ),
                const SizedBox(width: 6),
              ],
              if (activeCount >= 2)
                TextButton(
                  onPressed: onClearAll,
                  style: TextButton.styleFrom(
                    foregroundColor: context.textSecondaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Temizle', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
            ] else ...[
              _QuickSummaryChip(
                label: '✅ Hazır ($readyNowCount)',
                accent: AppColors.primaryEmerald,
                onTap: () => onFilterChanged(RecipeFilterTab.readyNow),
              ),
              if (wasteSaverCount > 0) ...[
                const SizedBox(width: 6),
                _QuickSummaryChip(
                  label: '♻️ İsraf Önleyici ($wasteSaverCount)',
                  accent: AppColors.cautionGold,
                  onTap: () => onFilterChanged(RecipeFilterTab.wasteSaver),
                ),
              ],
              if (activeProfile != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryEmerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '🛡️ ${activeProfile!.profileName}',
                    style: const TextStyle(color: AppColors.primaryEmerald, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterTriggerButton extends StatelessWidget {
  final int activeCount;
  final VoidCallback onTap;

  const _FilterTriggerButton({required this.activeCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool hasActive = activeCount > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: hasActive ? AppColors.primaryEmerald : context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune_rounded, size: 15, color: hasActive ? Colors.white : context.textPrimaryColor),
            const SizedBox(width: 5),
            Text(
              hasActive ? 'Filtrele ($activeCount)' : 'Filtrele',
              style: TextStyle(
                color: hasActive ? Colors.white : context.textPrimaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedFacetChip extends StatelessWidget {
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _SelectedFacetChip({required this.label, required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.65)),
        ),
        child: Text(label, style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w800)),
      ),
    );
  }
}

class _QuickSummaryChip extends StatelessWidget {
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _QuickSummaryChip({required this.label, required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: TextStyle(color: context.textPrimaryColor, fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class RecipeExploreEmptyState extends StatelessWidget {
  final RecipeFilterTab selectedFilter;
  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final VoidCallback onQuickAddIngredient;
  final VoidCallback? onOpenCustomRecipeForm;

  const RecipeExploreEmptyState({
    super.key,
    required this.selectedFilter,
    required this.hasActiveFilters,
    required this.onResetFilters,
    required this.onQuickAddIngredient,
    required this.onOpenCustomRecipeForm,
  });

  @override
  Widget build(BuildContext context) {
    final isCustomTab = selectedFilter == RecipeFilterTab.custom;
    final isFavTab = selectedFilter == RecipeFilterTab.favorites;

    final title = isCustomTab
        ? 'Henüz özel tarif eklemediniz'
        : isFavTab
            ? 'Henüz favori tarifiniz yok'
            : 'Aradığınız kriterlere uygun tarif bulunamadı';
    final subtitle = isCustomTab
        ? 'Kendi ev tariflerinizi ekleyin, dolabınızdaki malzemelerle otomatik eşleşsin.'
        : isFavTab
            ? 'Beğendiğiniz tariflerdeki kalp simgesine dokunarak favorilere ekleyin.'
            : 'Filtreleri temizleyebilir veya dolabınıza yeni malzeme ekleyebilirsiniz.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isCustomTab ? '📝' : isFavTab ? '❤️' : '🍲', style: const TextStyle(fontSize: 42)),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textSecondaryColor, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (isCustomTab && onOpenCustomRecipeForm != null)
                  ElevatedButton.icon(
                    onPressed: onOpenCustomRecipeForm,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('İlk Özel Tarifi Oluştur'),
                  ),
                if (hasActiveFilters)
                  OutlinedButton.icon(
                    onPressed: onResetFilters,
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
                    label: const Text('Filtreleri Temizle'),
                  ),
                OutlinedButton.icon(
                  onPressed: onQuickAddIngredient,
                  icon: const Icon(Icons.kitchen_rounded, size: 17),
                  label: const Text('Dolaba Malzeme Ekle'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
