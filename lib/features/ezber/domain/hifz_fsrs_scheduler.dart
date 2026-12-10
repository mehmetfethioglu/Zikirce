import 'dart:math' as math;
import '../../../core/constants/surah_data_provider.dart';
import '../../../core/database/app_database.dart';
import 'hifz_fsrs_models.dart';

/// Result produced by scheduling a single hifz page review.
class HifzScheduleOutcome {
  final HifzStage nextStage;
  final HifzFsrsState nextFsrs;
  final int intervalDays;
  final DateTime nextReviewDate;
  final double easeFactorProxy;

  const HifzScheduleOutcome({
    required this.nextStage,
    required this.nextFsrs,
    required this.intervalDays,
    required this.nextReviewDate,
    required this.easeFactorProxy,
  });
}

/// Pure FSRS + three-tier (Ham / Pişmiş / Has) memorization scheduler.
abstract final class HifzFsrsScheduler {
  static const int pismisTargetPasses = 5;
  static const List<int> _pismisStepIntervals = [1, 1, 2, 3, 4];

  static const List<String> _dailyQuotes = [
    '“Kur’an’ı ezberleyen ve okuyan kimse, şerefli ve itaatkâr meleklerle beraberdir.” (Buhârî)',
    '“Kur’an’a sahiplenin (tekrarı bırakmayın); zira o, bağlı deveden daha çabuk kaçmaya meyillidir.” (Müslim)',
    '“Az da olsa devamlı olan amel, Allah katında en sevimli ameldir.” (Buhârî)',
    '“Ümmetimin en şereflileri, hamele-i Kur’an (Kur’an’ı ezberleyip yaşayanlar) ve gece ehli olanlardır.” (Taberânî)',
    '“Ham dersi seherde al, pişmişi öğleye kadar tazele, hası akşamdan önce elden bırakma.” (Osmanlı Medrese Âdâbı)',
    '“Kalbinde Kur’an’dan bir parça bulunmayan kimse, harap olmuş bir ev gibidir.” (Tirmizî)',
    '“Bir sayfayı yüz defa okumak yeni bir sayfa ekleyip üç gün sonra unutmaktan hayırlıdır.” (İmam Nevevî, et-Tibyân)',
    '“Kur’an ile meşgul olanı Allah diğer nimetlerin en hayırlısıyla rızıklandırır.” (Tirmizî)',
    '“Ayetlerin bağını (ulamasını) sağlam tutan hafız, nehir gibi akar; takıldığı yeri kurşun kalemle işaretleyen ise hiç yanılmaz.”',
    '“Hâfızın sermayesi bugünkü tekrarıdır; dünün tekrarı bugünün nurunu korur.”',
  ];

  /// Power-law forgetting curve: returns `0.90` when `elapsedDays == stability`.
  static double computeRetrievability({
    required double elapsedDays,
    required double stability,
  }) {
    if (elapsedDays <= 0) return 1.0;
    final safeStability = stability < 0.5 ? 0.5 : stability;
    return (1.0 / (1.0 + (elapsedDays / (9.0 * safeStability)))).clamp(0.0, 1.0);
  }

