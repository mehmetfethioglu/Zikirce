import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import 'data_reconciliation_backup_helper.dart';
import 'data_reconciliation_cloud_merge.dart';
import 'data_reconciliation_local_repair.dart';
import 'widget_sync_service.dart';

/// Kendini Onaran Veri Uzlaştırma Servisi (Self-Healing Data Reconciliation Engine).
class DataReconciliationService {
  static bool _isReconciling = false;

  /// Ana uzlaştırma rutini: Açılışta ve yedek yükleme sonrasında otomatik çalışır.
  static Future<void> reconcileAll(AppDatabase db, [String? sessionId]) async {
    if (_isReconciling) return;
    _isReconciling = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await DataReconciliationLocalRepair.reconcileZikirsAndLogs(
        db,
        prefs,
        sessionId,
      );
      await DataReconciliationLocalRepair.reconcileKazaPrayers(db);
      await DataReconciliationLocalRepair.reconcileBadges(db, prefs, sessionId);
      await DataReconciliationLocalRepair.reconcileQuranDailyPages(
        db,
        prefs,
        sessionId,
      );
      await WidgetSyncService.syncAll(db, sessionId: sessionId);
      debugPrint('[DataReconciliationService] ✅ Tüm veri uzlaştırmaları başarıyla tamamlandı.');
    } catch (e, st) {
      debugPrint('[DataReconciliationService] Uzlaştırma hatası: $e\n$st');
    } finally {
      clearCachedDeviceBackup();
      _isReconciling = false;
    }
  }

  /// Akıllı Bulut Veri Birleştirme Motoru (Smart Conflict-Free Cloud Reconciliation).
  static Future<bool> smartMergeCloudPayload(
    AppDatabase db,
    Map<String, dynamic> remoteData, {
    String? sessionId,
  }) =>
      DataReconciliationCloudMerge.smartMergeCloudPayload(
        db,
        remoteData,
        sessionId: sessionId,
      );
}
