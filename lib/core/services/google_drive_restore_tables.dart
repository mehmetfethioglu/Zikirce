import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import 'google_drive_auth_helper.dart';
import 'google_drive_restore_kaza_tables.dart';

class GoogleDriveTableRestorer {
  const GoogleDriveTableRestorer();

  Future<({int restoredCount, AppDatabase activeDb})> restoreWithRecovery({
    required Map<String, dynamic> data,
    required AppDatabase db,
  }) async {
    try {
      final count = await _executeTableRestore(db, data);
      return (restoredCount: count, activeDb: db);
    } catch (e) {
      final errLower = e.toString().toLowerCase();
      final isMalformed = errLower.contains('malformed') ||
          errLower.contains('code 11') ||
          errLower.contains('sqliteexception(11)');
      if (!isMalformed) rethrow;

      debugPrint(
          '[GoogleDrive] Emergency: Database disk image is malformed ($e). Purging corrupted files and rebuilding clean database...');
      final activeDbFileName = db.dbFileName ?? 'zikirce_app.sqlite';
      try {
        await db.close();
      } catch (closeErr) {
        debugPrint('[google_drive_restore_tables.dart] close error: $closeErr');
      }
      await AppDatabase.deleteDatabaseFiles(activeDbFileName);
      final freshDb = AppDatabase(null, activeDbFileName);
      await _reinsertProfileSeed(freshDb, data);
      final count = await _executeTableRestore(freshDb, data);
      debugPrint(
          '[GoogleDrive] Database successfully rebuilt and all data restored from cloud!');
      return (restoredCount: count, activeDb: freshDb);
    }
  }

