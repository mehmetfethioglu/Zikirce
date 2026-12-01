import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/gamification/services/daily_streak_service.dart';
import '../database/app_database.dart';
import '../database/migration/maui_migration_service.dart';
import '../database/zikir_seed_data.dart';
import '../services/core_sync_hooks.dart';
import '../services/data_reconciliation_service.dart';
import '../services/google_drive_backup_service.dart';
import '../services/widget_sync_service.dart';
import '../session/session_providers.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final activeSession = ref.watch(activeSessionProvider);
  final db = AppDatabase(null, activeSession.dbFileName);

  // Non-blocking deferred dispatch to allow UI isolate to render initial frame
  // and satisfy OS watchdog deadlines before background reconciliation
  final timer = Timer(const Duration(milliseconds: 1200), () async {
    try {
      if (!CoreSyncHooks.isHardwareTv) {
        await MauiMigrationService.checkAndMigrate(db);
        await ZikirSeedData.ensureAllDefaultZikirsExist(db);
        await DailyStreakService.checkDailyStreakOnStartup(db);
        await DataReconciliationService.reconcileAll(db, activeSession.id);
        await WidgetSyncService.syncAll(db, sessionId: activeSession.id);
      } else {
        await ZikirSeedData.ensureAllDefaultZikirsExist(db);
      }
      if (activeSession.isCloud) {
        GoogleDriveBackupService.triggerAutoBackupBackground(db, force: false, sessionId: activeSession.id);
      }
    } catch (e) {
      debugPrint('[databaseProvider] deferred startup error: $e');
    }
  });

  ref.onDispose(() {
    timer.cancel();
    db.close();
  });

  return db;
});
