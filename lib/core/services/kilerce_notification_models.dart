import '../../features/kiler/domain/kiler_models.dart';
import '../../features/recipes/domain/recipe_models.dart';
import 'kilerce_notification_copy.dart';

/// Notification title, body, and missing-ingredient summary for a daily meal plan.
class MenuMissingNotificationPayload {
  final String title;
  final String body;
  final int missingCount;
  final List<String> missingNames;
  final List<String> recipeTitles;

  const MenuMissingNotificationPayload({
    required this.title,
    required this.body,
    required this.missingCount,
    required this.missingNames,
    required this.recipeTitles,
  });
}

/// Target date and timestamp for the next scheduled morning notification window.
class MorningTriggerWindow {
  final DateTime triggerAt;
  final String targetDateIso;
  final bool isToday;

  const MorningTriggerWindow({
    required this.triggerAt,
    required this.targetDateIso,
    required this.isToday,
  });
}

/// Persisted notification preferences for morning meal alerts and freshness reminders.
class KilerceNotificationSettings {
  final bool morningMenuEnabled;
  final int morningHour;
  final int morningMinute;
  final bool sktEnabled;

  const KilerceNotificationSettings({
    required this.morningMenuEnabled,
    required this.morningHour,
    required this.morningMinute,
    required this.sktEnabled,
  });
}

/// Pure helpers that compute morning notification trigger windows and payloads.
class KilerceMenuPayloadBuilder {
  const KilerceMenuPayloadBuilder._();

  /// Computes the next morning trigger window (`today` if before cutoff, else `tomorrow`).
  static MorningTriggerWindow computeNextMorningTrigger({
    required DateTime now,
    required int hour,
    required int minute,
  }) {
    final DateTime todayTarget = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (now.isBefore(todayTarget)) {
      return MorningTriggerWindow(
        triggerAt: todayTarget,
        targetDateIso: MealDateUtils.toIsoDate(todayTarget),
        isToday: true,
      );
    }
    final DateTime tomorrowTarget = DateTime(
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
    return MorningTriggerWindow(
      triggerAt: tomorrowTarget,
      targetDateIso: MealDateUtils.toIsoDate(tomorrowTarget),
      isToday: false,
    );
  }

  /// Builds a morning reminder payload for planned uncooked recipes on [dateIso]
  /// that are missing non-staple pantry ingredients. Returns `null` when complete.
  static MenuMissingNotificationPayload? buildMenuMissingNotificationPayload({
    required String dateIso,
    required List<MealPlanEntry> entries,
    required Map<String, KilerRecipe> recipeById,
    required List<PantryItem> pantryItems,
  }) {
    final Set<String> pantryTags = pantryItems
        .map((e) => e.normalizedTag.trim())
        .where((t) => t.isNotEmpty)
        .toSet();

    final List<String> missingTagsOrdered = [];
    final Set<String> seenMissingTags = {};
    final List<String> recipeTitlesOrdered = [];
    final Set<String> seenRecipeTitles = {};

    for (final entry in entries) {
      if (entry.planDate != dateIso || entry.isCooked) continue;
      final KilerRecipe? recipe = recipeById[entry.recipeId];
      if (recipe == null) continue;

      final Set<String> stapleOnlyTags = recipe.ingredients
          .where((ing) => ing.isPantryStaple || ing.isOptional)
          .map((ing) => ing.tag)
          .toSet();
      final Set<String> requiredNonStapleTags = recipe.ingredients
          .where((ing) => !ing.isPantryStaple && !ing.isOptional)
          .map((ing) => ing.tag)
          .toSet();

      bool recipeHasMissing = false;
      for (final tag in recipe.requiredTags) {
        if (!requiredNonStapleTags.contains(tag) &&
            stapleOnlyTags.contains(tag)) {
          continue;
        }
        if (!pantryTags.contains(tag)) {
          recipeHasMissing = true;
          if (seenMissingTags.add(tag)) {
            missingTagsOrdered.add(tag);
          }
        }
      }

      if (recipeHasMissing && seenRecipeTitles.add(recipe.title)) {
        recipeTitlesOrdered.add(recipe.title);
      }
    }

    if (missingTagsOrdered.isEmpty) return null;

    final List<String> missingNames = missingTagsOrdered
        .map(QuickIngredientCatalog.displayNameForTag)
        .toList();
    final int variantSeed = int.tryParse(dateIso.split('-').last) ?? 0;
    final NotificationMessage message =
        KilerceNotificationCopy.buildMorningMenuMessage(
      recipeTitles: recipeTitlesOrdered,
      missingNames: missingNames,
      variantSeed: variantSeed,
    );

    return MenuMissingNotificationPayload(
      title: message.title,
      body: message.body,
      missingCount: missingNames.length,
      missingNames: missingNames,
      recipeTitles: recipeTitlesOrdered,
    );
  }
}
