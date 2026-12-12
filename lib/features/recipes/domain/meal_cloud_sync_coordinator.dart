import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../kiler/domain/kiler_models.dart';
import '../../monetization/domain/kilerce_pro_models.dart';
import 'kilerce_cloud_recipe_gateway.dart';
import 'recipe_models.dart';

/// Coordinates Cloudflare D1 recipe queries, TTL cache, detail hydration, and R2 media signing.
class MealCloudSyncCoordinator {
  static const Duration _cloudCacheTtl = Duration(minutes: 10);
  static const int _maxCloudCacheEntries = 24;
  static const Duration _pantryRefreshDebounce = Duration(milliseconds: 800);
  static const Duration _searchRefreshDebounce = Duration(milliseconds: 400);
  static const Duration _builtinPhotosTtl = Duration(hours: 12);

  final KilerceCloudRecipeGateway? _cloudGateway;
  final MealModuleState Function() _readState;
  final void Function(MealModuleState) _writeRawState;
  final void Function(MealModuleState) _commitDerivedState;
  final bool Function() _isMounted;
  final List<PantryItem> Function() _readPantryItems;
  final DateTime Function() _nowProvider;
  final Map<String, String> _builtinRecipeR2Paths;

  Timer? _cloudSearchDebounce;
  int _cloudRequestSeq = 0;
  final Map<String, _CloudQueryCacheEntry> _cloudQueryCache = {};
  String? _activeCloudQueryKey;
  String? _inFlightCloudQueryKey;
  bool _isRecipesTabActive;
  bool _cloudRefreshDirty = false;
  DateTime? _builtinPhotosHydratedAt;
  bool _isHydratingBuiltinPhotos = false;

  MealCloudSyncCoordinator({
    required this._cloudGateway,
    required this._readState,
    required this._writeRawState,
    required this._commitDerivedState,
    required this._isMounted,
    required this._readPantryItems,
    required this._nowProvider,
    this._builtinRecipeR2Paths = const {},
    bool initialTabActive = true,
  }) : _isRecipesTabActive = initialTabActive;

  bool get isRecipesTabActive => _isRecipesTabActive;

  void onTabFocusChanged({
    required bool active,
    required bool daypartChanged,
  }) {
    final bool wasActive = _isRecipesTabActive;
    _isRecipesTabActive = active;
    if (!active) {
      _cloudSearchDebounce?.cancel();
      return;
    }
    if (daypartChanged) {
      _commitDerivedState(_readState());
    }
    if (_cloudGateway != null) {
      unawaited(hydrateBuiltinRecipePhotos());
    }
    final state = _readState();
    if ((wasActive && !_cloudRefreshDirty) ||
        _cloudGateway == null ||
        state.isCloudLoading) {
      return;
    }
    if (_cloudRefreshDirty || _activeCloudQueryKey == null) {
      _cloudRefreshDirty = false;
      unawaited(refreshCloudRecipes(resetPage: true));
    }
  }

  void onPostLoadAll() {
    unawaited(hydrateBuiltinRecipePhotos());
    if (_isRecipesTabActive) {
      unawaited(refreshCloudRecipes(resetPage: true));
    } else {
      _cloudRefreshDirty = true;
    }
  }

  void onPantrySignatureChanged() {
    if (!_isRecipesTabActive) {
      _cloudRefreshDirty = true;
      _cloudSearchDebounce?.cancel();
      return;
    }
    scheduleRefresh(
      immediate: false,
      debounceDuration: _pantryRefreshDebounce,
    );
  }

  void scheduleRefresh({
    required bool immediate,
    Duration? debounceDuration,
  }) {
    if (_cloudGateway == null) return;
    if (!_isRecipesTabActive) {
      _cloudRefreshDirty = true;
      _cloudSearchDebounce?.cancel();
      return;
    }
    _cloudSearchDebounce?.cancel();
    if (immediate) {
      unawaited(refreshCloudRecipes(resetPage: true));
      return;
    }
    _cloudSearchDebounce = Timer(
      debounceDuration ?? _searchRefreshDebounce,
      () {
        if (_isMounted()) {
          unawaited(refreshCloudRecipes(resetPage: true));
        }
      },
    );
  }

