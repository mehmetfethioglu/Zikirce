import 'dart:math';
import '../../../core/services/islamic_special_days_service.dart';
import '../domain/irfan_models.dart';
import 'irfan_progress_store.dart';
import 'irfan_storage_ports.dart';

/// Question selection algorithms and dashboard metric builders for İrfan Meydanı.
class IrfanSessionSelector {
  static const int dailyQuestionTarget = 5;
  static const int topicSessionTarget = 10;
  static const int sm2SessionTarget = 10;

  /// OCP Registry mapping [IslamicSpecialDay.id] to corpus [IrfanQuestion.specialDayTags].
  static const Map<String, List<String>> specialDayTagRegistry = {
    'cuma': ['cuma'],
    'ramazan': ['ramazan'],
    'ramazan_bayrami': ['ramazan', 'bayram'],
    'kurban_bayrami': ['kurban', 'bayram'],
    'kadir': ['kadir', 'ramazan', 'kandil'],
    'mirac': ['mirac', 'kandil'],
    'mevlid': ['mevlid', 'kandil'],
    'berat': ['berat', 'kandil'],
    'regaip': ['regaip', 'kandil'],
    'kandil_genel': ['kandil'],
    'uc_aylar': ['regaip', 'kandil', 'ramazan'],
    'asure': ['asure'],
    'hicri_yilbasi': ['hicret', 'asure'],
  };

  final IrfanQuestionSource source;
  final IrfanProgressStore store;

  const IrfanSessionSelector({
    required this.source,
    required this.store,
  });

  Future<IrfanDashboardSummary> buildDashboardSummary({
    required String sessionId,
    required DateTime clock,
    required bool sm2UsedToday,
  }) async {
    final todayStr = IrfanProgressStore.formatDateKey(clock);
    final solvedSet = await store.loadStringSet('Irfan_SolvedIds', sessionId);
    final masteredSet = await store.loadStringSet('Irfan_MasteredIds', sessionId);
    final sm2Map = await store.loadSm2Cards(sessionId);

    final specialDay = IslamicSpecialDaysService.getSpecialDay(clock);
    final savedDailyDate = await store.readString('Irfan_DailyDate', sessionId);
    final isTodaySaved = savedDailyDate == todayStr;
    final isDailyCompleted =
        isTodaySaved && await store.readBool('Irfan_DailyCompleted', sessionId);
    final dailyCorrectCount =
        isTodaySaved ? await store.readInt('Irfan_DailyCorrect', sessionId) : 0;

    final dueSm2Count = sm2Map.values
        .where((c) => c.isDue(clock) && source.byId(c.questionId) != null)
        .length;
    final validPoolCount =
        sm2Map.keys.where((id) => source.byId(id) != null).length;

    final masteryByNode = _computeNodeMastery(masteredSet);
    final activeStreak = await store.resolveActiveStreak(sessionId, clock);
    final persistedSolved = await store.readInt('Irfan_TotalSolved', sessionId);

    return IrfanDashboardSummary(
      isDailyCompleted: isDailyCompleted,
      isSm2FreeUsedToday: sm2UsedToday,
      dailyCorrectCount: dailyCorrectCount,
      activeThemeTag: specialDay?.id,
      activeThemeLabelTr: specialDay != null
          ? '${specialDay.emoji} ${specialDay.titleTr} Özel'
          : null,
      activeThemeLabelEn: specialDay != null
          ? '${specialDay.emoji} ${specialDay.titleEn} Special'
          : null,
      dueSm2Count: dueSm2Count,
      totalSm2PoolCount: validPoolCount,
      totalSolved: max(solvedSet.length, persistedSolved),
      irfanStreakDays: activeStreak,
      masteryByNode: masteryByNode,
    );
  }