  /// Computes the next stage, stability, difficulty, and review date for [grade].
  static HifzScheduleOutcome scheduleReview({
    required HifzStage currentStage,
    required HifzFsrsState currentFsrs,
    required HifzReviewGrade grade,
    DateTime? now,
    List<int>? mistakeAyahs,
  }) {
    final clock = now ?? DateTime.now();
    final elapsedDays = currentFsrs.lastReviewedAt == null
        ? 0.0
        : math.max(
            0.0,
            clock.difference(currentFsrs.lastReviewedAt!).inMinutes / 1440.0,
          );
    final r = computeRetrievability(
      elapsedDays: elapsedDays,
      stability: currentFsrs.stability,
    );

    final double d = currentFsrs.difficulty;
    final double s = currentFsrs.stability < 0.5 ? 1.0 : currentFsrs.stability;

    late final HifzStage nextStage;
    late final double nextD;
    late final double nextS;
    late final int intervalDays;
    late final int nextLapses;
    late final int nextPasses;

    final gain = 1.0 + (0.28 * (11.0 - d) * math.pow(s, -0.18) * (1.0 + (1.0 - r) * 1.6));
    if (grade == HifzReviewGrade.again) {
      nextD = (d + 0.8).clamp(1.0, 10.0);
      nextS = math.max(1.0, s * 0.35);
      nextLapses = currentFsrs.lapses + 1;
      nextPasses = 0;
      nextStage = currentStage == HifzStage.has ? HifzStage.pismis : HifzStage.ham;
      intervalDays = 1;
    } else if (grade == HifzReviewGrade.hard) {
      nextD = (d + 0.35).clamp(1.0, 10.0);
      nextLapses = currentFsrs.lapses;
      if (currentStage == HifzStage.newPage || currentStage == HifzStage.ham) {
        nextStage = HifzStage.ham;
        nextPasses = 0;
        nextS = math.max(1.0, s * 1.1);
        intervalDays = 1;
      } else if (currentStage == HifzStage.pismis) {
        nextStage = HifzStage.pismis;
        nextPasses = currentFsrs.pismisConsecutivePasses;
        nextS = math.max(1.5, s * 1.15);
        intervalDays = math.max(1, (s * 0.85).round().clamp(1, 3));
      } else {
        nextStage = HifzStage.has;
        nextPasses = pismisTargetPasses;
        nextS = math.max(3.0, s * 1.15);
        intervalDays = math.max(2, (nextS * 0.85).round().clamp(2, 90));
      }
    } else if (grade == HifzReviewGrade.good) {
      nextD = (d - 0.1).clamp(1.0, 10.0);
      nextLapses = currentFsrs.lapses;
      if (currentStage == HifzStage.newPage || currentStage == HifzStage.ham) {
        nextStage = HifzStage.pismis;
        nextPasses = 1;
        nextS = 1.8;
        intervalDays = 1;
      } else if (currentStage == HifzStage.pismis) {
        final passes = currentFsrs.pismisConsecutivePasses + 1;
        if (passes >= pismisTargetPasses) {
          nextStage = HifzStage.has;
          nextPasses = pismisTargetPasses;
          nextS = math.max(7.0, s * 1.6);
          intervalDays = 7;
        } else {
          nextStage = HifzStage.pismis;
          nextPasses = passes;
          intervalDays = _pismisStepIntervals[(passes - 1).clamp(0, 4)];
          nextS = math.max(intervalDays * 1.2, s * 1.25);
        }
      } else {
        nextStage = HifzStage.has;
        nextPasses = pismisTargetPasses;
        nextS = (s * gain).clamp(7.0, 180.0);
        intervalDays = nextS.round().clamp(7, 180);
      }
    } else {
      nextD = (d - 0.45).clamp(1.0, 10.0);
      nextLapses = currentFsrs.lapses;
      if (currentStage == HifzStage.newPage || currentStage == HifzStage.ham) {
        nextStage = HifzStage.pismis;
        nextPasses = 2;
        nextS = 2.5;
        intervalDays = 2;
      } else if (currentStage == HifzStage.pismis) {
        final passes = currentFsrs.pismisConsecutivePasses + 2;
        if (passes >= pismisTargetPasses) {
          nextStage = HifzStage.has;
          nextPasses = pismisTargetPasses;
          nextS = math.max(10.0, s * 1.9);
          intervalDays = 10;
        } else {
          nextStage = HifzStage.pismis;
          nextPasses = passes;
          nextS = math.max(3.5, s * 1.4);
          intervalDays = 3;
        }
      } else {
        nextStage = HifzStage.has;
        nextPasses = pismisTargetPasses;
        nextS = (s * (1.0 + (gain - 1.0) * 1.3)).clamp(10.0, 180.0);
        intervalDays = nextS.round().clamp(10, 180);
      }
    }

    final mergedMistakes = mistakeAyahs == null
        ? currentFsrs.mistakeAyahs
        : (<int>{...currentFsrs.mistakeAyahs, ...mistakeAyahs}.toList()..sort());

    final nextFsrs = currentFsrs.copyWith(
      stability: nextS,
      difficulty: nextD,
      lapses: nextLapses,
      pismisConsecutivePasses: nextPasses,
      lastGrade: grade,
      lastReviewedAt: clock,
      mistakeAyahs: mergedMistakes,
    );

    final easeFactorProxy = (3.0 - (nextD - 1.0) * 0.17).clamp(1.3, 3.0);

    return HifzScheduleOutcome(
      nextStage: nextStage,
      nextFsrs: nextFsrs,
      intervalDays: intervalDays,
      nextReviewDate: clock.add(Duration(days: intervalDays)),
      easeFactorProxy: easeFactorProxy,
    );
  }

  /// Previews next interval days for each of the four grading options.
  static Map<HifzReviewGrade, int> previewIntervals({
    required HifzStage currentStage,
    required HifzFsrsState currentFsrs,
    DateTime? now,
  }) {
    return {
      for (final grade in HifzReviewGrade.values)
        grade: scheduleReview(
          currentStage: currentStage,
          currentFsrs: currentFsrs,
          grade: grade,
          now: now,
        ).intervalDays,
    };
  }

