import '../../features/kiler/domain/kiler_models.dart';
import '../../features/recipes/domain/recipe_models.dart';
import 'kilerce_notification_copy.dart';
import 'kilerce_notification_models.dart';

class ScheduledReminderSpec {
  final int id;
  final String channelId;
  final String title;
  final String body;
  final int triggerAtMillis;

  const ScheduledReminderSpec({
    required this.id,
    required this.channelId,
    required this.title,
    required this.body,
    required this.triggerAtMillis,
  });
}

class HorizonReminderPlan {
  final List<ScheduledReminderSpec> toSchedule;
  final List<int> toCancelIds;

  const HorizonReminderPlan({
    required this.toSchedule,
    required this.toCancelIds,
  });
}

/// Computes a 7-day offline notification horizon for morning meal-plan gaps
/// and approaching pantry expiry dates without requiring app foregrounding.
class KilerceReminderPlanner {
  static const int horizonDays = 7;
  static const int menuBaseId = 32220;
  static const int expiryBaseId = 32230;
  static const int legacyExpiryId = 32216;

  static int daysRemainingAt(PantryItem item, DateTime referenceDate) {
    final DateTime exp = DateTime.fromMillisecondsSinceEpoch(item.expiresAt);
    final DateTime expDay = DateTime(exp.year, exp.month, exp.day);
    final DateTime refDay = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    return expDay.difference(refDay).inDays;
  }

  static HorizonReminderPlan planMorningMenuHorizon({
    required DateTime now,
    required int hour,
    required int minute,
    required List<MealPlanEntry> entries,
    required Map<String, KilerRecipe> recipeById,
    required List<PantryItem> pantryItems,
    required String channelId,
  }) {
    final MorningTriggerWindow firstWindow =
        KilerceMenuPayloadBuilder.computeNextMorningTrigger(
      now: now,
      hour: hour,
      minute: minute,
    );

    final List<ScheduledReminderSpec> toSchedule = [];
    final List<int> toCancelIds = [];

    for (int offset = 0; offset < horizonDays; offset++) {
      final DateTime triggerAt = DateTime(
        firstWindow.triggerAt.year,
        firstWindow.triggerAt.month,
        firstWindow.triggerAt.day + offset,
        hour,
        minute,
      );
      final String dateIso = MealDateUtils.toIsoDate(triggerAt);
      final int id = menuBaseId + offset;

      final payload =
          KilerceMenuPayloadBuilder.buildMenuMissingNotificationPayload(
        dateIso: dateIso,
        entries: entries,
        recipeById: recipeById,
        pantryItems: pantryItems,
      );

      if (payload != null) {
        toSchedule.add(
          ScheduledReminderSpec(
            id: id,
            channelId: channelId,
            title: payload.title,
            body: payload.body,
            triggerAtMillis: triggerAt.millisecondsSinceEpoch,
          ),
        );
      } else {
        toCancelIds.add(id);
      }
    }

    return HorizonReminderPlan(
      toSchedule: toSchedule,
      toCancelIds: toCancelIds,
    );
  }

  static HorizonReminderPlan planExpiryHorizon({
    required DateTime now,
    required int morningHour,
    required int morningMinute,
    required List<PantryItem> pantryItems,
    required String channelId,
  }) {
    final int offsetMinutes = morningMinute + 5;
    final int sktHour = (morningHour + (offsetMinutes ~/ 60)) % 24;
    final int sktMinute = offsetMinutes % 60;
    final MorningTriggerWindow firstWindow =
        KilerceMenuPayloadBuilder.computeNextMorningTrigger(
      now: now,
      hour: sktHour,
      minute: sktMinute,
    );

    final List<ScheduledReminderSpec> toSchedule = [];
    final List<int> toCancelIds = [legacyExpiryId];

    for (int offset = 0; offset < horizonDays; offset++) {
      final DateTime triggerAt = DateTime(
        firstWindow.triggerAt.year,
        firstWindow.triggerAt.month,
        firstWindow.triggerAt.day + offset,
        sktHour,
        sktMinute,
      );
      final int id = expiryBaseId + offset;

      final List<({PantryItem item, int days})> expiring = [];
      for (final item in pantryItems) {
        final int days = daysRemainingAt(item, triggerAt);
        if (days <= 3 && days >= -2) {
          expiring.add((item: item, days: days));
        }
      }

      if (expiring.isEmpty) {
        toCancelIds.add(id);
        continue;
      }

      expiring.sort((a, b) => a.days.compareTo(b.days));
      final NotificationMessage msg = KilerceNotificationCopy.buildExpiryMessage(
        items: expiring
            .map(
              (e) => ExpiringItemSummary(
                name: e.item.name,
                daysRemaining: e.days,
              ),
            )
            .toList(),
        variantSeed: triggerAt.day,
      );

      toSchedule.add(
        ScheduledReminderSpec(
          id: id,
          channelId: channelId,
          title: msg.title,
          body: msg.body,
          triggerAtMillis: triggerAt.millisecondsSinceEpoch,
        ),
      );
    }

    return HorizonReminderPlan(
      toSchedule: toSchedule,
      toCancelIds: toCancelIds,
    );
  }
}
