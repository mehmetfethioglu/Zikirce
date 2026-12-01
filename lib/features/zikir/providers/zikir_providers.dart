import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/zikir_seed_data.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/widget_sync_service.dart';
import '../../gamification/providers/gamification_providers.dart';
import '../../gamification/services/daily_streak_service.dart';
import 'zikir_counter_notifier.dart';
import 'zikir_selection_providers.dart';

export 'zikir_counter_notifier.dart';
export 'zikir_quick_settings_provider.dart';
export 'zikir_selection_providers.dart';

/// Single-responsibility data/domain service for Dhikr CRUD & Tasbeeh count transfers.
class ZikirCrudService {
  final Ref ref;
  final AppDatabase db;

  const ZikirCrudService(this.ref, this.db);

  Future<int> insertZikir(Insertable<Zikir> comp) =>
      db.into(db.zikirs).insert(comp);

  Future<void> updateZikir(int zikirId, Insertable<Zikir> comp) async {
    await ref.read(zikirCounterNotifierProvider(zikirId).notifier).flushPending();
    await (db.update(db.zikirs)..where((t) => t.id.equals(zikirId))).write(comp);
    if (comp is ZikirsCompanion) {
      ref.read(zikirCounterNotifierProvider(zikirId).notifier).syncExternalUpdate(
            currentCount: comp.currentCount.present ? comp.currentCount.value : null,
            target: comp.target.present ? comp.target.value : null,
            lap: comp.lap.present ? comp.lap.value : null,
            totalCount: comp.totalCount.present ? comp.totalCount.value : null,
          );
    }
  }

  Future<void> deleteZikir(int zikirId) async {
    final wasSelected = ref.read(selectedZikirIdProvider) == zikirId;
    await (db.delete(db.zikirs)..where((t) => t.id.equals(zikirId))).go();
    if (wasSelected) {
      final remaining = ZikirSeedData.sortBySeedOrder(
        await db.select(db.zikirs).get(),
      );
      if (remaining.isNotEmpty) {
        await ref.read(selectedZikirIdProvider.notifier).select(remaining.first.id);
      }
    }
  }

  Future<void> transferZikirCount({
    required Zikir target,
    required int amount,
  }) async {
    await ref.read(zikirCounterNotifierProvider(target.id).notifier).flushPending();
    final freshRow = await (db.select(db.zikirs)
          ..where((t) => t.id.equals(target.id)))
        .getSingleOrNull();
    final newTotal = (freshRow?.totalCount ?? target.totalCount) + amount;

    await (db.update(db.zikirs)..where((t) => t.id.equals(target.id))).write(
      ZikirsCompanion(
        totalCount: Value(newTotal),
        lastPracticed: Value(DateTime.now()),
      ),
    );
    ref
        .read(zikirCounterNotifierProvider(target.id).notifier)
        .syncExternalUpdate(totalCount: newTotal);

    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await db.into(db.zikirLogs).insert(
      ZikirLogsCompanion.insert(
        zikirId: target.id,
        count: amount,
        dateStr: dateStr,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    final allZikirs = await db.select(db.zikirs).get();
    final zikirsSum = allZikirs.fold<int>(0, (sum, z) => sum + z.totalCount);
    await prefs.setInt('TotalZikir', max(prefs.getInt('TotalZikir') ?? 0, zikirsSum));
    await prefs.setInt('TodayZikirCount', (prefs.getInt('TodayZikirCount') ?? 0) + amount);

    await DailyStreakService.recordDailyActivity(db);
    WidgetSyncService.syncAll(db);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }
}

final zikirCrudProvider = Provider<ZikirCrudService>((ref) {
  final db = ref.watch(databaseProvider);
  return ZikirCrudService(ref, db);
});