  /// Distributes overdue `Has` pages across multiple days when backlog builds up.
  static Map<int, DateTime> rebalanceOverdueDates({
    required List<HifzPageStatus> overdueHasPages,
    int dailyCap = 4,
    DateTime? now,
  }) {
    if (overdueHasPages.isEmpty) return const {};
    final clock = now ?? DateTime.now();
    final safeCap = dailyCap < 1 ? 1 : dailyCap;
    final sorted = List<HifzPageStatus>.from(overdueHasPages)
      ..sort((a, b) => a.retrievability.compareTo(b.retrievability));

    final result = <int, DateTime>{};
    final dayStart = DateTime(clock.year, clock.month, clock.day, 9);
    for (int i = 0; i < sorted.length; i++) {
      final dayOffset = i ~/ safeCap;
      result[sorted[i].plan.pageId] = dayStart.add(Duration(days: dayOffset));
    }
    return result;
  }

  /// Returns the ordered Mushaf page sequence for [config.method].
  static List<int> curriculumPageSequence(HifzCurriculumConfig config) {
    switch (config.method) {
      case HifzCurriculumMethod.ammaJuz:
        return List<int>.generate(23, (i) => 582 + i);
      case HifzCurriculumMethod.essentialSurahs:
        return const [
          1, 604, 603, 602, 601, 562, 563, 564, 440, 441, 442, 443, 444, 445,
          582, 583, 534, 535, 536, 537, 531, 532, 533, 511, 512, 513, 514, 515,
          293,
        ];
      case HifzCurriculumMethod.ottomanCyclic:
        final pages = <int>[];
        for (int turn = 0; turn < 20; turn++) {
          for (int juz = 1; juz <= 30; juz++) {
            final page = juz * 20 - turn;
            if (page >= 1 && page <= 600) pages.add(page);
          }
        }
        pages.addAll(const [601, 602, 603, 604]);
        return pages;
      case HifzCurriculumMethod.medinaThreeTier:
        final anchor = config.currentAnchorPage.clamp(1, 604);
        return [
          for (int p = anchor; p <= 604; p++) p,
          for (int p = 1; p < anchor; p++) p,
        ];
    }
  }

  /// Resolves the dynamic spiritual rank based on active & mastered page count.
  static HifzRankInfo resolveRank(int trackedPagesCount) {
    if (trackedPagesCount >= 600) {
      return const HifzRankInfo(title: 'Hâfız-ı Kelâmullah', emoji: '👑', minPages: 600);
    }
    if (trackedPagesCount >= 300) {
      return const HifzRankInfo(
        title: 'Nısf-ı Kur’ân',
        emoji: '✨',
        minPages: 300,
        nextRankTitle: 'Hâfız-ı Kelâmullah',
        nextRankTargetPages: 604,
      );
    }
    if (trackedPagesCount >= 120) {
      return const HifzRankInfo(
        title: 'Müdâvim-i Hıfz',
        emoji: '🌙',
        minPages: 120,
        nextRankTitle: 'Nısf-ı Kur’ân',
        nextRankTargetPages: 300,
      );
    }
    if (trackedPagesCount >= 30) {
      return const HifzRankInfo(
        title: 'Nâşir-i Kur’ân',
        emoji: '🕌',
        minPages: 30,
        nextRankTitle: 'Müdâvim-i Hıfz',
        nextRankTargetPages: 120,
      );
    }
    if (trackedPagesCount >= 10) {
      return const HifzRankInfo(
        title: 'Taleb-i Ulûm',
        emoji: '📖',
        minPages: 10,
        nextRankTitle: 'Nâşir-i Kur’ân',
        nextRankTargetPages: 30,
      );
    }
    return const HifzRankInfo(
      title: 'Mübtedi-i Hıfz',
      emoji: '🌱',
      minPages: 0,
      nextRankTitle: 'Taleb-i Ulûm',
      nextRankTargetPages: 10,
    );
  }

  /// Deterministic daily hadith / scholarly wisdom quote.
  static String dailySpiritualQuote(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    return _dailyQuotes[dayOfYear % _dailyQuotes.length];
  }

