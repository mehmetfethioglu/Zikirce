import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/telemetry_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/league_models.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/services/daily_challenge_generator.dart';
import 'package:lugat/data/services/session_board_generator.dart';
import 'package:lugat/features/daily_challenge/data/daily_session_ledger.dart';
import 'package:lugat/features/daily_challenge/domain/challenge_invite.dart';
import 'package:lugat/features/leaderboard/domain/irfan_score_policy.dart';
import 'package:lugat/features/leaderboard/presentation/widgets/weekly_cohort_sheet.dart';
import 'package:lugat/features/monetization/services/rewarded_bonus_service.dart';
import 'package:lugat/features/onboarding/presentation/widgets/onboarding_quick_play_step.dart';
import 'package:lugat/features/session/state/session_difficulty_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingTelemetry implements TelemetryService {
  final List<String> events = [];

  @override
  void track(String name, [Map<String, Object?>? props]) {
    events.add(name);
  }

  @override
  void recordError(Object error, StackTrace stack, {String context = 'global'}) {}

  @override
  Future<void> flush() async {}

  @override
  void dispose() {}
}

class _DeterministicDictRepo implements DictionaryRepository {
  late final Map<String, List<DictionaryEntry>> _byLetter = {
    for (final ch in kDailyChallengeLetters)
      ch: [
        for (var i = 1; i <= 5; i++)
          DictionaryEntry(
            key: '$ch${'KELIME'.substring(0, 4)}$i',
            display: '$ch-Kelime-$i',
            normalizedClue: 'anlam aciklama $ch $i',
            clue: 'Türkçe lügat anlam açıklaması ($ch-$i)',
            meaning: 'Türkçe lügat geniş anlam açıklaması ($ch-$i)',
            tier: 1,
          ),
      ],
  };

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) =>
      _byLetter[normalizedLetter] ?? const [];

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) =>
      _byLetter.values.expand((e) => e).take(limit).toList(growable: false);

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      getAll(limit: 40)
          .where((e) => e.key != excludeKey)
          .take(count)
          .toList(growable: false);

  @override
  DictionaryEntry? lookup(String normalizedKey) => null;

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];

  @override
  int get totalCount => _byLetter.length * 5;
}

