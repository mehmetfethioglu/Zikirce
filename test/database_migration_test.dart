import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zikirce/core/database/app_database.dart';

void main() {
  test('AppDatabase schema v2 creates performance indexes on ZikirLogs, PrayerAnswerLogs, UserStreakHistories, and HatimCuzProgresses', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());

    final rows = await db.customSelect(
      "SELECT name, tbl_name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'",
    ).get();

    final indexNames = rows.map((r) => r.read<String>('name')).toSet();
    expect(indexNames, containsAll(<String>{
      'idx_zikir_logs_date_zikir',
      'idx_zikir_logs_zikir_id',
      'idx_streak_history_date',
      'idx_prayer_answer_date_type',
      'idx_hatim_cuz_hatim_juz',
    }));
  });
}
