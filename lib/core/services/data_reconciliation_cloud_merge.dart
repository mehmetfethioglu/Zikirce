import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import 'data_reconciliation_backup_helper.dart';
import 'data_reconciliation_cloud_hatims.dart';
import 'data_reconciliation_cloud_tables.dart';
import 'data_reconciliation_local_repair.dart';
import 'widget_sync_service.dart';

/// Uzak bulut JSON verisini AppSettings + veritabanı tablolarıyla kayıpsız birleştirir.
abstract final class DataReconciliationCloudMerge {
  static Future<bool> smartMergeCloudPayload(
    AppDatabase db,
    Map<String, dynamic> remoteData, {
    String? sessionId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final isDefault = sessionId == null || sessionId == 'default_user';

    try {
      await DataReconciliationCloudTables.mergeZikirsAndLogs(
        db,
        prefs,
        remoteData,
        sessionId,
      );
      await DataReconciliationCloudHatims.mergeHatimsAndBookmarks(
        db,
        prefs,
        remoteData,
      );

      final appSettings = remoteData['AppSettings'] ?? remoteData['appSettings'];
      if (appSettings is Map<String, dynamic>) {
        await _mergeQuranAndMukabelePrefs(prefs, appSettings, isDefault, sessionId);
        await _mergeKulliyatAndHatimPrefs(prefs, appSettings);
      }

      await DataReconciliationLocalRepair.reconcileQuranDailyPages(
        db,
        prefs,
        sessionId,
      );
      await DataReconciliationCloudTables.mergeKazaAndMelts(db, remoteData);
      await DataReconciliationCloudTables.mergeStreaksEconomyAndBadges(
        db,
        prefs,
        remoteData,
        appSettings,
        sessionId,
      );

      if (appSettings is Map<String, dynamic>) {
        for (final k in ['quran_arabic_font_size', 'quran_turkish_font_size']) {
          if (appSettings.containsKey(k)) {
            final val = double.tryParse(appSettings[k].toString());
            if (val != null && val > 0) await prefs.setDouble(k, val);
          }
        }
        if (appSettings.containsKey('quran_selected_font_name')) {
          await prefs.setString(
            'quran_selected_font_name',
            appSettings['quran_selected_font_name'].toString(),
          );
        }
      }

      await WidgetSyncService.syncAll(db, sessionId: sessionId);
      debugPrint('[DataReconciliationService] ✅ smartMergeCloudPayload başarıyla tamamlandı.');
      return true;
    } catch (e, st) {
      debugPrint('[DataReconciliationService] ❌ smartMergeCloudPayload hatası: $e\n$st');
      return false;
    }
  }

  static Future<void> _mergeQuranAndMukabelePrefs(
    SharedPreferences prefs,
    Map<String, dynamic> appSettings,
    bool isDefault,
    String? sessionId,
  ) async {
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final remoteToday = parseReconcileInt(
      appSettings['TodayReadPages_$todayStr'] ?? appSettings['TodayReadPages'],
      0,
    );
    final remoteTotal = parseReconcileInt(
      appSettings['TotalReadQuranPages'] ??
          appSettings['TotalReadPages_All'] ??
          appSettings['TotalReadPages'],
      0,
    );
    final localTodayKey =
        isDefault ? 'TodayReadPages_$todayStr' : 'TodayReadPages_${todayStr}_$sessionId';
    final localTotalKey =
        isDefault ? 'TotalReadQuranPages' : 'TotalReadQuranPages_$sessionId';

    if (remoteToday > (prefs.getInt(localTodayKey) ?? 0)) {
      await prefs.setInt(localTodayKey, remoteToday);
      if (isDefault) await prefs.setInt('TodayReadPages_$todayStr', remoteToday);
    }
    if (remoteTotal > (prefs.getInt(localTotalKey) ?? 0)) {
      await prefs.setInt(localTotalKey, remoteTotal);
      if (isDefault) {
        await prefs.setInt('TotalReadPages_All', remoteTotal);
        await prefs.setInt('TotalReadPages', remoteTotal);
      }
    }

    final remoteMukPage = parseReconcileInt(appSettings['MukabeleLastPage'], 0);
    final remoteMukMs = parseReconcileInt(appSettings['MukabeleLastUpdatedMs'], 0);
    final localMukPage = prefs.getInt('MukabeleLastPage') ?? 1;
    final localMukMs = prefs.getInt('MukabeleLastUpdatedMs') ?? 0;
    if (remoteMukPage > 0 &&
        (remoteMukMs > localMukMs ||
            (remoteMukMs == localMukMs && remoteMukPage > localMukPage))) {
      final clampedMuk = remoteMukPage.clamp(1, 605);
      await prefs.setInt('MukabeleLastPage', clampedMuk);
      await prefs.setInt('MukabeleLastJuz', ((clampedMuk - 1) ~/ 20) + 1);
      await prefs.setInt('MukabeleLastUpdatedMs', max(remoteMukMs, localMukMs));
    }

    final remoteLastPage = parseReconcileInt(appSettings['LastReadPage'], 0);
    final remoteLastMs = parseReconcileInt(appSettings['LastReadPage_UpdatedMs'], 0);
    final localLastPage = prefs.getInt('LastReadPage') ?? 1;
    final localLastMs = prefs.getInt('LastReadPage_UpdatedMs') ?? 0;
    if (remoteLastPage > 0 &&
        (remoteLastMs > localLastMs ||
            (remoteLastMs == localLastMs && remoteLastPage > localLastPage))) {
      await prefs.setInt('LastReadPage', remoteLastPage.clamp(1, 605));
      await prefs.setInt('LastReadPage_UpdatedMs', max(remoteLastMs, localLastMs));
    }
  }

  static Future<void> _mergeKulliyatAndHatimPrefs(
    SharedPreferences prefs,
    Map<String, dynamic> appSettings,
  ) async {
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    for (final entry in appSettings.entries) {
      if (entry.key.startsWith('MukabeleLastPage_') ||
          entry.key.startsWith('HatimLastPage_')) {
        final remoteP = parseReconcileInt(entry.value, 1);
        if (remoteP > (prefs.getInt(entry.key) ?? 1)) {
          await prefs.setInt(entry.key, remoteP);
        }
      }
    }

    final remoteKulliyatRaw = appSettings['KulliyatBookshelfJson']?.toString() ?? '';
    if (remoteKulliyatRaw.isNotEmpty) {
      await mergeKulliyatBookshelfJson(prefs, remoteKulliyatRaw);
    }

    final remoteLastBookId = appSettings['KulliyatLastBookId']?.toString() ?? '';
    final remoteLastBookMs = parseReconcileInt(appSettings['KulliyatLastReadMs'], 0);
    final localLastBookId = prefs.getString('zikirce_kulliyat_last_book_id') ?? '';
    final localLastBookMs = prefs.getInt('zikirce_kulliyat_last_read_ms') ?? 0;
    if (remoteLastBookId.isNotEmpty &&
        (localLastBookId.isEmpty || remoteLastBookMs >= localLastBookMs)) {
      await prefs.setString('zikirce_kulliyat_last_book_id', remoteLastBookId);
      await prefs.setInt(
        'zikirce_kulliyat_last_read_ms',
        max(remoteLastBookMs, localLastBookMs),
      );
    }

    final remoteBookmarks = appSettings['KulliyatBookmarksJson']?.toString() ?? '';
    if (remoteBookmarks.isNotEmpty) {
      await mergeJsonListById(
        prefs,
        prefsKey: 'zikirce_book_bookmarks_v1',
        remoteRaw: remoteBookmarks,
      );
    }
    final remoteHighlights = appSettings['KulliyatHighlightsJson']?.toString() ?? '';
    if (remoteHighlights.isNotEmpty) {
      await mergeJsonListById(
        prefs,
        prefsKey: 'zikirce_book_highlights_v1',
        remoteRaw: remoteHighlights,
      );
    }

    final remoteHatimToday =
        appSettings['HatimTodayPages'] ?? appSettings['hatimTodayPages'];
    if (remoteHatimToday is Map) {
      for (final entry in remoteHatimToday.entries) {
        final key = 'HatimTodayPages_${entry.key}_$todayStr';
        final maxCount = max(prefs.getInt(key) ?? 0, parseReconcileInt(entry.value, 0));
        if (maxCount > 0) await prefs.setInt(key, maxCount);
      }
    }
    for (final entry in appSettings.entries) {
      if (entry.key.startsWith('HatimTodayPages_')) {
        final maxCount = max(prefs.getInt(entry.key) ?? 0, parseReconcileInt(entry.value, 0));
        if (maxCount > 0) await prefs.setInt(entry.key, maxCount);
      } else if (entry.key.startsWith('HatimLastReadDate_')) {
        final localVal = prefs.getString(entry.key);
        if (localVal == null || localVal.isEmpty) {
          await prefs.setString(entry.key, entry.value?.toString() ?? '');
        }
      }
    }
  }
}