  Map<(IrfanTopic, IrfanTier), double> _computeNodeMastery(
    Set<String> masteredSet,
  ) {
    final masteryByNode = <(IrfanTopic, IrfanTier), double>{};
    for (final topic in IrfanTopic.values) {
      for (final tier in IrfanTier.values) {
        final nodeQuestions = source.byNode(topic, tier);
        if (nodeQuestions.isEmpty) {
          masteryByNode[(topic, tier)] = 0.0;
          continue;
        }
        final masteredInNode =
            nodeQuestions.where((q) => masteredSet.contains(q.id)).length;
        masteryByNode[(topic, tier)] =
            (masteredInNode / nodeQuestions.length).clamp(0.0, 1.0);
      }
    }
    return masteryByNode;
  }

  Future<List<IrfanQuestion>> selectDailyFive({
    required String sessionId,
    required DateTime clock,
    bool forceFresh = false,
  }) async {
    final todayStr = IrfanProgressStore.formatDateKey(clock);
    final savedDate = await store.readString('Irfan_DailyDate', sessionId);
    if (!forceFresh && savedDate == todayStr) {
      final cachedIds =
          await store.loadStringList('Irfan_DailyQuestionIds', sessionId);
      final resolved = cachedIds.map(source.byId).whereType<IrfanQuestion>().toList();
      if (resolved.length == dailyQuestionTarget) return resolved;
    }

    final masteredSet = await store.loadStringSet('Irfan_MasteredIds', sessionId);
    final rng = forceFresh ? Random() : Random(_seedForDay(todayStr, sessionId));
    final picked = <IrfanQuestion>[];
    final pickedIds = <String>{};

    final specialDay = IslamicSpecialDaysService.getSpecialDay(clock);
    if (specialDay != null) {
      final tags = (specialDayTagRegistry[specialDay.id] ?? [specialDay.id]).toSet();
      _addPrioritizedPool(
        pool: source.byThemeTags(tags),
        picked: picked,
        pickedIds: pickedIds,
        masteredSet: masteredSet,
        rng: rng,
        maxAdd: 3,
        overallCap: dailyQuestionTarget,
      );
    }

    final topicsShuffled = List<IrfanTopic>.from(IrfanTopic.values)..shuffle(rng);
    for (final topic in topicsShuffled) {
      if (picked.length >= dailyQuestionTarget) break;
      _addPrioritizedPool(
        pool: source.allQuestions.where((q) => q.topic == topic).toList(),
        picked: picked,
        pickedIds: pickedIds,
        masteredSet: masteredSet,
        rng: rng,
        maxAdd: 1,
        overallCap: dailyQuestionTarget,
      );
    }

    if (picked.length < dailyQuestionTarget) {
      _addPrioritizedPool(
        pool: source.allQuestions,
        picked: picked,
        pickedIds: pickedIds,
        masteredSet: masteredSet,
        rng: rng,
        maxAdd: dailyQuestionTarget - picked.length,
        overallCap: dailyQuestionTarget,
      );
    }

    if (!forceFresh) {
      await store.writeString('Irfan_DailyDate', sessionId, todayStr);
      await store.saveStringList(
        'Irfan_DailyQuestionIds',
        sessionId,
        picked.map((q) => q.id).toList(),
      );
      if (savedDate != todayStr) {
        await store.writeBool('Irfan_DailyCompleted', sessionId, false);
        await store.writeInt('Irfan_DailyCorrect', sessionId, 0);
      }
    }
    return picked;
  }

