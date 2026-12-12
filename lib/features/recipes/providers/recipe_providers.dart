import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../../kiler/domain/kiler_service.dart';
import '../data/builtin_recipe_r2_map.dart';
import '../data/kilerce_cloud_recipe_client.dart';
import '../data/kilerce_recipe_catalog.dart';
import '../data/shared_prefs_recipe_taste_repository.dart';
import '../data/sqlite_meal_module_repository.dart';
import '../domain/meal_module_notifier.dart';
import '../domain/meal_module_repository.dart';
import '../domain/recipe_recommendation_engine.dart';
import '../domain/recipe_taste_notifier.dart';
import '../domain/recipe_taste_repository.dart';

export '../domain/meal_module_notifier.dart';
export '../domain/recipe_taste_notifier.dart';

/// DIP provider for persisting Mealbird-style recipe taste preferences.
final recipeTasteRepositoryProvider = Provider<RecipeTasteRepository>((ref) {
  return SharedPrefsRecipeTasteRepository();
});

/// Reactive Riverpod controller for swipe-based recipe likes, dislikes, and undo history.
final recipeTasteNotifierProvider =
    StateNotifierProvider<RecipeTasteNotifier, RecipeTasteProfile>((ref) {
  final repository = ref.watch(recipeTasteRepositoryProvider);
  return RecipeTasteNotifier(repository: repository);
});

/// DIP provider for the meal module persistence repository.
final mealModuleRepositoryProvider = Provider<MealModuleRepository>((ref) {
  return SqliteMealModuleRepository();
});

/// DIP provider for resolving the currently active family nutrition profile.
final activeProfileLoaderProvider = Provider<ActiveProfileLoader>((ref) {
  return FamilyProfileEngine.getActiveProfile;
});

/// Reactive Riverpod controller provider for Yemek & Haftalık Plan module.
final mealModuleNotifierProvider =
    StateNotifierProvider<MealModuleNotifier, MealModuleState>((ref) {
  RecipeRecommendationEngine.ensureCatalogRegistered(kilerceMasterRecipes);
  final repository = ref.watch(mealModuleRepositoryProvider);
  final activeProfileLoader = ref.watch(activeProfileLoaderProvider);
  final initialTaste = ref.read(recipeTasteNotifierProvider);
  final notifier = MealModuleNotifier(
    repository: repository,
    loadActiveProfile: activeProfileLoader,
    initialTasteProfile: initialTaste,
    cloudGateway: KilerceCloudRecipeClient.instance,
    builtinRecipeR2Paths: kilerceBuiltinRecipeR2Paths,
    kilerListenable: KilerService.instance,
    onConsumeIngredients: (tags, title) =>
        KilerService.instance.consumeRecipeIngredients(tags, title),
    onBatchAddDrafts: KilerService.instance.addBatchDraftItems,
    onQuickConsume: (actions, note) =>
        KilerService.instance.recordQuickConsumption(actions, reasonNote: note),
    onAddMissingToShopping:
        KilerService.instance.addMissingRecipeIngredientsToShopping,
  );
  ref.listen<RecipeTasteProfile>(
    recipeTasteNotifierProvider,
    (_, next) => notifier.updateTasteProfile(next),
  );
  return notifier;
});
