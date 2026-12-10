import 'package:flutter/material.dart';
import '../../../core/database/app_database.dart';

/// Four-grade recall evaluation used by the FSRS + three-tier hifz scheduler.
enum HifzReviewGrade {
  again('Unuttum', 'Tekrar gerektirir', '🔴', Color(0xFFEF4444)),
  hard('Zorlandım', '1-2 takılma oldu', '🟠', Color(0xFFF59E0B)),
  good('Akıcı', 'Sağlam okudum', '🟢', Color(0xFF10B981)),
  easy('Hıfz-ı Kâmil', 'Tereddütsüz tam', '💎', Color(0xFF0EA5E9));

  final String label;
  final String subtitle;
  final String emoji;
  final Color color;

  const HifzReviewGrade(this.label, this.subtitle, this.emoji, this.color);

  /// Suggests a grade from an objective quiz accuracy percentage.
  static HifzReviewGrade? suggestFromAccuracy(int? accuracyPercent) {
    if (accuracyPercent == null) return null;
    if (accuracyPercent < 50) return HifzReviewGrade.again;
    if (accuracyPercent < 75) return HifzReviewGrade.hard;
    if (accuracyPercent < 93) return HifzReviewGrade.good;
    return HifzReviewGrade.easy;
  }

  static HifzReviewGrade? fromName(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

/// Three-tier classical Ottoman / Medina memorization stage mapped to Drift `state`.
enum HifzStage {
  newPage(0, 'Yeni', '⚪', Color(0xFF64748B)),
  ham(1, 'Ham', '🔴', Color(0xFFEF4444)),
  pismis(2, 'Pişmiş', '🟡', Color(0xFFD97706)),
  has(3, 'Has', '🟢', Color(0xFF10B981));

  final int dbValue;
  final String label;
  final String emoji;
  final Color color;

  const HifzStage(this.dbValue, this.label, this.emoji, this.color);

  static HifzStage fromDbState(int value) {
    if (value >= 3) return HifzStage.has;
    if (value == 2) return HifzStage.pismis;
    if (value == 1) return HifzStage.ham;
    return HifzStage.newPage;
  }
}

/// Per-page FSRS memory parameters persisted alongside Drift `MemorizationPlans`.
class HifzFsrsState {
  final int pageId;
  final double stability;
  final double difficulty;
  final int lapses;
  final int pismisConsecutivePasses;
  final HifzReviewGrade? lastGrade;
  final DateTime? lastReviewedAt;
  final List<int> mistakeAyahs;

  const HifzFsrsState({
    required this.pageId,
    this.stability = 1.0,
    this.difficulty = 5.0,
    this.lapses = 0,
    this.pismisConsecutivePasses = 0,
    this.lastGrade,
    this.lastReviewedAt,
    this.mistakeAyahs = const [],
  });

  /// Synthesizes FSRS state from a legacy Drift row created before FSRS tracking.
  factory HifzFsrsState.fromLegacyPlan(MemorizationPlan plan) {
    final stage = HifzStage.fromDbState(plan.state);
    final interval = plan.intervalDays < 1 ? 1 : plan.intervalDays;
    final stability = switch (stage) {
      HifzStage.has => interval >= 7 ? interval.toDouble() : 7.0,
      HifzStage.pismis => interval >= 2 ? interval.toDouble() : 2.0,
      HifzStage.ham || HifzStage.newPage => 1.0,
    };
    final passes = switch (stage) {
      HifzStage.has => 5,
      HifzStage.pismis => plan.timesReviewed.clamp(1, 4),
      HifzStage.ham || HifzStage.newPage => 0,
    };
    final derivedDifficulty =
        (5.0 + (2.5 - plan.easeFactor) * 4.0).clamp(1.0, 10.0);

    return HifzFsrsState(
      pageId: plan.pageId,
      stability: stability,
      difficulty: derivedDifficulty,
      lapses: 0,
      pismisConsecutivePasses: passes,
      lastReviewedAt: plan.lastReviewedDate,
    );
  }

  HifzFsrsState copyWith({
    double? stability,
    double? difficulty,
    int? lapses,
    int? pismisConsecutivePasses,
    HifzReviewGrade? lastGrade,
    DateTime? lastReviewedAt,
    List<int>? mistakeAyahs,
  }) {
    return HifzFsrsState(
      pageId: pageId,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      lapses: lapses ?? this.lapses,
      pismisConsecutivePasses:
          pismisConsecutivePasses ?? this.pismisConsecutivePasses,
      lastGrade: lastGrade ?? this.lastGrade,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      mistakeAyahs: mistakeAyahs ?? this.mistakeAyahs,
    );
  }

  Map<String, dynamic> toJson() => {
        'pageId': pageId,
        'stability': stability,
        'difficulty': difficulty,
        'lapses': lapses,
        'pismisPasses': pismisConsecutivePasses,
        'lastGrade': lastGrade?.name,
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
        'mistakeAyahs': mistakeAyahs,
      };

  static HifzFsrsState? tryFromJson(Map<String, dynamic> json) {
    final pageId = (json['pageId'] as num?)?.toInt();
    if (pageId == null || pageId < 1 || pageId > 604) return null;
    final rawMistakes = json['mistakeAyahs'];
    final mistakes = rawMistakes is List
        ? rawMistakes.whereType<num>().map((e) => e.toInt()).toList()
        : const <int>[];
    return HifzFsrsState(
      pageId: pageId,
      stability: ((json['stability'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 365.0),
      difficulty: ((json['difficulty'] as num?)?.toDouble() ?? 5.0).clamp(1.0, 10.0),
      lapses: (json['lapses'] as num?)?.toInt() ?? 0,
      pismisConsecutivePasses: (json['pismisPasses'] as num?)?.toInt() ?? 0,
      lastGrade: HifzReviewGrade.fromName(json['lastGrade']?.toString()),
      lastReviewedAt: json['lastReviewedAt'] != null
          ? DateTime.tryParse(json['lastReviewedAt'].toString())
          : null,
      mistakeAyahs: mistakes,
    );
  }
}

/// Supported hifz curriculum sequences.
enum HifzCurriculumMethod {
  ammaJuz('Amme Cüzü (30. Cüz)', '582–604 arası 23 sayfa'),
  essentialSurahs('Fazilet & Namaz Sûreleri', 'Fâtiha, Yâsîn, Mülk, Vakıa, Amme'),
  ottomanCyclic('Osmanlı Dönüşlü Usul', 'Her cüzden dönüşlü 604 sayfa'),
  medinaThreeTier('Medine 3-Katmanlı Usul', 'Sıralı yeni + yakın + eski cüz');

  final String title;
  final String description;

  const HifzCurriculumMethod(this.title, this.description);

  static HifzCurriculumMethod fromName(String? raw) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return HifzCurriculumMethod.ammaJuz;
  }
}

/// User curriculum configuration persisted per session.
class HifzCurriculumConfig {
  final HifzCurriculumMethod method;
  final double dailyPacePages;
  final int studyDaysPerWeek;
  final int currentAnchorPage;
  final bool isConfigured;
  final DateTime? startedAt;

  const HifzCurriculumConfig({
    this.method = HifzCurriculumMethod.ammaJuz,
    this.dailyPacePages = 1.0,
    this.studyDaysPerWeek = 6,
    this.currentAnchorPage = 582,
    this.isConfigured = false,
    this.startedAt,
  });

  HifzCurriculumConfig copyWith({
    HifzCurriculumMethod? method,
    double? dailyPacePages,
    int? studyDaysPerWeek,
    int? currentAnchorPage,
    bool? isConfigured,
    DateTime? startedAt,
  }) {
    return HifzCurriculumConfig(
      method: method ?? this.method,
      dailyPacePages: dailyPacePages ?? this.dailyPacePages,
      studyDaysPerWeek: studyDaysPerWeek ?? this.studyDaysPerWeek,
      currentAnchorPage: currentAnchorPage ?? this.currentAnchorPage,
      isConfigured: isConfigured ?? this.isConfigured,
      startedAt: startedAt ?? this.startedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'method': method.name,
        'dailyPacePages': dailyPacePages,
        'studyDaysPerWeek': studyDaysPerWeek,
        'currentAnchorPage': currentAnchorPage,
        'isConfigured': isConfigured,
        'startedAt': startedAt?.toIso8601String(),
      };

  factory HifzCurriculumConfig.fromJson(Map<String, dynamic> json) {
    return HifzCurriculumConfig(
      method: HifzCurriculumMethod.fromName(json['method']?.toString()),
      dailyPacePages: ((json['dailyPacePages'] as num?)?.toDouble() ?? 1.0).clamp(0.25, 4.0),
      studyDaysPerWeek: ((json['studyDaysPerWeek'] as num?)?.toInt() ?? 6).clamp(1, 7),
      currentAnchorPage: ((json['currentAnchorPage'] as num?)?.toInt() ?? 582).clamp(1, 604),
      isConfigured: json['isConfigured'] == true,
      startedAt: json['startedAt'] != null
          ? DateTime.tryParse(json['startedAt'].toString())
          : null,
    );
  }
}

/// Computed live status for a tracked page combining Drift plan and FSRS decay.
class HifzPageStatus {
  final MemorizationPlan plan;
  final HifzFsrsState fsrs;
  final HifzStage stage;
  final double retrievability;
  final bool isDue;

  const HifzPageStatus({
    required this.plan,
    required this.fsrs,
    required this.stage,
    required this.retrievability,
    required this.isDue,
  });

  bool get isFading => stage == HifzStage.has && retrievability < 0.85;
  int get retrievabilityPercent => (retrievability * 100).round().clamp(0, 100);
}

/// Dynamic spiritual rank for hifz progression.
class HifzRankInfo {
  final String title;
  final String emoji;
  final int minPages;
  final String? nextRankTitle;
  final int? nextRankTargetPages;

  const HifzRankInfo({
    required this.title,
    required this.emoji,
    required this.minPages,
    this.nextRankTitle,
    this.nextRankTargetPages,
  });
}

/// Complete daily hifz queue computed dynamically from DB + FSRS state.
class HifzDailyQueue {
  final int hamPageId;
  final String hamSurahName;
  final int hamJuzNo;
  final bool isHamDoneToday;
  final List<HifzPageStatus> pismisPages;
  final bool isPismisDoneToday;
  final List<HifzPageStatus> hasDuePages;
  final bool isHasDoneToday;
  final List<HifzPageStatus> allSortedStatuses;
  final Map<int, HifzPageStatus> statusesByPage;
  final int overdueCount;
  final int fadingPagesCount;
  final int memoryHealthPercent;
  final int hamCount;
  final int pismisCount;
  final int hasCount;
  final int hafizlikStreakDays;
  final HifzRankInfo rank;
  final String dailyQuote;
  final int estimatedMinutesToday;
  final HifzCurriculumConfig config;

  const HifzDailyQueue({
    required this.hamPageId,
    required this.hamSurahName,
    required this.hamJuzNo,
    required this.isHamDoneToday,
    required this.pismisPages,
    required this.isPismisDoneToday,
    required this.hasDuePages,
    required this.isHasDoneToday,
    required this.allSortedStatuses,
    required this.statusesByPage,
    required this.overdueCount,
    required this.fadingPagesCount,
    required this.memoryHealthPercent,
    required this.hamCount,
    required this.pismisCount,
    required this.hasCount,
    required this.hafizlikStreakDays,
    required this.rank,
    required this.dailyQuote,
    required this.estimatedMinutesToday,
    required this.config,
  });

  int get totalTrackedPages => hamCount + pismisCount + hasCount;
  int get pismisDueCount => pismisPages.where((p) => p.isDue).length;
  int get totalDueCount => pismisDueCount + hasDuePages.length;
  bool get hasRebalanceSuggestion => overdueCount >= 5;
}