  Future<void> refreshCloudRecipes({bool resetPage = true}) async {
    final gateway = _cloudGateway;
    final state = _readState();
    if (gateway == null || !_isMounted()) return;
    if (state.selectedFilter == RecipeFilterTab.favorites ||
        state.selectedFilter == RecipeFilterTab.custom) {
      return;
    }
    if (!resetPage && (state.isCloudLoading || !state.cloudHasMore)) return;

    final descriptor = _buildQueryDescriptor(state);
    if (resetPage && _tryServeFromCache(state, descriptor.queryKey)) {
      return;
    }

    final int targetPage = resetPage ? 1 : state.cloudPage + 1;
    final int reqSeq = ++_cloudRequestSeq;
    _inFlightCloudQueryKey = descriptor.queryKey;
    _writeRawState(state.copyWith(isCloudLoading: true));

    try {
      final CloudRecipeSearchPage page = descriptor.usePantryEndpoint
          ? await gateway.matchPantry(
              pantryTags: descriptor.pantryTags,
              expiringTags: descriptor.expiringTags,
              kilerceCategory: state.selectedCategory,
              limit: 20,
              offset: (targetPage - 1) * 20,
            )
          : await gateway.searchRecipes(
              query: descriptor.query,
              kilerceCategory: state.selectedCategory,
              regionId: state.selectedRegion,
              maxMinutes:
                  descriptor.maxMinutes > 0 ? descriptor.maxMinutes : null,
              page: targetPage,
              limit: 20,
            );
      if (!_isMounted() || reqSeq != _cloudRequestSeq) return;
      _commitCloudPage(
        queryKey: descriptor.queryKey,
        page: page,
        targetPage: targetPage,
        resetPage: resetPage,
      );
    } catch (e) {
      debugPrint('MealCloudSyncCoordinator.refreshCloudRecipes error: $e');
      if (!_isMounted() || reqSeq != _cloudRequestSeq) return;
      _inFlightCloudQueryKey = null;
      _writeRawState(_readState().copyWith(isCloudLoading: false));
    }
  }

  bool _tryServeFromCache(MealModuleState state, String queryKey) {
    if (_activeCloudQueryKey == queryKey &&
        !state.isCloudLoading &&
        state.cloudRecipes.isNotEmpty) {
      _cloudRefreshDirty = false;
      return true;
    }
    if (_inFlightCloudQueryKey == queryKey && state.isCloudLoading) {
      return true;
    }
    final _CloudQueryCacheEntry? cached = _cloudQueryCache[queryKey];
    if (cached != null &&
        _nowProvider().difference(cached.cachedAt) < _cloudCacheTtl) {
      _activeCloudQueryKey = queryKey;
      _cloudRefreshDirty = false;
      _commitDerivedState(
        state.copyWith(
          cloudRecipes: cached.items,
          isCloudLoading: false,
          cloudHasMore: cached.hasMore,
          cloudPage: cached.page,
        ),
      );
      return true;
    }
    return false;
  }

  void _commitCloudPage({
    required String queryKey,
    required CloudRecipeSearchPage page,
    required int targetPage,
    required bool resetPage,
  }) {
    final current = _readState();
    final List<KilerRecipe> nextCloud = resetPage
        ? page.items
        : [
            ...current.cloudRecipes,
            ...page.items.where(
              (item) => !current.cloudRecipes.any((e) => e.id == item.id),
            ),
          ];

    _activeCloudQueryKey = queryKey;
    _inFlightCloudQueryKey = null;
    _cloudRefreshDirty = false;
    _cloudQueryCache.remove(queryKey);
    if (_cloudQueryCache.length >= _maxCloudCacheEntries) {
      _cloudQueryCache.remove(_cloudQueryCache.keys.first);
    }
    _cloudQueryCache[queryKey] = _CloudQueryCacheEntry(
      items: nextCloud,
      hasMore: page.hasMore,
      page: targetPage,
      cachedAt: _nowProvider(),
    );
    _commitDerivedState(
      current.copyWith(
        cloudRecipes: nextCloud,
        isCloudLoading: false,
        cloudHasMore: page.hasMore,
        cloudPage: targetPage,
      ),
    );
  }

