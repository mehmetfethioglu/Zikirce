import 'recipe_taste_profile.dart';

/// DIP persistence abstraction for recipe swipe taste preferences.
abstract interface class RecipeTasteRepository {
  Future<RecipeTasteProfile> loadProfile();

  Future<void> saveProfile(RecipeTasteProfile profile);

  Future<void> clearProfile();
}
