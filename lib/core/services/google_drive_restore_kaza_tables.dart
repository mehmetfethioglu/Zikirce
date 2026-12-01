import 'package:drift/drift.dart';
import '../database/app_database.dart';
import 'google_drive_auth_helper.dart';

Future<void> restoreGoogleDriveKazaAndPrayerTables(
  AppDatabase db,
  Map<String, dynamic> data,
) async {
  await _restoreKazaPrayers(db, data);
  await _restoreKazaMeltLogs(db, data);
  await _restorePrayerAnswerLogs(db, data);
}

Future<void> _restoreKazaPrayers(
  AppDatabase db,
  Map<String, dynamic> data,
) async {
  final kazaList = data['KazaPrayers'] ?? data['kazaPrayers'];
  if (kazaList is! List) return;
  for (final item in kazaList) {
    if (item is! Map<String, dynamic>) continue;
    final pType = item['PrayerName']?.toString() ??
        item['PrayerType']?.toString() ??
        item['prayerType']?.toString();
    if (pType == null || pType.isEmpty) continue;
    final total = GoogleDriveBackupPrefsHelper.parseInt(
        item['Count'] ??
            item['TargetCount'] ??
            item['targetCount'] ??
            item['TotalCount'] ??
            item['totalCount'],
        0);
    final comp = GoogleDriveBackupPrefsHelper.parseInt(
        item['CompletedCount'] ?? item['completedCount'], 0);
    final existing = await (db.select(db.kazaPrayers)
          ..where((tbl) => tbl.prayerType.equals(pType)))
        .getSingleOrNull();
    if (existing != null) {
      await (db.update(db.kazaPrayers)
            ..where((tbl) => tbl.id.equals(existing.id)))
          .write(KazaPrayersCompanion(
              totalCount: Value(total), completedCount: Value(comp)));
    } else {
      await db.into(db.kazaPrayers).insert(
        KazaPrayersCompanion(
          prayerType: Value(pType),
          totalCount: Value(total),
          completedCount: Value(comp),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }
}

Future<void> _restoreKazaMeltLogs(
  AppDatabase db,
  Map<String, dynamic> data,
) async {
  final meltList = data['KazaMeltLogs'] ?? data['kazaMeltLogs'];
  if (meltList is! List) return;
  for (final item in meltList) {
    if (item is! Map<String, dynamic>) continue;
    final mId =
        GoogleDriveBackupPrefsHelper.tryParseInt(item['Id'] ?? item['id']);
    final unix = GoogleDriveBackupPrefsHelper.tryParseInt(item['Timestamp']);
    await db.into(db.kazaMeltLogs).insert(
      KazaMeltLogsCompanion(
        id: mId != null ? Value(mId) : const Value.absent(),
        prayerType: Value(item['PrayerName']?.toString() ??
            item['PrayerType']?.toString() ??
            item['prayerType']?.toString() ??
            'Sabah'),
        meltAmount: Value(GoogleDriveBackupPrefsHelper.parseInt(
            item['Count'] ?? item['MeltAmount'] ?? item['meltAmount'], 1)),
        timestamp: Value(unix != null
            ? DateTime.fromMillisecondsSinceEpoch(unix)
            : DateTime.now()),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }
}

Future<void> _restorePrayerAnswerLogs(
  AppDatabase db,
  Map<String, dynamic> data,
) async {
  final answerList = data['PrayerAnswerLogs'] ?? data['prayerAnswerLogs'];
  if (answerList is! List) return;
  for (final item in answerList) {
    if (item is! Map<String, dynamic>) continue;
    final dStr = (item['DateStr'] ??
            item['dateStr'] ??
            item['Date'] ??
            item['date'] ??
            '')
        .toString();
    final pName = (item['PrayerType'] ??
            item['prayerType'] ??
            item['PrayerName'] ??
            item['prayerName'] ??
            '')
        .toString();
    if (dStr.isEmpty || pName.isEmpty) continue;
    final answer = (item['Answer'] ?? item['answer'] ?? '').toString();
    final performed = answer == 'Evet' ||
        answer == 'Kıldım' ||
        GoogleDriveBackupPrefsHelper.parseBool(
            item['IsPerformed'] ?? item['isPerformed'], false);
    final existing = await (db.select(db.prayerAnswerLogs)
          ..where(
              (tbl) => tbl.dateStr.equals(dStr) & tbl.prayerType.equals(pName)))
        .getSingleOrNull();
    if (existing != null) {
      await (db.update(db.prayerAnswerLogs)
            ..where((tbl) => tbl.id.equals(existing.id)))
          .write(PrayerAnswerLogsCompanion(isPerformed: Value(performed)));
    } else {
      await db.into(db.prayerAnswerLogs).insert(
        PrayerAnswerLogsCompanion(
          dateStr: Value(dStr),
          prayerType: Value(pName),
          isPerformed: Value(performed),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }
}
