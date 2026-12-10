import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../models/badge_models.dart';
import '../models/user_rank.dart';
import 'badge_catalog.dart';
import 'hifz_badge_evaluator.dart';

class _BadgeProgressContext {
  final int totalZikir;
  final Map<String, DateTime> dbUnlockedMap;
  final Set<String> dbUnlockedSet;
  final Set<String> unlockedBirdsSet;
  final DateTime earliestDate;
  final List<({String dateStr, int sum})> dailySums;
  final DateTime now;
  final String todayStr;
  final String yesterdayStr;

  const _BadgeProgressContext({
    required this.totalZikir,
    required this.dbUnlockedMap,
    required this.dbUnlockedSet,
    required this.unlockedBirdsSet,
    required this.earliestDate,
    required this.dailySums,
    required this.now,
    required this.todayStr,
    required this.yesterdayStr,
  });
}

class BadgeService {
  final AppDatabase _db;

  BadgeService(this._db);

  Future<List<Badge>> getBadges([String? sessionId]) async {
    final badges = BadgeCatalog.createInitialBadges();
    try {
      final prefs = await SharedPreferences.getInstance();
      final ctx = await _loadProgressContext(prefs);
      await _evaluateZikirRankBadges(badges, ctx);
      await _evaluateKuranPageBadges(badges, prefs, ctx);
      await _evaluateSurahStreakBadges(badges, prefs, sessionId, ctx);
      await _evaluateHatimBadges(badges, ctx);
      await _evaluateIrfanBadges(badges, prefs, sessionId, ctx);
      await HifzBadgeEvaluator.evaluate(
        db: _db,
        badges: badges,
        prefs: prefs,
        sessionId: sessionId,
        dbUnlockedSet: ctx.dbUnlockedSet,
        dbUnlockedMap: ctx.dbUnlockedMap,
        now: ctx.now,
        markUnlocked: _markUnlocked,
      );
    } catch (e) {
      debugPrint('[BadgeService] Error calculating badges: $e');
    }
    return badges;
  }