  Future<List<IrfanQuestion>> selectTopicQuiz({
    required String sessionId,
    required IrfanTopic topic,
    required IrfanTier tier,
    int? farzId,
  }) async {
    final masteredSet = await store.loadStringSet('Irfan_MasteredIds', sessionId);
    final rng = Random();
    final picked = <IrfanQuestion>[];
    final pickedIds = <String>{};

    if (farzId != null) {
      _addPrioritizedPool(
        pool: source.byFarzId(farzId),
        picked: picked,
        pickedIds: pickedIds,
        masteredSet: masteredSet,
        rng: rng,
        maxAdd: topicSessionTarget,
        overallCap: topicSessionTarget,
      );
      if (picked.length < 5) {
        _addPrioritizedPool(
          pool: source.byNode(topic, tier),
          picked: picked,
          pickedIds: pickedIds,
          masteredSet: masteredSet,
          rng: rng,
          maxAdd: 5 - picked.length,
          overallCap: 5,
        );
      }
      return picked;
    }

    _addPrioritizedPool(
      pool: source.byNode(topic, tier),
      picked: picked,
      pickedIds: pickedIds,
      masteredSet: masteredSet,
      rng: rng,
      maxAdd: topicSessionTarget,
      overallCap: topicSessionTarget,
    );
    return picked;
  }

  Future<List<IrfanQuestion>> selectSm2Review({
    required String sessionId,
    required DateTime clock,
  }) async {
    final sm2Map = await store.loadSm2Cards(sessionId);
    final validCards = sm2Map.values
        .where((c) => source.byId(c.questionId) != null)
        .toList()
      ..sort((a, b) => a.nextReviewDate.compareTo(b.nextReviewDate));

    final dueCards = validCards.where((c) => c.isDue(clock)).toList();
    final targetCards = dueCards.isNotEmpty ? dueCards : validCards;
    if (targetCards.isNotEmpty) {
      return targetCards
          .take(sm2SessionTarget)
          .map((c) => source.byId(c.questionId)!)
          .toList();
    }

    final masteredSet = await store.loadStringSet('Irfan_MasteredIds', sessionId);
    final rng = Random();
    final fallback = source.allQuestions
        .where((q) => !masteredSet.contains(q.id))
        .toList()
      ..shuffle(rng);
    if (fallback.isNotEmpty) return fallback.take(dailyQuestionTarget).toList();
    final allShuffled = List<IrfanQuestion>.from(source.allQuestions)..shuffle(rng);
    return allShuffled.take(dailyQuestionTarget).toList();
  }

  IrfanQuestion? pickReplacementQuestion({
    required IrfanQuestion current,
    required Set<String> excludedIds,
    Random? rng,
  }) {
    final random = rng ?? Random();
    final pools = <List<IrfanQuestion>>[
      source.byNode(current.topic, current.tier),
      source.allQuestions.where((q) => q.topic == current.topic).toList(),
      source.allQuestions,
    ];
    for (final pool in pools) {
      final candidates = pool.where((q) => !excludedIds.contains(q.id)).toList();
      if (candidates.isNotEmpty) {
        candidates.shuffle(random);
        return candidates.first;
      }
    }
    return null;
  }

  void _addPrioritizedPool({
    required List<IrfanQuestion> pool,
    required List<IrfanQuestion> picked,
    required Set<String> pickedIds,
    required Set<String> masteredSet,
    required Random rng,
    required int maxAdd,
    required int overallCap,
  }) {
    if (pool.isEmpty || maxAdd <= 0 || picked.length >= overallCap) return;
    final unmastered = pool
        .where((q) => !pickedIds.contains(q.id) && !masteredSet.contains(q.id))
        .toList()
      ..shuffle(rng);
    final mastered = pool
        .where((q) => !pickedIds.contains(q.id) && masteredSet.contains(q.id))
        .toList()
      ..shuffle(rng);

    int remaining = maxAdd;
    for (final q in [...unmastered, ...mastered]) {
      if (picked.length >= overallCap || remaining <= 0) break;
      picked.add(q);
      pickedIds.add(q.id);
      remaining--;
    }
  }

  int _seedForDay(String dateStr, String sessionId) {
    int hash = 17;
    final input = '$dateStr::$sessionId';
    for (int i = 0; i < input.length; i++) {
      hash = 37 * hash + input.codeUnitAt(i);
    }
    return hash & 0x7fffffff;
  }
}
