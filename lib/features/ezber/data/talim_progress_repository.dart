import 'package:drift/drift.dart' show Value;
import '../../../core/database/app_database.dart';

/// Repository for persisting interactive talim page promotion state.
class TalimProgressRepository {
  const TalimProgressRepository();

  /// Promotes [pageNumber] to Has (`state = 3`) in memorization plans.
  Future<void> promotePageToHas({
    required AppDatabase db,
    required int pageNumber,
    required int surahId,
  }) async {
    final existingPlan = await (db.select(db.memorizationPlans)
          ..where((t) => t.pageId.equals(pageNumber)))
        .getSingleOrNull();

    if (existingPlan != null) {
      await (db.update(db.memorizationPlans)
            ..where((t) => t.pageId.equals(pageNumber)))
          .write(
        MemorizationPlansCompanion(
          state: const Value(3),
          timesReviewed: Value(existingPlan.timesReviewed + 1),
          lastReviewedDate: Value(DateTime.now()),
        ),
      );
      return;
    }

    await db.into(db.memorizationPlans).insert(
          MemorizationPlansCompanion(
            pageId: Value(pageNumber),
            surahId: Value(surahId),
            state: const Value(3),
            timesReviewed: const Value(1),
            scheduledReviewDate:
                Value(DateTime.now().add(const Duration(days: 7))),
            lastReviewedDate: Value(DateTime.now()),
          ),
        );
  }
}