  Future<_BadgeProgressContext> _loadProgressContext(
    SharedPreferences prefs,
  ) async {
    final allZikirs = await _db.select(_db.zikirs).get();
    int totalZikir = 0;
    for (final z in allZikirs) {
      totalZikir += z.totalCount;
    }
    final logsSumRow = await _db.customSelect(
      'SELECT COALESCE(SUM(count), 0) as total FROM zikir_logs',
      readsFrom: {_db.zikirLogs},
    ).getSingleOrNull();
    final logsSum = logsSumRow?.read<int>('total') ?? 0;
    final prefsTotal =
        prefs.getInt('TotalZikir') ?? prefs.getInt('TotalZikirCount') ?? 0;
    totalZikir = max(max(totalZikir, logsSum), prefsTotal);

    final dbUnlockedList = await _db.select(_db.unlockedBadges).get();
    final dbUnlockedMap = <String, DateTime>{
      for (final u in dbUnlockedList) u.badgeId: u.unlockedAt,
    };
    final unlockedBirdsSet = (prefs.getString('UnlockedBirds') ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .toSet();

    final earliestDate = await _resolveEarliestDate(allZikirs);
    final dailySumsRows = await _db.customSelect(
      'SELECT date_str, SUM(count) as day_sum FROM zikir_logs GROUP BY date_str ORDER BY date_str ASC',
      readsFrom: {_db.zikirLogs},
    ).get();
    final dailySums = dailySumsRows
        .map(
          (r) => (
            dateStr: r.read<String>('date_str'),
            sum: r.read<int>('day_sum'),
          ),
        )
        .toList();

    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    return _BadgeProgressContext(
      totalZikir: totalZikir,
      dbUnlockedMap: dbUnlockedMap,
      dbUnlockedSet: dbUnlockedMap.keys.toSet(),
      unlockedBirdsSet: unlockedBirdsSet,
      earliestDate: earliestDate,
      dailySums: dailySums,
      now: now,
      todayStr: _formatIsoDate(now),
      yesterdayStr: _formatIsoDate(yesterday),
    );
  }

  Future<DateTime> _resolveEarliestDate(List<Zikir> allZikirs) async {
    final minDateRow = await _db.customSelect(
      'SELECT MIN(date_str) as min_date FROM zikir_logs',
      readsFrom: {_db.zikirLogs},
    ).getSingleOrNull();
    final minDateStr = minDateRow?.read<String?>('min_date');
    if (minDateStr != null) {
      final parsed = DateTime.tryParse(minDateStr);
      if (parsed != null) return parsed;
    }
    if (allZikirs.isNotEmpty) {
      final sortedZikirs = List<Zikir>.from(allZikirs)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return sortedZikirs.first.createdAt;
    }
    return DateTime.now();
  }

  String _formatIsoDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  DateTime _findRankDate(_BadgeProgressContext ctx, int requiredZikir) {
    if (ctx.dailySums.isEmpty) return ctx.earliestDate;
    int runningSum = 0;
    for (final entry in ctx.dailySums) {
      runningSum += entry.sum;
      if (runningSum >= requiredZikir) {
        final d = DateTime.tryParse(entry.dateStr);
        if (d != null) return d;
      }
    }
    return ctx.earliestDate;
  }

  Future<void> _markUnlocked(
    Badge badge,
    DateTime recoveredDate,
    String category,
    Map<String, DateTime> dbUnlockedMap,
  ) async {
    badge.isUnlocked = true;
    if (dbUnlockedMap.containsKey(badge.id)) {
      badge.unlockedDate = dbUnlockedMap[badge.id];
      return;
    }
    badge.unlockedDate = recoveredDate;
    dbUnlockedMap[badge.id] = recoveredDate;
    try {
      await _db.into(_db.unlockedBadges).insertOnConflictUpdate(
            UnlockedBadgesCompanion.insert(
              badgeId: badge.id,
              unlockedAt: Value(recoveredDate),
              category: Value(category),
            ),
          );
    } catch (e) {
      debugPrint('[badge_service.dart] suppressed error: $e');
    }
  }

  int _getSessionInt(
    SharedPreferences prefs,
    String? sessionId,
    String baseKey,
  ) {
    final isDefault =
        sessionId == null || sessionId.isEmpty || sessionId == 'default_user';
    final sfx = isDefault ? '' : '_$sessionId';
    return prefs.getInt('$baseKey$sfx') ??
        (isDefault ? prefs.getInt(baseKey) ?? 0 : 0);
  }

  Future<void> _evaluateZikirRankBadges(
    List<Badge> badges,
    _BadgeProgressContext ctx,
  ) async {
    for (final rank in UserRank.getAllRanks()) {
      final rankId = 'rank_${rank.level.value}';
      final badge = badges.firstWhere((b) => b.id == rankId);
      final birdKey = rank.birdAnimationFile.split('/').last;
      if (ctx.totalZikir >= rank.requiredZikir ||
          ctx.dbUnlockedSet.contains(rankId) ||
          ctx.dbUnlockedSet.contains('bird_${rank.birdAnimationFile}') ||
          ctx.unlockedBirdsSet.contains(rank.birdAnimationFile) ||
          ctx.unlockedBirdsSet.contains(birdKey)) {
        final date = _findRankDate(ctx, rank.requiredZikir);
        await _markUnlocked(badge, date, 'Zikir', ctx.dbUnlockedMap);
      }
    }
  }

  Future<void> _evaluateKuranPageBadges(
    List<Badge> badges,
    SharedPreferences prefs,
    _BadgeProgressContext ctx,
  ) async {
    final totalQuranPages = prefs.getInt('TotalReadPages_All') ??
        prefs.getInt('total_read_pages') ??
        0;
    final thresholds = [
      (badgeId: 'quran_first_step', pages: 1),
      (badgeId: 'quran_10_pages', pages: 10),
      (badgeId: 'quran_100_pages', pages: 100),
    ];
    for (final item in thresholds) {
      final badge = badges.firstWhere((b) => b.id == item.badgeId);
      if (totalQuranPages >= item.pages ||
          ctx.dbUnlockedSet.contains(item.badgeId)) {
        await _markUnlocked(
          badge,
          ctx.earliestDate,
          'Kuran',
          ctx.dbUnlockedMap,
        );
      }
    }
  }

  Future<void> _evaluateSurahStreakBadges(
    List<Badge> badges,
    SharedPreferences prefs,
    String? sessionId,
    _BadgeProgressContext ctx,
  ) async {
    const surahBadgeConfigs = [
      (badgeId: 'waqiah_40', key: 'Waqiah'),
      (badgeId: 'mulk_40', key: 'Mulk'),
      (badgeId: 'naba_40', key: 'Naba'),
      (badgeId: 'yasin_40', key: 'Yasin'),
      (badgeId: 'fetih_40', key: 'Fetih'),
      (badgeId: 'rahman_40', key: 'Rahman'),
      (badgeId: 'kehf_40', key: 'Kehf'),
      (badgeId: 'sleep_protection', key: 'Sleep'),
    ];
    final isDefault =
        sessionId == null || sessionId.isEmpty || sessionId == 'default_user';
    final sfx = isDefault ? '' : '_$sessionId';

    for (final cfg in surahBadgeConfigs) {
      final lastDate = prefs.getString('LastDate_Streak_${cfg.key}$sfx') ??
          (isDefault ? prefs.getString('LastDate_Streak_${cfg.key}') : null);
      final rawStreak = _getSessionInt(prefs, sessionId, 'Streak_${cfg.key}');
      final activeStreak =
          (lastDate == ctx.todayStr || lastDate == ctx.yesterdayStr)
              ? rawStreak
              : 0;
      final bestStreak =
          _getSessionInt(prefs, sessionId, 'BestStreak_${cfg.key}');
      final readCountRaw =
          _getSessionInt(prefs, sessionId, 'ReadCount_${cfg.key}');
      final readCount = max(readCountRaw, max(rawStreak, bestStreak));

      final badge = badges.firstWhere((b) => b.id == cfg.badgeId);
      badge.targetReadCount = 40;
      badge.targetDays = 40;
      badge.totalReadCount = readCount;
      badge.currentStreak = activeStreak;

      if (readCount >= 40 ||
          bestStreak >= 40 ||
          ctx.dbUnlockedSet.contains(cfg.badgeId)) {
        await _markUnlocked(badge, ctx.earliestDate, 'Kuran', ctx.dbUnlockedMap);
      }
    }
  }

  Future<void> _evaluateHatimBadges(
    List<Badge> badges,
    _BadgeProgressContext ctx,
  ) async {
    final completedHatims = await (_db.select(_db.hatims)
          ..where((t) => t.isCompleted.equals(true))
          ..orderBy(
            [(t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc)],
          ))
        .get();

    final hatimDate = completedHatims.isNotEmpty
        ? (completedHatims.first.targetDate ?? completedHatims.first.createdAt)
        : ctx.earliestDate;

    final hatimBadge = badges.firstWhere((b) => b.id == 'hatim_completed');
    if (completedHatims.isNotEmpty ||
        ctx.dbUnlockedSet.contains('hatim_completed')) {
      await _markUnlocked(hatimBadge, hatimDate, 'Hatim', ctx.dbUnlockedMap);
    }

    final hatim3Badge = badges.firstWhere((b) => b.id == 'hatim_3_completed');
    final hatim3Date = completedHatims.length >= 3
        ? (completedHatims[2].targetDate ?? completedHatims[2].createdAt)
        : hatimDate;
    if (completedHatims.length >= 3 ||
        ctx.dbUnlockedSet.contains('hatim_3_completed')) {
      await _markUnlocked(hatim3Badge, hatim3Date, 'Hatim', ctx.dbUnlockedMap);
    }

    final hatimFastBadge = badges.firstWhere((b) => b.id == 'hatim_1_month');
    final fastHatim = completedHatims.where((h) {
      if (h.targetDate != null) {
        return h.targetDate!.difference(h.createdAt).inDays <= 30;
      }
      return false;
    }).firstOrNull;
    final fastHatimDate = fastHatim != null
        ? (fastHatim.targetDate ?? fastHatim.createdAt)
        : hatimDate;
    if (fastHatim != null || ctx.dbUnlockedSet.contains('hatim_1_month')) {
      await _markUnlocked(
        hatimFastBadge,
        fastHatimDate,
        'Hatim',
        ctx.dbUnlockedMap,
      );
    }
  }

  Future<void> _evaluateIrfanBadges(
    List<Badge> badges,
    SharedPreferences prefs,
    String? sessionId,
    _BadgeProgressContext ctx,
  ) async {
    final irfanSolved = _getSessionInt(prefs, sessionId, 'Irfan_TotalSolved');
    final irfanCorrect = _getSessionInt(prefs, sessionId, 'Irfan_TotalCorrect');
    final irfanIlmihalCorrect =
        _getSessionInt(prefs, sessionId, 'Irfan_IlmihalCorrect');
    final irfanSm2Reviews =
        _getSessionInt(prefs, sessionId, 'Irfan_Sm2Reviews');
    final irfanRawStreak =
        _getSessionInt(prefs, sessionId, 'Irfan_CurrentStreak');
    final irfanBestStreak =
        _getSessionInt(prefs, sessionId, 'Irfan_BestStreak');
    final isDefaultSession =
        sessionId == null || sessionId.isEmpty || sessionId == 'default_user';
    final irfanSfx = isDefaultSession ? '' : '_$sessionId';
    final irfanLastDate = prefs.getString('Irfan_LastStreakDate$irfanSfx') ??
        (isDefaultSession ? prefs.getString('Irfan_LastStreakDate') : null);
    final irfanActiveStreak =
        (irfanLastDate == ctx.todayStr || irfanLastDate == ctx.yesterdayStr)
            ? irfanRawStreak
            : 0;

    final irfanFirstBadge =
        badges.firstWhere((b) => b.id == 'irfan_first_step');
    if (irfanSolved >= 1 || ctx.dbUnlockedSet.contains('irfan_first_step')) {
      await _markUnlocked(irfanFirstBadge, ctx.now, 'Irfan', ctx.dbUnlockedMap);
    }

    final irfanDaily7Badge = badges.firstWhere((b) => b.id == 'irfan_daily_7');
    irfanDaily7Badge.currentStreak = irfanActiveStreak;
    if (irfanBestStreak >= 7 ||
        irfanActiveStreak >= 7 ||
        ctx.dbUnlockedSet.contains('irfan_daily_7')) {
      await _markUnlocked(
        irfanDaily7Badge,
        ctx.now,
        'Irfan',
        ctx.dbUnlockedMap,
      );
    }

    final irfanFarzBadge = badges.firstWhere((b) => b.id == 'irfan_farz_32');
    irfanFarzBadge.totalReadCount = irfanIlmihalCorrect;
    if (irfanIlmihalCorrect >= 25 ||
        ctx.dbUnlockedSet.contains('irfan_farz_32')) {
      await _markUnlocked(irfanFarzBadge, ctx.now, 'Irfan', ctx.dbUnlockedMap);
    }

    final irfanScholarBadge =
        badges.firstWhere((b) => b.id == 'irfan_scholar_50');
    irfanScholarBadge.totalReadCount = irfanCorrect;
    if (irfanCorrect >= 50 || ctx.dbUnlockedSet.contains('irfan_scholar_50')) {
      await _markUnlocked(
        irfanScholarBadge,
        ctx.now,
        'Irfan',
        ctx.dbUnlockedMap,
      );
    }

    final irfanSm2Badge = badges.firstWhere((b) => b.id == 'irfan_sm2_master');
    irfanSm2Badge.totalReadCount = irfanSm2Reviews;
    if (irfanSm2Reviews >= 10 ||
        irfanCorrect >= 100 ||
        ctx.dbUnlockedSet.contains('irfan_sm2_master')) {
      await _markUnlocked(irfanSm2Badge, ctx.now, 'Irfan', ctx.dbUnlockedMap);
    }
  }
}
