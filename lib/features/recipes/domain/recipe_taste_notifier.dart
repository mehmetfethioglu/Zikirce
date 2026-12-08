import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/shared_prefs_recipe_taste_repository.dart';
import 'recipe_taste_profile.dart';
import 'recipe_taste_repository.dart';

export 'recipe_taste_profile.dart';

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

/// Coordinates swipe votes, undo stack, and persistence for [RecipeTasteProfile].
class RecipeTasteNotifier extends StateNotifier<RecipeTasteProfile> {
  final RecipeTasteRepository _repository;

  RecipeTasteNotifier({
    required this._repository,
    bool autoLoad = true,
  }) : super(RecipeTasteProfile.empty) {
    if (autoLoad) {
      unawaited(load());
    }
  }

  Future<void> load() async {
    final loaded = await _repository.loadProfile();
    if (!mounted) return;
    if (state.isEmpty && loaded.hasPreferences) {
      state = loaded;
    }
  }

  Future<void> swipeRight(String recipeId) =>
      _applyVote(recipeId, RecipeTasteVote.liked);

  Future<void> swipeLeft(String recipeId) =>
      _applyVote(recipeId, RecipeTasteVote.disliked);

  Future<void> _applyVote(String recipeId, RecipeTasteVote vote) async {
    final next = state.recordVote(recipeId, vote);
    if (next == state) return;
    state = next;
    await _repository.saveProfile(next);
  }

  Future<void> undoLastSwipe() async {
    if (!state.canUndo) return;
    final next = state.undoLastVote();
    state = next;
    await _repository.saveProfile(next);
  }

  Future<void> clearVote(String recipeId) async {
    final next = state.clearVote(recipeId);
    if (next == state) return;
    state = next;
    await _repository.saveProfile(next);
  }

  Future<void> resetAllPreferences() async {
    state = RecipeTasteProfile.empty;
    await _repository.clearProfile();
  }
}
