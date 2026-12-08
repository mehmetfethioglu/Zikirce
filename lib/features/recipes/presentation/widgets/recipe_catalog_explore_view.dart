import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../../kiler/presentation/widgets/quick_ingredient_add_sheet.dart';
import '../../domain/recipe_models.dart';
import '../../domain/recipe_taste_profile.dart';
import 'recipe_catalog_filter_bar.dart';
import 'recipe_filter_sheet.dart';
import 'recipe_match_card.dart';
import 'recipe_taste_controls.dart';
import 'recipe_taste_swipe_deck.dart';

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
  final RecipeTasteProfile tasteProfile;
  final ValueChanged<EvaluatedRecipeMatch>? onSwipeRight;
  final ValueChanged<EvaluatedRecipeMatch>? onSwipeLeft;
  final VoidCallback? onUndoSwipe;
  final VoidCallback? onResetTaste;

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
    this.tasteProfile = RecipeTasteProfile.empty,
    this.onSwipeRight,
    this.onSwipeLeft,
    this.onUndoSwipe,
    this.onResetTaste,
  });

  @override
  State<RecipeCatalogExploreView> createState() =>
      _RecipeCatalogExploreViewState();
}

class _RecipeCatalogExploreViewState extends State<RecipeCatalogExploreView> {
  late final TextEditingController _searchController;
  bool _isSwipeMode = false;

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
    final Widget headerBlock = _ExploreTopBar(
      view: widget,
      searchController: _searchController,
      isSwipeMode: _isSwipeMode,
      onClearSearch: _clearSearch,
      onToggleSwipeMode: () => setState(() => _isSwipeMode = !_isSwipeMode),
      onOpenFilterSheet: _openFilterSheet,
      onClearAll: _resetAllFilters,
    );

    if (_isSwipeMode) {
      final deck = RecipeTasteAffinityIndex.buildDiscoverySwipeDeck(
        matches: widget.matches,
        profile: widget.tasteProfile,
      );
      return Column(
        children: [
          headerBlock,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: RecipeTasteSwipeDeck(
                cards: deck,
                likedCount: widget.tasteProfile.likedIds.length,
                dislikedCount: widget.tasteProfile.dislikedIds.length,
                canUndo: widget.tasteProfile.canUndo,
                onSwipeRight: (m) => widget.onSwipeRight?.call(m),
                onSwipeLeft: (m) => widget.onSwipeLeft?.call(m),
                onUndo: () => widget.onUndoSwipe?.call(),
                onTapCard: widget.onRecipeTap,
                onResetPreferences: widget.onResetTaste,
                onBackToList: () => setState(() => _isSwipeMode = false),
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: headerBlock),
        if (widget.searchQuery.trim().isEmpty && widget.onSwipeRight != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: RecipeTasteStatusBanner(
                likedCount: widget.tasteProfile.likedIds.length,
                dislikedCount: widget.tasteProfile.dislikedIds.length,
                onOpenSwipe: () => setState(() => _isSwipeMode = true),
                onReset: widget.onResetTaste,
              ),
            ),
          ),
        if (widget.isLoading && widget.matches.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryEmerald),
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
                  tasteVote: widget.tasteProfile.voteFor(match.recipe.id),
                  onTap: () => widget.onRecipeTap(match),
                  onToggleFavorite: () => widget.onToggleFavorite(match),
                  onQuickAddToPlan: () => widget.onQuickAddToPlan(match),
                );
              },
            ),
          ),
        if (widget.matches.isNotEmpty &&
            (widget.cloudHasMore || widget.isCloudLoading))
          _CloudMoreSliver(
            isCloudLoading: widget.isCloudLoading,
            onLoadMoreCloud: widget.onLoadMoreCloud,
          ),
      ],
    );
  }
}

class _ExploreTopBar extends StatelessWidget {
  final RecipeCatalogExploreView view;
  final TextEditingController searchController;
  final bool isSwipeMode;
  final VoidCallback onClearSearch;
  final VoidCallback onToggleSwipeMode;
  final VoidCallback onOpenFilterSheet;
  final VoidCallback onClearAll;

  const _ExploreTopBar({
    required this.view,
    required this.searchController,
    required this.isSwipeMode,
    required this.onClearSearch,
    required this.onToggleSwipeMode,
    required this.onOpenFilterSheet,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: RecipeSearchBar(
                  controller: searchController,
                  hasQuery: view.searchQuery.isNotEmpty,
                  onChanged: view.onSearchChanged,
                  onClear: onClearSearch,
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: isSwipeMode ? 'Liste Görünümü' : 'Kaydırarak Seç',
                child: InkWell(
                  onTap: onToggleSwipeMode,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: isSwipeMode ? context.accentPrimary : context.pastelSageTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isSwipeMode ? Icons.view_list_rounded : Icons.swipe_rounded,
                      size: 20,
                      color: isSwipeMode ? context.onAccentPrimary : context.accentPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Özel Ev Tarifi Ekle',
                child: InkWell(
                  onTap: view.onOpenCustomRecipeForm,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: context.pastelSageTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.post_add_rounded, size: 20, color: context.accentPrimary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleRowSmartFilterBar(
            selectedFilter: view.selectedFilter,
            selectedRegion: view.selectedRegion,
            selectedCategory: view.selectedCategory,
            readyNowCount: view.readyNowCount,
            wasteSaverCount: view.wasteSaverCount,
            activeProfile: view.activeProfile,
            onOpenFilterSheet: onOpenFilterSheet,
            onFilterChanged: view.onFilterChanged,
            onRegionChanged: view.onRegionChanged,
            onCategoryChanged: view.onCategoryChanged,
            onClearAll: onClearAll,
          ),
        ],
      ),
    );
  }
}

class _CloudMoreSliver extends StatelessWidget {
  final bool isCloudLoading;
  final VoidCallback? onLoadMoreCloud;
  const _CloudMoreSliver({required this.isCloudLoading, required this.onLoadMoreCloud});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        child: isCloudLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primaryEmerald),
                ),
              )
            : OutlinedButton.icon(
                onPressed: onLoadMoreCloud,
                icon: const Icon(Icons.cloud_download_outlined, size: 18),
                label: const Text('Daha Fazla Bulut Tarifi Yükle (23.933+)'),
              ),
      ),
    );
  }
}