void main() {
  test('SessionDifficultyPolicy ramps gently and supports 2-quote starter boards', () {
    expect(SessionDifficultyPolicy.onboardingBonusSeconds(0), 45);
    expect(SessionDifficultyPolicy.onboardingBonusSeconds(2), 25);
    expect(SessionDifficultyPolicy.onboardingBonusSeconds(4), 10);
    expect(SessionDifficultyPolicy.onboardingBonusSeconds(5), 0);

    expect(
      SessionDifficultyPolicy.effectiveQuoteCount(requested: 4, sessionsCompleted: 0),
      2,
    );
    expect(
      SessionDifficultyPolicy.effectiveQuoteCount(requested: 4, sessionsCompleted: 1),
      4,
    );
    expect(SessionDifficultyPolicy.gentleHintBanner(0), isNotNull);
    expect(SessionDifficultyPolicy.gentleHintBanner(1), isNull);

    const pack = QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'İlk kitap',
      authorGroup: 'Bediüzzaman',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    );
    final quotes = [
      for (var i = 1; i <= 4; i++)
        PuzzleLevel(
          id: i,
          packId: 'rn_sozler',
          tier: 1,
          source: '$i. Söz',
          template: '{0} ve {1}',
          letters: const [],
          rows: 0,
          cols: 0,
          words: [
            PlacedWord(index: 0, word: 'KALEM$i', display: 'Kalem$i', clue: 'Yazı aracı', row: 0, col: 0),
            PlacedWord(index: 1, word: 'HİKMET$i', display: 'Hikmet$i', clue: 'Bilgelik', row: 0, col: 0),
          ],
        ),
    ];

    final starterSession = const SessionBoardGenerator().generate(
      pack: pack,
      bookQuotes: quotes,
      completedQuoteIds: const {},
      quoteCount: 2,
      maxUniqueWords: 6,
      seed: 42,
    );
    expect(starterSession.quotes.length, 2);
    expect(starterSession.durationSeconds, 70);
    expect(starterSession.targetWordCount, lessThanOrEqualTo(6));
  });

  testWidgets('OnboardingQuickPlayStep solves both blanks and triggers onCompleted',
      (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: OnboardingQuickPlayStep(onCompleted: () => completed = true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ftue_quick_play_card')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ftue_opt_dusunur')));
    await tester.pumpAndSettle();
    expect(completed, isFalse);

    await tester.tap(find.byKey(const Key('ftue_opt_lezzet')));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(find.text('Harika! İlk vecizeni çözdün ✨'), findsOneWidget);
  });

  test('IrfanScorePolicy and DailySessionLedger unify cross-mode points', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ledger = DailySessionLedger(prefs);

    final sessionPts = IrfanScorePolicy.forMedreseSession(
      foundWords: 5,
      correctGuesses: 4,
      stars: 3,
      bonusWords: 2,
      bestCombo: 4,
    );
    final quotePts = IrfanScorePolicy.forDailySingleQuote(
      solvedWords: 2,
      elapsedSeconds: 45,
    );
    expect(sessionPts, 98);
    expect(quotePts, 56);

    final afterSession = await ledger.addBonusPoints(
      dateKey: '2026-12-04',
      points: sessionPts,
    );
    expect(afterSession.todayPoints, 98);

    final afterQuote = await ledger.addBonusPoints(
      dateKey: '2026-12-04',
      points: quotePts,
    );
    expect(afterQuote.todayPoints, 154);
    expect(afterQuote.totalPoints, 154);
  });

  test('RewardedBonusService enforces 3/day cap and records telemetry', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final telemetry = _RecordingTelemetry();
    final svc = RewardedBonusService(
      sharedPreferences: prefs,
      gateway: const SponsorFreeRewardedGateway(delay: Duration.zero),
      telemetry: telemetry,
    );

    const dateKey = '2026-12-04';
    expect(svc.remainingClaimsToday(dateKey), 3);

    expect(
      await svc.claimReward(
        placement: RewardedBonusPlacement.timeoutExtraTime,
        dateKey: dateKey,
        isPlusActive: false,
      ),
      isTrue,
    );
    expect(
      await svc.claimReward(
        placement: RewardedBonusPlacement.atelierCoinGift,
        dateKey: dateKey,
        isPlusActive: true,
      ),
      isTrue,
    );
    expect(
      await svc.claimReward(
        placement: RewardedBonusPlacement.atelierCoinGift,
        dateKey: dateKey,
        isPlusActive: false,
      ),
      isTrue,
    );
    expect(svc.remainingClaimsToday(dateKey), 0);
    expect(
      await svc.claimReward(
        placement: RewardedBonusPlacement.timeoutExtraTime,
        dateKey: dateKey,
        isPlusActive: true,
      ),
      isFalse,
    );
    expect(telemetry.events, hasLength(3));
  });

  test('ChallengeInvite parses links/codes and yields deterministic identical 27 questions', () {
    const invite = ChallengeInvite(
      dateKey: '2026-12-04',
      sessionIndex: 2,
      targetScore: 315,
    );
    final variants = [
      invite.toShortCode(),
      invite.toDisplayCode(),
      invite.toShareUrl(),
      invite.toDeepLink(),
      'https://cuhela-api.kilerce.workers.dev/c/${invite.toShortCode()}',
    ];
    for (final raw in variants) {
      final parsed = ChallengeInvite.tryParse(raw);
      expect(parsed, equals(invite), reason: 'Failed to parse $raw');
    }
    expect(ChallengeInvite.tryParse('not-a-valid-code'), isNull);

    final dict = _DeterministicDictRepo();
    const gen = DailyChallengeGenerator();
    final dt = DateTime.parse(invite.dateKey);
    final runA = gen.generateForDate(dt, dict, sessionIndex: invite.sessionIndex);
    final runB = gen.generateForDate(dt, dict, sessionIndex: invite.sessionIndex);
    expect(runA.length, 27);
    expect(
      runA.map((q) => q.target.key).toList(),
      equals(runB.map((q) => q.target.key).toList()),
    );
  });

  testWidgets('WeeklyLeagueSummary parses JSON and renders promotion/demotion zones',
      (tester) async {
    final summary = WeeklyLeagueSummary.fromJson({
      'weekKey': '2026-W49',
      'tier': 1,
      'tierName': 'Kâtip Ligi',
      'cohortId': 3,
      'cohortSize': 12,
      'maxCohortSize': 20,
      'promotionCount': 5,
      'demotionCount': 3,
      'playerRank': 2,
      'entries': [
        {
          'playerId': 'p1',
          'nickname': 'Seyyah',
          'weeklyScore': 420,
          'rank': 1,
          'isCurrentPlayer': false,
          'zone': 'promotion',
        },
        {
          'playerId': 'p2',
          'nickname': 'Kâtip',
          'weeklyScore': 360,
          'rank': 2,
          'isCurrentPlayer': true,
          'zone': 'promotion',
        },
        {
          'playerId': 'p12',
          'nickname': 'Okur',
          'weeklyScore': 40,
          'rank': 12,
          'isCurrentPlayer': false,
          'zone': 'demotion',
        },
      ],
    });
    expect(summary.entries[1].zone, LeagueCohortZone.promotion);
    expect(summary.entries[2].zone, LeagueCohortZone.demotion);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          weeklyLeagueProvider.overrideWith((ref, _) async => summary),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: WeeklyCohortSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Kâtip Ligi • Grup #3'), findsOneWidget);
    expect(find.text('12 / 20 Oyuncu'), findsOneWidget);
    expect(find.text('▲ Yükselme Hattı (İlk 5)'), findsOneWidget);
    expect(find.text('▼ Düşme Hattı'), findsOneWidget);
    expect(find.text('Kâtip'), findsOneWidget);
  });
}