  /// Computes the complete daily hifz queue from DB plans, FSRS states, and logs.
  static HifzDailyQueue buildDailyQueue({
    required List<MemorizationPlan> plans,
    required Map<int, HifzFsrsState> fsrsStates,
    required HafizlikDailyLog? todayLog,
    required HifzCurriculumConfig config,
    required int streakDays,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final dueCutoff = clock.add(const Duration(hours: 1));
    final statusesByPage = <int, HifzPageStatus>{};

    int hamCount = 0;
    int pismisCount = 0;
    int hasCount = 0;
    double rSum = 0.0;
    int rCount = 0;

    final pismisPages = <HifzPageStatus>[];
    final hasDuePages = <HifzPageStatus>[];
    final allStatuses = <HifzPageStatus>[];

    for (final plan in plans) {
      final fsrs = fsrsStates[plan.pageId] ?? HifzFsrsState.fromLegacyPlan(plan);
      final stage = HifzStage.fromDbState(plan.state);
      final refDate = fsrs.lastReviewedAt ?? plan.lastReviewedDate;
      final elapsed = refDate == null
          ? 0.0
          : math.max(0.0, clock.difference(refDate).inMinutes / 1440.0);
      final retrievability = computeRetrievability(
        elapsedDays: elapsed,
        stability: fsrs.stability,
      );
      final isDue = plan.scheduledReviewDate.isBefore(dueCutoff);
      final status = HifzPageStatus(
        plan: plan,
        fsrs: fsrs,
        stage: stage,
        retrievability: retrievability,
        isDue: isDue,
      );
      statusesByPage[plan.pageId] = status;
      allStatuses.add(status);

      if (stage == HifzStage.ham || stage == HifzStage.newPage) {
        hamCount++;
      } else if (stage == HifzStage.pismis) {
        pismisCount++;
        pismisPages.add(status);
      } else {
        hasCount++;
        if (isDue) hasDuePages.add(status);
      }

      if (stage != HifzStage.newPage) {
        rSum += retrievability;
        rCount++;
      }
    }

    pismisPages.sort((a, b) {
      if (a.isDue != b.isDue) return a.isDue ? -1 : 1;
      return a.retrievability.compareTo(b.retrievability);
    });
    hasDuePages.sort((a, b) => a.retrievability.compareTo(b.retrievability));
    allStatuses.sort((a, b) {
      if (a.isDue != b.isDue) return a.isDue ? -1 : 1;
      return a.retrievability.compareTo(b.retrievability);
    });

    final hamPageId = _resolveNextHamPageId(
      statusesByPage: statusesByPage,
      config: config,
    );
    final hamSurahName = SurahDataProvider.getSurahNameForPage(hamPageId);
    final hamJuzNo = SurahDataProvider.getJuzForPage(hamPageId);

    final overdueCount = hasDuePages
        .where((s) => s.plan.scheduledReviewDate.isBefore(clock.subtract(const Duration(days: 1))))
        .length;
    final fadingCount = allStatuses.where((s) => s.isFading).length;
    final healthPercent = rCount == 0 ? 100 : ((rSum / rCount) * 100).round().clamp(0, 100);
    final trackedActive = pismisCount + hasCount;
    final estMinutes = ((todayLog?.isHamDone ?? false) ? 0 : 8) +
        (pismisPages.where((p) => p.isDue).length * 2) +
        (hasDuePages.length * 2);

    return HifzDailyQueue(
      hamPageId: hamPageId,
      hamSurahName: hamSurahName,
      hamJuzNo: hamJuzNo,
      isHamDoneToday: todayLog?.isHamDone ?? false,
      pismisPages: pismisPages,
      isPismisDoneToday: todayLog?.isPismisDone ?? false,
      hasDuePages: hasDuePages,
      isHasDoneToday: todayLog?.isHasDone ?? false,
      allSortedStatuses: allStatuses,
      statusesByPage: statusesByPage,
      overdueCount: overdueCount,
      fadingPagesCount: fadingCount,
      memoryHealthPercent: healthPercent,
      hamCount: hamCount,
      pismisCount: pismisCount,
      hasCount: hasCount,
      hafizlikStreakDays: streakDays,
      rank: resolveRank(trackedActive > 0 ? trackedActive : hamCount),
      dailyQuote: dailySpiritualQuote(clock),
      estimatedMinutesToday: estMinutes == 0 ? 5 : estMinutes,
      config: config,
    );
  }

  static int _resolveNextHamPageId({
    required Map<int, HifzPageStatus> statusesByPage,
    required HifzCurriculumConfig config,
  }) {
    final activeHam = statusesByPage.values
        .where((s) => s.stage == HifzStage.ham || s.stage == HifzStage.newPage)
        .toList()
      ..sort((a, b) => a.plan.pageId.compareTo(b.plan.pageId));
    if (activeHam.isNotEmpty) return activeHam.first.plan.pageId;

    final sequence = curriculumPageSequence(config);
    for (final page in sequence) {
      if (!statusesByPage.containsKey(page)) return page;
    }
    return config.currentAnchorPage.clamp(1, 604);
  }
}
