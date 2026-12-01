import 'dart:math';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import 'data_reconciliation_backup_helper.dart';

/// Uzak bulut JSON verisindeki Hatim, Cüz ilerlemesi ve Cüz yer imi tablolarını birleştirir.
abstract final class DataReconciliationCloudHatims {
  static Future<void> mergeHatimsAndBookmarks(
    AppDatabase db,
    SharedPreferences prefs,
    Map<String, dynamic> remoteData,
  ) async {
    final remoteHatims = remoteData['Hatimler'] ?? remoteData['hatimler'];
    if (remoteHatims is List) {
      await _mergeRemoteHatims(db, prefs, remoteHatims);
    }

    final remoteCuz =
        remoteData['HatimCuzProgressList'] ?? remoteData['hatimCuzProgresses'];
    if (remoteCuz is List) {
      await _mergeHatimCuzProgress(db, remoteCuz);
    }
    final remoteBms = remoteData['JuzBookmarks'] ?? remoteData['juzBookmarks'];
    if (remoteBms is List) {
      await _mergeJuzBookmarks(db, remoteBms);
    }
  }

  static Future<void> _mergeRemoteHatims(
    AppDatabase db,
    SharedPreferences prefs,
    List<dynamic> remoteHatims,
  ) async {
    final localMap = {
      for (final h in await db.select(db.hatims).get()) h.id: h,
    };
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    for (final item in remoteHatims) {
      if (item is! Map<String, dynamic>) continue;
      final hId =
          (item['RealHatimId'] ?? item['id'] ?? item['HatimId'] ?? '1').toString();
      final hTitle = (item['HatimAdi'] ?? item['title'] ?? 'Hatim').toString();
      final completedPages = parseReconcileInt(
        item['CurrentPage'] ?? item['CompletedPages'] ?? item['completedPages'],
        0,
      );
      final isDone = item['IsCompleted'] == true || item['isCompleted'] == true;
      final isGroup =
          item['Type'] == 1 || item['Type'] == '1' || item['isGroup'] == true;
      final todayPages =
          parseReconcileInt(item['TodayReadPages'] ?? item['todayReadPages'], 0);
      final lastRead = item['LastReadDate']?.toString();
      if (todayPages > 0) {
        final key = 'HatimTodayPages_${hId}_$todayStr';
        if (todayPages > (prefs.getInt(key) ?? 0)) {
          await prefs.setInt(key, todayPages);
        }
      }
      if (lastRead != null && lastRead.isNotEmpty) {
        await prefs.setString('HatimLastReadDate_$hId', lastRead);
      }
      if (localMap.containsKey(hId)) {
        final localH = localMap[hId]!;
        await (db.update(db.hatims)..where((t) => t.id.equals(hId))).write(
          HatimsCompanion(
            completedPages: Value(max(localH.completedPages, completedPages)),
            isCompleted: Value(localH.isCompleted || isDone),
          ),
        );
      } else {
        await db.into(db.hatims).insert(
              HatimsCompanion.insert(
                id: hId,
                title: hTitle,
                completedPages: Value(completedPages),
                isCompleted: Value(isDone),
                isGroup: Value(isGroup),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
  }

  static Future<void> _mergeHatimCuzProgress(
    AppDatabase db,
    List<dynamic> remoteCuz,
  ) async {
    final map = {
      for (final p in await db.select(db.hatimCuzProgresses).get())
        '${p.hatimId}_${p.juzNo}': p,
    };
    for (final item in remoteCuz) {
      if (item is! Map<String, dynamic>) continue;
      final hatimId = (item['HatimId'] ?? item['hatimId'] ?? '1').toString();
      final juzNo = parseReconcileInt(item['CuzNumber'] ?? item['juzNo'], 1);
      final isDone =
          item['Status'] == 2 || item['Status'] == '2' || item['isCompleted'] == true;
      final reader = item['OwnerName'] ?? item['readerName'];
      final key = '${hatimId}_$juzNo';
      if (map.containsKey(key)) {
        final localP = map[key]!;
        final readerName = (reader != null && reader.toString().isNotEmpty)
            ? reader.toString()
            : localP.readerName;
        await (db.update(db.hatimCuzProgresses)
              ..where((t) => t.id.equals(localP.id)))
            .write(
          HatimCuzProgressesCompanion(
            isCompleted: Value(localP.isCompleted || isDone),
            readerName: Value(readerName),
          ),
        );
      } else {
        await db.into(db.hatimCuzProgresses).insert(
              HatimCuzProgressesCompanion.insert(
                hatimId: hatimId,
                juzNo: juzNo,
                isCompleted: Value(isDone),
                readerName: Value(reader?.toString()),
              ),
            );
      }
    }
  }

  static Future<void> _mergeJuzBookmarks(
    AppDatabase db,
    List<dynamic> remoteBms,
  ) async {
    final bmMap = {
      for (final b in await db.select(db.juzBookmarks).get()) b.juzNo: b,
    };
    for (final item in remoteBms) {
      if (item is! Map<String, dynamic>) continue;
      final juzNo = parseReconcileInt(item['JuzNo'] ?? item['juzNo'], 1);
      final page = parseReconcileInt(
        item['LastPage'] ?? item['lastPage'] ?? item['Page'],
        1,
      );
      if (bmMap.containsKey(juzNo)) {
        await (db.update(db.juzBookmarks)..where((t) => t.juzNo.equals(juzNo)))
            .write(
          JuzBookmarksCompanion(
            lastPage: Value(max(bmMap[juzNo]!.lastPage, page)),
            updatedAt: Value(DateTime.now()),
          ),
        );
      } else {
        await db.into(db.juzBookmarks).insert(
              JuzBookmarksCompanion.insert(
                juzNo: Value(juzNo),
                lastPage: Value(page),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }
    }
  }
}
