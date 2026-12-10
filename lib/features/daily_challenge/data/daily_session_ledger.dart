import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/streak_calculator.dart';
import '../../../core/utils/turkish_text.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';

/// Teşvik edici 27 Soru puanlama formülü.
///
/// Yanlış veya pas cezası yoktur: tamamlanan her soru emek puanı verir,
/// doğrular ve kombolar ekstra puan kazandırır.
abstract final class DailyChallengeScoring {
  static const int perAnsweredPoints = 3;
  static const int perCorrectPoints = 10;
  static const int perBestComboPoints = 2;
  static const int completionBonusPoints = 25;

  /// Oturum devam ederken üst çubukta gösterilen anlık puan.
  static int livePoints({
    required int resolvedCount,
    required int correctCount,
    required int bestCombo,
  }) {
    return (resolvedCount * perAnsweredPoints) +
        (correctCount * perCorrectPoints) +
        (bestCombo * perBestComboPoints);
  }

  /// Oturum tamamlandığında kazanılan toplam teşvik edici puan.
  static int finalPoints({
    required int correctCount,
    required int totalQuestions,
    required int bestCombo,
  }) {
    return (totalQuestions * perAnsweredPoints) +
        (correctCount * perCorrectPoints) +
        (bestCombo * perBestComboPoints) +
        completionBonusPoints;
  }

  /// Seslendirilmiş külliyat kelimelerinin kümesini toplar.
  static Set<String> collectCorpusKeys(Iterable<PuzzleLevel> levels) {
    final keys = <String>{};
    for (final level in levels) {
      for (final w in level.words) {
        if (w.word.isNotEmpty) keys.add(w.word);
      }
    }
    return keys;
  }

  /// Tamamlanan oturumun akçe, seri ve kelime ustalığı güncellemesini üretir.
  static PlayerProgress applyCompletionToProgress({
    required PlayerProgress progress,
    required String dateKey,
    required int earnedCoins,
    required int correctCount,
    required int bestCombo,
    required Set<String> correctKeys,
  }) {
    final alreadyDone = progress.completedDailyDates.contains(dateKey);
    var streak = progress.streakDays;
    var freezes = progress.streakFreezeCount;
    var lastDate = progress.lastDailyDate;
    if (!alreadyDone) {
      final next = StreakCalculator.computeNext(
        lastDateStr: progress.lastDailyDate,
        todayStr: dateKey,
        currentStreak: progress.streakDays,
        freezeCount: progress.streakFreezeCount,
      );
      streak = next.$1;
      freezes = next.$2;
      lastDate = dateKey;
    }

    final prevScore = progress.dailyChallengeScores[dateKey] ?? 0;
    final updatedScores = Map<String, int>.from(progress.dailyChallengeScores)
      ..[dateKey] = max(prevScore, correctCount);

    final nextMastery = Map<String, int>.from(progress.wordMastery);
    for (final k in correctKeys) {
      nextMastery[k] = min(3, max(nextMastery[k] ?? 0, 2));
    }

    return progress.copyWith(
      coins: progress.coins + earnedCoins,
      completedDailyDates: {...progress.completedDailyDates, dateKey},
      streakDays: streak,
      streakFreezeCount: freezes,
      lastDailyDate: lastDate,
      discoveredWords: {...progress.discoveredWords, ...correctKeys},
      wordMastery: Map<String, int>.unmodifiable(nextMastery),
      bestCombo: max(progress.bestCombo, bestCombo),
      dailyChallengeScores: Map<String, int>.unmodifiable(updatedScores),
    );
  }
}

/// Gün içinde oynanan 27 Soru oturumlarını, günlük/toplam puanı ve o gün
/// görülen kelimeleri SharedPreferences üzerinde saklar.
class DailySessionLedger {
  DailySessionLedger(this._prefs);

  static const int _maxSeenKeysPerDay = 600;
  static const String _totalPointsKey = 'daily_27_total_pts';

  final SharedPreferences _prefs;