  _CloudQueryDescriptor _buildQueryDescriptor(MealModuleState state) {
    final pantryItems = _readPantryItems();
    final pantryTags = pantryItems
        .map((e) => e.normalizedTag.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final expiringTags = pantryItems
        .where((e) => e.isExpiringSoon || e.isExpired)
        .map((e) => e.normalizedTag.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final query = state.searchQuery.trim();
    final bool usePantryEndpoint = query.isEmpty &&
        state.selectedRegion == null &&
        pantryTags.isNotEmpty &&
        (state.selectedFilter == RecipeFilterTab.all ||
            state.selectedFilter == RecipeFilterTab.readyNow ||
            state.selectedFilter == RecipeFilterTab.wasteSaver ||
            state.selectedFilter == RecipeFilterTab.almostReady);
    final int maxMinutes =
        state.selectedFilter == RecipeFilterTab.quick ? 20 : 0;
    final String queryKey = usePantryEndpoint
        ? 'pantry|cat:${state.selectedCategory ?? ''}|tags:${pantryTags.join(',')}|exp:${expiringTags.join(',')}'
        : 'search|q:$query|cat:${state.selectedCategory ?? ''}|reg:${state.selectedRegion ?? ''}|max:$maxMinutes';

    return _CloudQueryDescriptor(
      queryKey: queryKey,
      query: query,
      usePantryEndpoint: usePantryEndpoint,
      pantryTags: pantryTags,
      expiringTags: expiringTags,
      maxMinutes: maxMinutes,
    );
  }

  Future<CloudRecipeDetailResult> loadCloudRecipeDetail(String recipeId) async {
    final cleanId = recipeId.trim();
    final state = _readState();
    final cached = state.hydratedCloudRecipes[cleanId];
    if (cached != null && cached.steps.isNotEmpty) {
      return CloudRecipeDetailSuccess(
        recipe: cached,
        entitlement: const KilerceEntitlementSnapshot(isPro: true),
      );
    }
    final gateway = _cloudGateway;
    if (gateway == null) {
      return const CloudRecipeDetailFailure(
        'Tarif detayı şu an çevrimdışı modda açılamıyor.',
      );
    }
    final result = await gateway.fetchRecipeDetail(cleanId);
    if (!_isMounted()) return result;
    if (result is CloudRecipeDetailSuccess) {
      final latest = _readState();
      final updatedHydrated =
          Map<String, KilerRecipe>.from(latest.hydratedCloudRecipes)
            ..[cleanId] = result.recipe;
      _commitDerivedState(latest.copyWith(hydratedCloudRecipes: updatedHydrated));
    }
    return result;
  }

  Future<void> hydrateBuiltinRecipePhotos() async {
    final gateway = _cloudGateway;
    final state = _readState();
    if (gateway == null ||
        !_isMounted() ||
        _isHydratingBuiltinPhotos ||
        _builtinRecipeR2Paths.isEmpty) {
      return;
    }
    final bool hasFresh = state.builtinSignedImageUrls.isNotEmpty &&
        _builtinPhotosHydratedAt != null &&
        _nowProvider().difference(_builtinPhotosHydratedAt!) < _builtinPhotosTtl;
    if (hasFresh) return;

    _isHydratingBuiltinPhotos = true;
    try {
      final urlsByRelPath = await gateway.signMediaBatch(
        _builtinRecipeR2Paths.values.toSet().toList(),
      );
      if (!_isMounted() || urlsByRelPath.isEmpty) return;
      final Map<String, String> byRecipeId = {};
      for (final entry in _builtinRecipeR2Paths.entries) {
        final signed = urlsByRelPath[entry.value];
        if (signed != null && signed.isNotEmpty) {
          byRecipeId[entry.key] = signed;
        }
      }
      if (byRecipeId.isEmpty) return;
      _builtinPhotosHydratedAt = _nowProvider();
      _commitDerivedState(
        _readState().copyWith(builtinSignedImageUrls: byRecipeId),
      );
    } catch (e) {
      debugPrint('MealCloudSyncCoordinator.hydrateBuiltinRecipePhotos error: $e');
    } finally {
      _isHydratingBuiltinPhotos = false;
    }
  }

  void dispose() {
    _cloudSearchDebounce?.cancel();
    _cloudSearchDebounce = null;
    _cloudQueryCache.clear();
  }
}

class _CloudQueryDescriptor {
  final String queryKey;
  final String query;
  final bool usePantryEndpoint;
  final List<String> pantryTags;
  final List<String> expiringTags;
  final int maxMinutes;

  const _CloudQueryDescriptor({
    required this.queryKey,
    required this.query,
    required this.usePantryEndpoint,
    required this.pantryTags,
    required this.expiringTags,
    required this.maxMinutes,
  });
}

class _CloudQueryCacheEntry {
  final List<KilerRecipe> items;
  final bool hasMore;
  final int page;
  final DateTime cachedAt;

  const _CloudQueryCacheEntry({
    required this.items,
    required this.hasMore,
    required this.page,
    required this.cachedAt,
  });
}
