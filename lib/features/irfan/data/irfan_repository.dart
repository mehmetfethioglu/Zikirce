import 'dart:math';
import '../../../core/utils/spaced_repetition_sm2.dart';
import '../domain/irfan_models.dart';
import 'irfan_progress_store.dart';
import 'irfan_session_selector.dart';
import 'irfan_storage_ports.dart';

export 'irfan_storage_ports.dart';

/// Session-isolated repository orchestrating Daily 5 themes, SM-2 schedules, and mastery.
class IrfanRepository {
  final IrfanStoragePort _storage;
  final IrfanQuestionSource _source;
  late final IrfanProgressStore _store;
  late final IrfanSessionSelector _selector;

  IrfanRepository({
    IrfanStoragePort? storage,
    IrfanQuestionSource? source,
  })  : _storage = storage ?? SharedPrefsIrfanStorage(),
        _source = source ?? const DefaultIrfanQuestionSource() {
    _store = IrfanProgressStore(storage: _storage, source: _source);
    _selector = IrfanSessionSelector(source: _source, store: _store);
  }

  static String formatDateKey(DateTime dt) =>
      IrfanProgressStore.formatDateKey(dt);

  Future<IrfanDashboardSummary> loadDashboardSummary({
    required String sessionId,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final sm2UsedToday = await isSm2FreeUsedToday(sessionId: sessionId, now: clock);
    return _selector.buildDashboardSummary(
      sessionId: sessionId,
      clock: clock,
      sm2UsedToday: sm2UsedToday,
    );
  }

  Future<bool> isDailyCompletedToday({
    required String sessionId,
    DateTime? now,
  }) async {
    final todayStr = formatDateKey(now ?? DateTime.now());
    final savedDailyDate = await _store.readString('Irfan_DailyDate', sessionId);
    if (savedDailyDate != todayStr) return false;
    return _store.readBool('Irfan_DailyCompleted', sessionId);
  }

  Future<bool> isSm2FreeUsedToday({
    required String sessionId,
    DateTime? now,
  }) async {
    final todayStr = formatDateKey(now ?? DateTime.now());
    final usedDate = await _store.readString('Irfan_Sm2FreeUsedDate', sessionId);
    return usedDate == todayStr;
  }

  Future<List<IrfanQuestion>> selectDailyFive({
    required String sessionId,
    DateTime? now,
    bool forceFresh = false,
  }) =>
      _selector.selectDailyFive(
        sessionId: sessionId,
        clock: now ?? DateTime.now(),
        forceFresh: forceFresh,
      );

  Future<List<IrfanQuestion>> selectTopicQuiz({
    required String sessionId,
    required IrfanTopic topic,
    required IrfanTier tier,
    int? farzId,
  }) =>
      _selector.selectTopicQuiz(
        sessionId: sessionId,
        topic: topic,
        tier: tier,
        farzId: farzId,
      );

  Future<List<IrfanQuestion>> selectSm2Review({
    required String sessionId,
    DateTime? now,
  }) =>
      _selector.selectSm2Review(
        sessionId: sessionId,
        clock: now ?? DateTime.now(),
      );

  IrfanQuestion? pickReplacementQuestion({
    required IrfanQuestion current,
    required Set<String> excludedIds,
    Random? rng,
  }) =>
      _selector.pickReplacementQuestion(
        current: current,
        excludedIds: excludedIds,
        rng: rng,
      );

  /// Records a question answer, updating mastery, SM-2 interval, and badge counters.
  Future<IrfanAnswerOutcome> recordQuestionAttempt({
    required String sessionId,
    required IrfanQuestion question,
    required IrfanSessionMode mode,
    required bool isCorrect,
    required bool usedHint,
    int mistakesCount = 0,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final solvedSet = await _store.loadStringSet('Irfan_SolvedIds', sessionId);
    final masteredSet = await _store.loadStringSet('Irfan_MasteredIds', sessionId);

    solvedSet.add(question.id);
    await _store.saveBoundedStringSet('Irfan_SolvedIds', sessionId, solvedSet);
    final prevSolved = await _store.readInt('Irfan_TotalSolved', sessionId);
    final newTotalSolved = max(solvedSet.length, prevSolved + 1);
    await _store.writeInt('Irfan_TotalSolved', sessionId, newTotalSolved);

    int totalCorrect = await _store.readInt('Irfan_TotalCorrect', sessionId);
    int ilmihalCorrect = await _store.readInt('Irfan_IlmihalCorrect', sessionId);
    int sm2Reviews = await _store.readInt('Irfan_Sm2Reviews', sessionId);

    if (isCorrect) {
      masteredSet.add(question.id);
      await _store.saveBoundedStringSet('Irfan_MasteredIds', sessionId, masteredSet);
      totalCorrect += 1;
      await _store.writeInt('Irfan_TotalCorrect', sessionId, totalCorrect);
      if (question.topic == IrfanTopic.ilmihal32Farz) {
        ilmihalCorrect += 1;
        await _store.writeInt('Irfan_IlmihalCorrect', sessionId, ilmihalCorrect);
      }
    }

    await _updateAttemptSm2(
      sessionId: sessionId,
      questionId: question.id,
      mode: mode,
      isCorrect: isCorrect,
      usedHint: usedHint,
      mistakesCount: mistakesCount,
      clock: clock,
    );

    if (mode == IrfanSessionMode.sm2Review) {
      await _store.writeString(
        'Irfan_Sm2FreeUsedDate',
        sessionId,
        formatDateKey(clock),
      );
      if (isCorrect) {
        sm2Reviews += 1;
        await _store.writeInt('Irfan_Sm2Reviews', sessionId, sm2Reviews);
      }
    }

    final badges = await _store.evaluateEligibleBadges(
      sessionId: sessionId,
      totalSolved: newTotalSolved,
      totalCorrect: totalCorrect,
      ilmihalCorrect: ilmihalCorrect,
      sm2Reviews: sm2Reviews,
      masteredSet: masteredSet,
      clock: clock,
    );
    return IrfanAnswerOutcome(newlyEligibleBadgeIds: badges);
  }

  Future<void> _updateAttemptSm2({
    required String sessionId,
    required String questionId,
    required IrfanSessionMode mode,
    required bool isCorrect,
    required bool usedHint,
    required int mistakesCount,
    required DateTime clock,
  }) async {
    final sm2Map = await _store.loadSm2Cards(sessionId);
    final existingCard = sm2Map[questionId];
    final shouldTrack = !isCorrect ||
        usedHint ||
        mistakesCount > 0 ||
        existingCard != null ||
        mode == IrfanSessionMode.sm2Review;
    if (!shouldTrack) return;

    final quality = !isCorrect ? 1 : ((usedHint || mistakesCount > 0) ? 3 : 5);
    final sm2Res = SpacedRepetitionSm2.calculate(
      quality: quality,
      previousRepetitions: existingCard?.repetitions ?? 0,
      previousIntervalDays: existingCard?.intervalDays ?? 0,
      previousEaseFactor: existingCard?.easeFactor ?? 2.5,
    );
    final nextReviewDt = (!isCorrect && mode != IrfanSessionMode.sm2Review)
        ? clock
        : clock.add(Duration(days: sm2Res.intervalDays));

    sm2Map[questionId] = IrfanSm2CardRecord(
      questionId: questionId,
      repetitions: sm2Res.repetitions,
      intervalDays: sm2Res.intervalDays,
      easeFactor: sm2Res.easeFactor,
      nextReviewDate: nextReviewDt,
      lastReviewedAt: clock,
    );
    await _store.saveSm2Cards(sessionId, sm2Map);
  }

  /// Applies the İrfan Shield redemption on a wrongly answered question, updating mastery & SM-2.
  Future<IrfanAnswerOutcome> applyMistakeShield({
    required String sessionId,
    required IrfanQuestion question,
    required IrfanSessionMode mode,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final masteredSet = await _store.loadStringSet('Irfan_MasteredIds', sessionId);
    final sm2Map = await _store.loadSm2Cards(sessionId);

    masteredSet.add(question.id);
    await _store.saveBoundedStringSet('Irfan_MasteredIds', sessionId, masteredSet);
    final totalSolved = await _store.readInt('Irfan_TotalSolved', sessionId);
    final totalCorrect =
        (await _store.readInt('Irfan_TotalCorrect', sessionId)) + 1;
    await _store.writeInt('Irfan_TotalCorrect', sessionId, totalCorrect);

    int ilmihalCorrect = await _store.readInt('Irfan_IlmihalCorrect', sessionId);
    if (question.topic == IrfanTopic.ilmihal32Farz) {
      ilmihalCorrect += 1;
      await _store.writeInt('Irfan_IlmihalCorrect', sessionId, ilmihalCorrect);
    }

    int sm2Reviews = await _store.readInt('Irfan_Sm2Reviews', sessionId);
    if (mode == IrfanSessionMode.sm2Review) {
      sm2Reviews += 1;
      await _store.writeInt('Irfan_Sm2Reviews', sessionId, sm2Reviews);
    }

    final existingCard = sm2Map[question.id];
    final sm2Res = SpacedRepetitionSm2.calculate(
      quality: 4,
      previousRepetitions: 0,
      previousIntervalDays: 0,
      previousEaseFactor: existingCard?.easeFactor ?? 2.5,
    );
    sm2Map[question.id] = IrfanSm2CardRecord(
      questionId: question.id,
      repetitions: sm2Res.repetitions,
      intervalDays: sm2Res.intervalDays,
      easeFactor: sm2Res.easeFactor,
      nextReviewDate: clock.add(Duration(days: sm2Res.intervalDays)),
      lastReviewedAt: clock,
    );
    await _store.saveSm2Cards(sessionId, sm2Map);

    final badges = await _store.evaluateEligibleBadges(
      sessionId: sessionId,
      totalSolved: totalSolved,
      totalCorrect: totalCorrect,
      ilmihalCorrect: ilmihalCorrect,
      sm2Reviews: sm2Reviews,
      masteredSet: masteredSet,
      clock: clock,
    );
    return IrfanAnswerOutcome(newlyEligibleBadgeIds: badges);
  }

  /// Marks today's Daily 5 as completed once per day, advancing the İrfan streak.
  Future<IrfanDailyCompletionOutcome> completeDailyFive({
    required String sessionId,
    required int correctCount,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final todayStr = formatDateKey(clock);
    final yesterdayStr = formatDateKey(clock.subtract(const Duration(days: 1)));

    final savedDate = await _store.readString('Irfan_DailyDate', sessionId);
    final alreadyDone = savedDate == todayStr &&
        await _store.readBool('Irfan_DailyCompleted', sessionId);
    final prevDailyCorrect = savedDate == todayStr
        ? await _store.readInt('Irfan_DailyCorrect', sessionId)
        : 0;
    await _store.writeString('Irfan_DailyDate', sessionId, todayStr);
    await _store.writeBool('Irfan_DailyCompleted', sessionId, true);
    await _store.writeInt(
      'Irfan_DailyCorrect',
      sessionId,
      max(prevDailyCorrect, correctCount),
    );

    final lastStreakDate =
        await _store.readString('Irfan_LastStreakDate', sessionId);
    int curStreak = await _store.readInt('Irfan_CurrentStreak', sessionId);
    int bestStreak = await _store.readInt('Irfan_BestStreak', sessionId);
    if (lastStreakDate != todayStr) {
      curStreak = (lastStreakDate == yesterdayStr) ? curStreak + 1 : 1;
      bestStreak = max(bestStreak, curStreak);
      await _store.writeString('Irfan_LastStreakDate', sessionId, todayStr);
      await _store.writeInt('Irfan_CurrentStreak', sessionId, curStreak);
      await _store.writeInt('Irfan_BestStreak', sessionId, bestStreak);
    }

    final masteredSet = await _store.loadStringSet('Irfan_MasteredIds', sessionId);
    final badges = await _store.evaluateEligibleBadges(
      sessionId: sessionId,
      totalSolved: await _store.readInt('Irfan_TotalSolved', sessionId),
      totalCorrect: await _store.readInt('Irfan_TotalCorrect', sessionId),
      ilmihalCorrect: await _store.readInt('Irfan_IlmihalCorrect', sessionId),
      sm2Reviews: await _store.readInt('Irfan_Sm2Reviews', sessionId),
      masteredSet: masteredSet,
      clock: clock,
    );

    return IrfanDailyCompletionOutcome(
      bonusAwardedNow: !alreadyDone,
      updatedStreakDays: curStreak,
      newlyEligibleBadgeIds: badges,
    );
  }
}
