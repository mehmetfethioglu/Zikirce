import '../database/app_database.dart';
import 'prayer_kaza_log_repository.dart';
import 'prayer_past_days_and_streak_service.dart';
import 'prayer_times_models.dart';
import 'prayer_tracking_models.dart';

export 'prayer_tracking_models.dart';

/// Namaz kaza, günlük işaretleme ve geçmiş gün kontrolü cephe sınıfı (Facade).
class PrayerTrackingService {
  static const List<String> fardPrayers = kFardPrayers;
  static const Map<String, (String icon, String color)> prayerMeta =
      kPrayerMeta;

  static bool isPrayerTimeEntered(
    String prayerName,
    PrayerTimings? timings, [
    DateTime? date,
  ]) =>
      PrayerKazaLogRepository.isPrayerTimeEntered(prayerName, timings, date);

  static Future<List<String>> getDuePrayersForToday([DateTime? date]) =>
      PrayerKazaLogRepository.getDuePrayersForToday(date);

  static Future<bool?> getPrayerAnswer(
    AppDatabase db,
    String dateStr,
    String prayerName,
  ) =>
      PrayerKazaLogRepository.getPrayerAnswer(db, dateStr, prayerName);

  static Future<void> logPrayerAnswer(
    AppDatabase db,
    String dateStr,
    String prayerName,
    bool isPerformed,
  ) =>
      PrayerKazaLogRepository.logPrayerAnswer(
        db,
        dateStr,
        prayerName,
        isPerformed,
      );

  static Future<void> adjustKazaCount(
    AppDatabase db,
    String prayerName,
    int delta,
  ) =>
      PrayerKazaLogRepository.adjustKazaCount(db, prayerName, delta);

  static Future<void> answerPrayerQuestion(
    AppDatabase db,
    String dateStr,
    String prayerName,
    bool answeredYes,
  ) =>
      PrayerKazaLogRepository.answerPrayerQuestion(
        db,
        dateStr,
        prayerName,
        answeredYes,
      );

  static Future<bool> toggleTodayPrayer(
    AppDatabase db,
    String prayerName, [
    DateTime? date,
  ]) =>
      PrayerKazaLogRepository.toggleTodayPrayer(db, prayerName, date);

  static Future<List<TodayPrayerStatusItem>> getTodayPrayerStatuses(
    AppDatabase db, [
    String? dateStr,
    DateTime? nowOverride,
  ]) =>
      PrayerKazaLogRepository.getTodayPrayerStatuses(db, dateStr, nowOverride);

  static Future<PastDaysCheckResult> getPastUnansweredDays(AppDatabase db) =>
      PrayerPastDaysAndStreakService.getPastUnansweredDays(db);

  static Future<void> savePastDayPrayerAnswers(
    AppDatabase db,
    String dateStr,
    Map<String, bool> answers,
  ) =>
      PrayerPastDaysAndStreakService.savePastDayPrayerAnswers(
        db,
        dateStr,
        answers,
      );

  static Future<void> resolveOlderDaysAsCompleted(
    AppDatabase db,
    List<String> olderDates,
  ) =>
      PrayerPastDaysAndStreakService.resolveOlderDaysAsCompleted(
        db,
        olderDates,
      );

  static Future<void> applyBulkKazaForOlderDays(
    AppDatabase db,
    List<String> olderDates,
    Map<String, int> kazaDeltas,
  ) =>
      PrayerPastDaysAndStreakService.applyBulkKazaForOlderDays(
        db,
        olderDates,
        kazaDeltas,
      );

  static Future<({String prayerName, String dateStr})?>
      checkUnansweredPrayerForToday(
    AppDatabase db,
    PrayerTimings timings,
  ) =>
          PrayerPastDaysAndStreakService.checkUnansweredPrayerForToday(
            db,
            timings,
          );

  static Future<({int currentStreak, int longestStreak})> calculateNamazStreak(
    AppDatabase db,
  ) =>
      PrayerPastDaysAndStreakService.calculateNamazStreak(db);
}