  Future<void> _reinsertProfileSeed(
    AppDatabase freshDb,
    Map<String, dynamic> data,
  ) async {
    try {
      final userProfile = data['UserProfile'] ?? data['userProfile'];
      if (userProfile is Map<String, dynamic>) {
        final displayName = userProfile['DisplayName'] ??
            userProfile['displayName'] ??
            userProfile['userName'];
        await freshDb.into(freshDb.userProfiles).insert(
          UserProfilesCompanion(
            userName: Value(
              displayName != null && displayName.toString().isNotEmpty
                  ? displayName.toString()
                  : 'Zâkir',
            ),
            avatar: const Value('assets/images/avatar_male_1.png'),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    } catch (e) {
      debugPrint('[google_drive_restore_tables.dart] profile seed error: $e');
    }
  }

  Future<int> _executeTableRestore(
    AppDatabase db,
    Map<String, dynamic> data,
  ) async {
    var restored = 0;
    await db.transaction(() async {
      restored = await _restoreZikirs(db, data);
      await _restoreZikirLogs(db, data);
      await _restoreHatimsAndCuz(db, data);
      await _restoreMemorizationPlans(db, data);
      await _restoreHafizlikDailyLogs(db, data);
      await restoreGoogleDriveKazaAndPrayerTables(db, data);
    });
    return restored;
  }

  Future<int> _restoreZikirs(AppDatabase db, Map<String, dynamic> data) async {
    var restored = 0;
    final zikirsList = data['Zikirler'] ?? data['zikirler'];
    if (zikirsList is! List) return 0;
    for (final item in zikirsList) {
      if (item is! Map<String, dynamic>) continue;
      final zId =
          GoogleDriveBackupPrefsHelper.tryParseInt(item['ZikirId'] ?? item['id']);
      final unix = GoogleDriveBackupPrefsHelper.tryParseInt(item['TarihUnix']);
      await db.into(db.zikirs).insert(
        ZikirsCompanion(
          id: zId != null ? Value(zId) : const Value.absent(),
          name: Value((item['ZikirAdi'] ?? item['name'] ?? 'Zikir').toString()),
          arabic: Value((item['ArapceMetin'] ?? item['arabic'])?.toString()),
          target: Value(GoogleDriveBackupPrefsHelper.parseInt(
              item['ZikirMiktar'] ?? item['target'], 33)),
          currentCount: Value(GoogleDriveBackupPrefsHelper.parseInt(
              item['Sayac'] ?? item['currentCount'], 0)),
          totalCount: Value(GoogleDriveBackupPrefsHelper.parseInt(
              item['ZikirToplam'] ?? item['totalCount'], 0)),
          lap: Value(GoogleDriveBackupPrefsHelper.parseInt(
              item['MaxSeyir'] ?? item['lap'], 0)),
          isFavorite: Value(GoogleDriveBackupPrefsHelper.parseBool(
              item['IsFavorite'] ?? item['isFavorite'], false)),
          category: Value(
              (item['Kategori'] ?? item['category'] ?? 'Genel').toString()),
          soundEffect: Value(
              (item['ZikirAciklama'] ?? item['soundEffect'] ?? 'bulbul')
                  .toString()),
          vibrationEnabled: const Value(true),
          createdAt: Value(unix != null
              ? DateTime.fromMillisecondsSinceEpoch(unix * 1000)
              : DateTime.now()),
        ),
        mode: InsertMode.insertOrReplace,
      );
      restored++;
    }
    return restored;
  }

  Future<void> _restoreZikirLogs(
      AppDatabase db, Map<String, dynamic> data) async {
    final logsList = data['ZikirLogs'] ?? data['zikirLogs'];
    if (logsList is! List) return;
    for (final item in logsList) {
      if (item is! Map<String, dynamic>) continue;
      final lId =
          GoogleDriveBackupPrefsHelper.tryParseInt(item['LogId'] ?? item['id']);
      final unix = GoogleDriveBackupPrefsHelper.tryParseInt(item['TarihUnix']);
      final dt = unix != null
          ? DateTime.fromMillisecondsSinceEpoch(unix * 1000)
          : DateTime.now();
      final dateStr = item['dateStr']?.toString() ??
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      await db.into(db.zikirLogs).insert(
        ZikirLogsCompanion(
          id: lId != null ? Value(lId) : const Value.absent(),
          zikirId: Value(GoogleDriveBackupPrefsHelper.parseInt(
              item['ZikirId'] ?? item['zikirId'], 1)),
          count: Value(GoogleDriveBackupPrefsHelper.parseInt(
              item['CekilenMiktar'] ?? item['count'], 0)),
          dateStr: Value(dateStr),
          timestamp: Value(dt),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }

  Future<void> _restoreHatimsAndCuz(
    AppDatabase db,
    Map<String, dynamic> data,
  ) async {
    final hatimlerList = data['Hatimler'] ?? data['hatimler'];
    if (hatimlerList is List) {
      for (final item in hatimlerList) {
        if (item is! Map<String, dynamic>) continue;
        await db.into(db.hatims).insert(
          HatimsCompanion(
            id: Value(item['HatimId']?.toString() ?? item['id']?.toString() ?? '1'),
            title: Value((item['HatimAdi'] ?? item['title'] ?? 'Hatim').toString()),
            completedPages: Value(GoogleDriveBackupPrefsHelper.parseInt(
                item['CurrentPage'] ??
                    item['CompletedPages'] ??
                    item['completedPages'],
                0)),
            isCompleted: Value(GoogleDriveBackupPrefsHelper.parseBool(
                item['IsCompleted'] ?? item['isCompleted'], false)),
            isGroup: Value(GoogleDriveBackupPrefsHelper.parseBool(
                item['Type'] == 1 ||
                    item['Type'] == '1' ||
                    item['isGroup'] == true,
                false)),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    }

    final cuzList = data['HatimCuzProgressList'] ?? data['hatimCuzProgresses'];
    if (cuzList is List) {
      for (final item in cuzList) {
        if (item is! Map<String, dynamic>) continue;
        final cpId =
            GoogleDriveBackupPrefsHelper.tryParseInt(item['Id'] ?? item['id']);
        await db.into(db.hatimCuzProgresses).insert(
          HatimCuzProgressesCompanion(
            id: cpId != null ? Value(cpId) : const Value.absent(),
            hatimId: Value(
                item['HatimId']?.toString() ?? item['hatimId']?.toString() ?? '1'),
            juzNo: Value(GoogleDriveBackupPrefsHelper.parseInt(
                item['CuzNumber'] ?? item['juzNo'], 1)),
            isCompleted: Value(GoogleDriveBackupPrefsHelper.parseBool(
                item['Status'] == 2 ||
                    item['Status'] == '2' ||
                    item['isCompleted'] == true,
                false)),
            readerName:
                Value((item['OwnerName'] ?? item['readerName'])?.toString()),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    }
  }

  Future<void> _restoreMemorizationPlans(
    AppDatabase db,
    Map<String, dynamic> data,
  ) async {
    final plansList = data['MemorizationPlans'] ?? data['memorizationPlans'];
    if (plansList is! List) return;
    for (final item in plansList) {
      if (item is! Map<String, dynamic>) continue;
      final pageId = GoogleDriveBackupPrefsHelper.tryParseInt(
          item['PageId'] ?? item['pageId']);
      if (pageId == null) continue;
      final unix = GoogleDriveBackupPrefsHelper.tryParseInt(
          item['ScheduledReviewDateUnix']);
      final comp = MemorizationPlansCompanion(
        pageId: Value(pageId),
        surahId: Value(GoogleDriveBackupPrefsHelper.tryParseInt(
            item['SurahId'] ?? item['surahId'])),
        scheduledReviewDate: Value(unix != null
            ? DateTime.fromMillisecondsSinceEpoch(unix * 1000)
            : DateTime.now()),
        state: Value(GoogleDriveBackupPrefsHelper.parseInt(
            item['State'] ?? item['state'], 0)),
        timesReviewed: Value(GoogleDriveBackupPrefsHelper.parseInt(
            item['TimesReviewed'] ?? item['timesReviewed'], 0)),
      );
      final existing = await (db.select(db.memorizationPlans)
            ..where((tbl) => tbl.pageId.equals(pageId)))
          .getSingleOrNull();
      if (existing != null) {
        await (db.update(db.memorizationPlans)
              ..where((tbl) => tbl.pageId.equals(pageId)))
            .write(comp);
      } else {
        await db
            .into(db.memorizationPlans)
            .insert(comp, mode: InsertMode.insertOrReplace);
      }
    }
  }

  Future<void> _restoreHafizlikDailyLogs(
    AppDatabase db,
    Map<String, dynamic> data,
  ) async {
    final hafizlikList = data['HafizlikDailyLogs'] ?? data['hafizlikDailyLogs'];
    if (hafizlikList is! List) return;
    for (final item in hafizlikList) {
      if (item is! Map<String, dynamic>) continue;
      final dStr = item['DateStr']?.toString() ?? item['dateStr']?.toString();
      if (dStr == null || dStr.isEmpty) continue;
      final comp = HafizlikDailyLogsCompanion(
        dateStr: Value(dStr),
        isHamDone: Value(GoogleDriveBackupPrefsHelper.parseBool(
            item['IsHamDone'] ?? item['isHamDone'], false)),
        isPismisDone: Value(GoogleDriveBackupPrefsHelper.parseBool(
            item['IsPismisDone'] ?? item['isPismisDone'], false)),
        isHasDone: Value(GoogleDriveBackupPrefsHelper.parseBool(
            item['IsHasDone'] ?? item['isHasDone'], false)),
        isAsgariVirdDone: Value(GoogleDriveBackupPrefsHelper.parseBool(
            item['IsAsgariVirdDone'] ?? item['isAsgariVirdDone'], false)),
        asgariVirdRepeats: Value(GoogleDriveBackupPrefsHelper.parseInt(
            item['AsgariVirdRepeats'] ?? item['asgariVirdRepeats'], 0)),
      );
      final existing = await (db.select(db.hafizlikDailyLogs)
            ..where((tbl) => tbl.dateStr.equals(dStr)))
          .getSingleOrNull();
      if (existing != null) {
        await (db.update(db.hafizlikDailyLogs)
              ..where((tbl) => tbl.dateStr.equals(dStr)))
            .write(comp);
      } else {
        await db
            .into(db.hafizlikDailyLogs)
            .insert(comp, mode: InsertMode.insertOrReplace);
      }
    }
  }
}
