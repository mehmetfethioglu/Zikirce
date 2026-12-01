import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/celebration_service.dart';
import '../../../../core/services/widget_sync_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/utils/pref_utils.dart';
import '../../dashboard/providers/share_reminder_provider.dart';
import '../../gamification/providers/gamification_providers.dart';
import '../../gamification/services/daily_streak_service.dart';

/// Persistence & daily-goal reward helper for [ZikirCounterNotifier].
class ZikirCounterLogHelper {
  ZikirCounterLogHelper._();

  static const List<Map<String, String>> birdList = [
    {
      'name': 'İhlas Kuşu',
      'asset': AppAssets.animIhlasBird,
      'title': 'Samimiyet ve İhlas',
      'desc': '“Amelini ihlaslı kıl, az amel de sana yeter.” (Hadis-i Şerif)',
    },
    {
      'name': 'Azimet Kuşu',
      'asset': AppAssets.animAzimetBird,
      'title': 'Azim ve Gayret',
      'desc': 'Bir hedefe daha ulaştınız. Gayretiniz daim olsun.',
    },
    {
      'name': 'İstikamet Kuşu',
      'asset': AppAssets.animIstikametBird,
      'title': 'Doğruluk ve Sebat',
      'desc': '“Emrolunduğun gibi dosdoğru ol.” (Hûd, 112)',
    },
    {
      'name': 'Şükür Kuşu',
      'asset': AppAssets.animSukurBird,
      'title': 'Şükür ve Nimet',
      'desc': '“Eğer şükrederseniz, elbette size (nimetimi) artırırım.” (İbrâhim, 7)',
    },
    {
      'name': 'Müdavemet Kuşu',
      'asset': AppAssets.animMudavemetBird,
      'title': 'Devamlılık ve İstikrar',
      'desc': '“Allah katında amellerin en sevimlisi, az da olsa devamlı olanıdır.”',
    },
  ];

  static Map<String, String> pickRandomBird() =>
      birdList[Random().nextInt(birdList.length)];

  static Future<void> logAndCheckGoal({
    required Ref ref,
    required AppDatabase db,
    required int zikirId,
    required int count,
  }) async {
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      await db.into(db.zikirLogs).insert(
        ZikirLogsCompanion.insert(zikirId: zikirId, count: count, dateStr: dateStr),
      );
      await DailyStreakService.recordDailyActivity(db);
      await _checkDailyZikirGoal(ref: ref, db: db, dateStr: dateStr);

      WidgetSyncService.syncAll(db);
      try {
        ref.read(badgeRefreshTriggerProvider.notifier).state++;
      } catch (e) {
        debugPrint('[ZikirCounterNotifier] badge refresh error: $e');
      }
    } catch (e) {
      debugPrint('[ZikirCounterNotifier] _logZikir error: $e');
    }
  }

  static Future<void> _checkDailyZikirGoal({
    required Ref ref,
    required AppDatabase db,
    required String dateStr,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeSession = ref.read(activeSessionProvider);
      final isDefault = activeSession.id == UserSession.defaultSessionId;
      final sfx = isDefault ? '' : '_${activeSession.id}';
      final claimedKey = 'DailyZikirRewardClaimed_$dateStr$sfx';
      final alreadyClaimed = prefs.getBool(claimedKey) ??
          (isDefault
              ? prefs.getBool('DailyZikirRewardClaimed_$dateStr') ?? false
              : false);
      if (alreadyClaimed) return;

      final zikirGoal = PrefUtils.getIntFromKeys(
        prefs,
        ['DailyZikirGoal$sfx', 'ZikirDailyGoal$sfx', 'DailyZikirGoal', 'ZikirDailyGoal'],
        100,
      );
      final todayLogs = await (db.select(db.zikirLogs)
            ..where((t) => t.dateStr.equals(dateStr)))
          .get();
      final totalToday = todayLogs.fold<int>(0, (sum, item) => sum + item.count);
      if (totalToday < zikirGoal) return;

      await prefs.setBool(claimedKey, true);
      if (isDefault) await prefs.setBool('DailyZikirRewardClaimed_$dateStr', true);
      await ref.read(gamificationNotifierProvider).addDiamonds(1);
      await ref.read(gamificationNotifierProvider).addGold(5);
      ref.read(celebrationProvider.notifier).trigger(
        CelebrationEvent.dailyGoalCompleted(
          goalTitle: 'Günlük $zikirGoal Zikir Hedefi Tamamlandı! (+1 💎, +5 🪙)',
        ),
      );

      ref.read(shareReminderProvider.notifier).setReminder(
        title: 'Günlük Zikir Hedefi',
        subtitle: '$totalToday / $zikirGoal zikir',
        type: ShareReminderType.zikir,
        metadata: {'name': 'Günlük Zikir', 'target': zikirGoal, 'count': totalToday},
      );
    } catch (e) {
      debugPrint('[ZikirCounterNotifier] daily goal check error: $e');
    }
  }
}
