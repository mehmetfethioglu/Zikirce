import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../../kiler/presentation/widgets/quick_ingredient_add_sheet.dart';
import '../../domain/recipe_models.dart';
import 'recipe_catalog_filter_bar.dart';
import 'recipe_filter_sheet.dart';
import 'recipe_match_card.dart';

/// Streamlined explore view with compact search, single-row active filter bar,
/// modal multi-facet filter sheet, and clutter-free recipe match cards.
class RecipeCatalogExploreView extends StatefulWidget {
  final List<EvaluatedRecipeMatch> matches;
  final RecipeFilterTab selectedFilter;
  final String? selectedCategory;
  final String? selectedRegion;
  final String searchQuery;
  final FamilyProfile? activeProfile;
  final int pantryItemCount;
  final int readyNowCount;
  final int wasteSaverCount;
  final bool isLoading;
  final bool isCloudLoading;
  final bool cloudHasMore;
  final VoidCallback? onLoadMoreCloud;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<RecipeFilterTab> onFilterChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?>? onRegionChanged;
  final ValueChanged<EvaluatedRecipeMatch> onRecipeTap;
  final ValueChanged<EvaluatedRecipeMatch> onToggleFavorite;
  final ValueChanged<EvaluatedRecipeMatch> onQuickAddToPlan;
  final VoidCallback? onOpenCustomRecipeForm;
  final VoidCallback? onPantryUpdated;
  final List<PantryItem> rescueItems;
  final List<EvaluatedRecipeMatch> wasteRescueMatches;
  final ValueChanged<EvaluatedRecipeMatch>? onAddRescueRecipeToPlan;
  final Future<int> Function(List<DraftPantryAddition> drafts)?
      onBatchAddPantryItems;
  final RecipeDaypart? activeDaypart;

  const RecipeCatalogExploreView({
    super.key,
    required this.matches,
    required this.selectedFilter,
    required this.selectedCategory,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onCategoryChanged,
    required this.onRecipeTap,
    required this.onToggleFavorite,
    required this.onQuickAddToPlan,
    this.selectedRegion,
    this.onRegionChanged,
    this.activeProfile,
    this.pantryItemCount = 0,
    this.readyNowCount = 0,
    this.wasteSaverCount = 0,
    this.isLoading = false,
    this.isCloudLoading = false,
    this.cloudHasMore = false,
    this.onLoadMoreCloud,
    this.onOpenCustomRecipeForm,
    this.onPantryUpdated,
    this.rescueItems = const [],
    this.wasteRescueMatches = const [],
    this.onAddRescueRecipeToPlan,
    this.onBatchAddPantryItems,
    this.activeDaypart,
  });

  @override
  State<RecipeCatalogExploreView> createState() =>
      _RecipeCatalogExploreViewState();
}

class _RecipeCatalogExploreViewState extends State<RecipeCatalogExploreView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant RecipeCatalogExploreView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != oldWidget.searchQuery &&
        widget.searchQuery != _searchController.text) {
      _searchController.text = widget.searchQuery;
      _searchController.selection = TextSelection.collapsed(
        offset: widget.searchQuery.length,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openQuickIngredientAdd() async {
    await QuickIngredientAddSheet.show(
      context,
      onBatchAdd: widget.onBatchAddPantryItems,
    );
    if (!mounted) return;
    widget.onPantryUpdated?.call();
  }

  Future<void> _openFilterSheet() async {
    final result = await RecipeFilterSheet.show(
      context,
      initialFilter: widget.selectedFilter,
      initialRegion: widget.selectedRegion,
      initialCategory: widget.selectedCategory,
    );
    if (!mounted || result == null) return;

    if (result.filter != widget.selectedFilter) {
      widget.onFilterChanged(result.filter);
    }
    if (result.region != widget.selectedRegion) {
      widget.onRegionChanged?.call(result.region);
    }
    if (result.category != widget.selectedCategory) {
      widget.onCategoryChanged(result.category);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    widget.onSearchChanged('');
  }

  void _resetAllFilters() {
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
      widget.onSearchChanged('');
    }
    if (widget.selectedFilter != RecipeFilterTab.all) {
      widget.onFilterChanged(RecipeFilterTab.all);
    }
    if (widget.selectedCategory != null) {
      widget.onCategoryChanged(null);
    }
    if (widget.selectedRegion != null) {
      widget.onRegionChanged?.call(null);
    }
  }

  bool get _hasRegionFilter =>
      widget.selectedRegion != null &&
      widget.selectedRegion!.isNotEmpty &&
      widget.selectedRegion != TurkishRegionRegistry.all;

  @override
  Widget build(BuildContext context) {
    final bool hasActiveFilters = widget.selectedFilter != RecipeFilterTab.all ||
        widget.selectedCategory != null ||
        _hasRegionFilter ||
        widget.searchQuery.trim().isNotEmpty;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: RecipeSearchBar(
                        controller: _searchController,
                        hasQuery: widget.searchQuery.isNotEmpty,
                        onChanged: widget.onSearchChanged,
                        onClear: _clearSearch,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Özel Ev Tarifi Ekle',
                      child: InkWell(
                        onTap: widget.onOpenCustomRecipeForm,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: context.pastelSageTint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.post_add_rounded,
                            size: 20,
                            color: context.accentPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleRowSmartFilterBar(
                  selectedFilter: widget.selectedFilter,
                  selectedRegion: widget.selectedRegion,
                  selectedCategory: widget.selectedCategory,
                  readyNowCount: widget.readyNowCount,
                  wasteSaverCount: widget.wasteSaverCount,
                  activeProfile: widget.activeProfile,
                  onOpenFilterSheet: _openFilterSheet,
                  onFilterChanged: widget.onFilterChanged,
                  onRegionChanged: widget.onRegionChanged,
                  onCategoryChanged: widget.onCategoryChanged,
                  onClearAll: _resetAllFilters,
                ),
              ],
            ),
          ),
        ),
        if (widget.isLoading && widget.matches.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryEmerald,
              ),
            ),
          )
        else if (widget.matches.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: RecipeExploreEmptyState(
              selectedFilter: widget.selectedFilter,
              hasActiveFilters: hasActiveFilters,
              onResetFilters: _resetAllFilters,
              onQuickAddIngredient: _openQuickIngredientAdd,
              onOpenCustomRecipeForm: widget.onOpenCustomRecipeForm,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
            sliver: SliverList.separated(
              itemCount: widget.matches.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final match = widget.matches[index];
                return RecipeMatchCard(
                  key: ValueKey(match.recipe.id),
                  match: match,
                  onTap: () => widget.onRecipeTap(match),
                  onToggleFavorite: () => widget.onToggleFavorite(match),
                  onQuickAddToPlan: () => widget.onQuickAddToPlan(match),
                );
              },
            ),
          ),
        if (widget.matches.isNotEmpty &&
            (widget.cloudHasMore || widget.isCloudLoading))
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              child: widget.isCloudLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.primaryEmerald,
                        ),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: widget.onLoadMoreCloud,
                      icon: const Icon(Icons.cloud_download_outlined, size: 18),
                      label: const Text(
                        'Daha Fazla Bulut Tarifi Yükle (23.933+)',
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}