  String _runsKey(String dateKey) => 'daily_27_runs_$dateKey';
  String _pointsKey(String dateKey) => 'daily_27_pts_$dateKey';
  String _seenKey(String dateKey) => 'daily_27_seen_$dateKey';

  int sessionsCompletedToday(String dateKey) =>
      _prefs.getInt(_runsKey(dateKey)) ?? 0;

  int todayPoints(String dateKey) => _prefs.getInt(_pointsKey(dateKey)) ?? 0;

  int totalPoints() => _prefs.getInt(_totalPointsKey) ?? 0;

  /// ISO haftası (Pazartesi–Pazar) içindeki yerel puanları toplar.
  int weeklyPoints(DateTime now) {
    final normalized = DateTime(now.year, now.month, now.day);
    final monday = normalized.subtract(Duration(days: normalized.weekday - 1));
    var sum = 0;
    for (var i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      sum += todayPoints(TurkishText.dateKey(day));
    }
    return sum;
  }

  Set<String> seenWordKeysToday(String dateKey) {
    final raw = _prefs.getStringList(_seenKey(dateKey));
    if (raw == null || raw.isEmpty) return const <String>{};
    return raw.toSet();
  }

  /// Medrese oturumu veya Günün Tek Vecizesi'nden gelen İrfan Puanı'nı günlük ve
  /// genel toplama ekler.
  Future<({int todayPoints, int totalPoints})> addBonusPoints({
    required String dateKey,
    required int points,
  }) async {
    final safePoints = points < 0 ? 0 : points;
    if (safePoints == 0) {
      return (todayPoints: todayPoints(dateKey), totalPoints: totalPoints());
    }
    final nextToday = todayPoints(dateKey) + safePoints;
    final nextTotal = totalPoints() + safePoints;
    await _prefs.setInt(_pointsKey(dateKey), nextToday);
    await _prefs.setInt(_totalPointsKey, nextTotal);
    return (todayPoints: nextToday, totalPoints: nextTotal);
  }

  /// Tamamlanan bir 27 Soru oturumunun puanını gün içi toplama ve genel toplama
  /// ekler; aynı gün sonraki oturumlarda aynı kelimelerin gelmemesi için
  /// görülen kelime anahtarlarını kaydeder.
  Future<({int sessionNumber, int todayPoints, int totalPoints})>
      recordCompletedSession({
    required String dateKey,
    required int earnedPoints,
    required Iterable<String> questionKeys,
  }) async {
    final nextRun = sessionsCompletedToday(dateKey) + 1;
    final safePoints = earnedPoints < 0 ? 0 : earnedPoints;
    final nextToday = todayPoints(dateKey) + safePoints;
    final nextTotal = totalPoints() + safePoints;

    final mergedSeen = <String>[
      ...?_prefs.getStringList(_seenKey(dateKey)),
      ...questionKeys,
    ];
    final uniqueSeen = mergedSeen.toSet().toList(growable: false);
    final cappedSeen = uniqueSeen.length > _maxSeenKeysPerDay
        ? uniqueSeen.sublist(uniqueSeen.length - _maxSeenKeysPerDay)
        : uniqueSeen;

    await _prefs.setInt(_runsKey(dateKey), nextRun);
    await _prefs.setInt(_pointsKey(dateKey), nextToday);
    await _prefs.setInt(_totalPointsKey, nextTotal);
    await _prefs.setStringList(_seenKey(dateKey), cappedSeen);

    return (
      sessionNumber: nextRun,
      todayPoints: nextToday,
      totalPoints: nextTotal,
    );
  }

  /// Sunucudan gelen daha yüksek puan bilgisini yerel kayıtla hizalar.
  Future<void> syncRemoteFloor({
    required String dateKey,
    int? remoteTodayPoints,
    int? remoteTotalPoints,
  }) async {
    if (remoteTodayPoints != null && remoteTodayPoints > todayPoints(dateKey)) {
      await _prefs.setInt(_pointsKey(dateKey), remoteTodayPoints);
    }
    if (remoteTotalPoints != null && remoteTotalPoints > totalPoints()) {
      await _prefs.setInt(_totalPointsKey, remoteTotalPoints);
    }
  }
}
