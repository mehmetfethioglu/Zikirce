import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/cloud_models.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/multi_quote_session.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/features/daily_challenge/presentation/widgets/daily_challenge_summary_view.dart';
import 'package:lugat/features/daily_challenge/state/daily_challenge_state.dart';
import 'package:lugat/features/leaderboard/domain/rank_change_tracker.dart';
import 'package:lugat/features/leaderboard/presentation/widgets/rank_up_popup_dialog.dart';
import 'package:lugat/features/session/presentation/widgets/session_summary_view.dart';
import 'package:lugat/features/session/state/hunt_feedback_models.dart';
import 'package:lugat/features/session/state/session_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

DailyLeaderboardSummary _buildSummary({
  required String dateKey,
  required int playerRank,
  int totalPlayers = 24,
  int score = 340,
}) {
  return DailyLeaderboardSummary(
    dateKey: dateKey,
    totalPlayers: totalPlayers,
    playerRank: playerRank,
    percentile: 84,
    playerScore: score,
    playerTotalScore: score,
    topEntries: [
      const LeaderboardEntry(
        playerId: 'p1',
        nickname: 'Ali',
        score: 450,
        elapsedMs: 90000,
        rank: 1,
        isCurrentPlayer: false,
      ),
      LeaderboardEntry(
        playerId: 'me',
        nickname: 'Sen',
        score: score,
        elapsedMs: 110000,
        rank: playerRank,
        isCurrentPlayer: true,
      ),
      LeaderboardEntry(
        playerId: 'rival',
        nickname: 'Mehmet',
        score: score - 20,
        elapsedMs: 120000,
        rank: playerRank + 1,
        isCurrentPlayer: false,
      ),
    ],
  );
}

MultiQuoteSessionState _buildSessionSummaryState(RankChangeEvent? rankChange) {
  const pack = QuotePack(
    id: 'rn_sozler',
    title: 'Sözler',
    subtitle: 'Test',
    authorGroup: 'Bediüzzaman Said Nursî',
    price: 0,
    iconName: 'menu_book',
    accentHex: '#2A6B5C',
  );
  final quote = PuzzleLevel(
    id: 1,
    packId: pack.id,
    tier: 1,
    source: 'Birinci Söz',
    template: '{{0}} her hayrın başıdır.',
    letters: const ['B', 'İ', 'S', 'M'],
    rows: 2,
    cols: 2,
    words: const [
      PlacedWord(
        index: 0,
        word: 'BİSMİLLAH',
        display: 'Bismillah',
        clue: 'Allah adıyla',
        row: 0,
        col: 0,
      ),
    ],
  );
  final session = MultiQuoteSession(
    pack: pack,
    quotes: [SessionQuoteSlot(quote: quote, targetWordKeys: const ['BİSMİLLAH'])],
    boardLevel: quote,
    wordToQuoteIds: const {'BİSMİLLAH': [1]},
    durationSeconds: 120,
  );
  return MultiQuoteSessionState(
    session: session,
    phase: SessionPhase.summary,
    remainingSeconds: 60,
    totalSeconds: 120,
    isTimerPaused: false,
    activePath: const [],
    foundWords: const {'BİSMİLLAH'},
    bonusWords: const {},
    hintedCells: const {},
    spotlightWordKey: null,
    comboCount: 2,
    comboSecondsLeft: 0,
    sessionBestCombo: 2,
    floatingPop: null,
    meaningEcho: null,
    feedback: PuzzleFeedback.empty,
    invalidShakeNonce: 0,
    guessQuestions: const [],
    currentQuoteIndex: 0,
    currentBlankIndex: 0,
    showCluePeek: false,
    totalCorrectGuesses: 1,
    totalBlanks: 1,
    earnedCoins: 45,
    earnedStars: 3,
    earnedIrfanPoints: 65,
    isCompleted: true,
    rankChange: rankChange,
  );
}

DailyChallengeState _buildDailySummaryState(String dateKey) {
  final questions = [
    for (var i = 0; i < kDailyChallengeLetters.length; i++)
      DailyQuestionItem(
        index: i,
        letter: kDailyChallengeLetters[i],
        target: DictionaryEntry(
          key: '${kDailyChallengeLetters[i]}KELIME',
          display: '${kDailyChallengeLetters[i]}kelime',
          clue: 'Hak yerini bulması $i',
          meaning: 'Denge ve doğruluk $i',
          tier: 1,
          normalizedClue: 'HAK YERINI BULMASI $i',
        ),
        options: [
          DictionaryEntry(
            key: '${kDailyChallengeLetters[i]}KELIME',
            display: '${kDailyChallengeLetters[i]}kelime',
            clue: 'Hak yerini bulması $i',
            meaning: 'Denge ve doğruluk $i',
            tier: 1,
            normalizedClue: 'HAK YERINI BULMASI $i',
          ),
        ],
      ),
  ];
  return DailyChallengeState(
    dateKey: dateKey,
    questions: questions,
    statuses: List<LetterNodeStatus>.filled(
      kDailyChallengeLetters.length,
      LetterNodeStatus.correct,
    ),
    activeIndex: 0,
    lap: 1,
    remainingSeconds: 18,
    maxSeconds: 20,
    isRevealing: false,
    revealedAnswerDisplay: null,
    revealedMeaning: null,
    revealedWasCorrect: null,
    combo: 1,
    bestCombo: 1,
    isFinished: true,
    earnedCoins: 30,
    alreadyCompletedToday: true,
    elapsedMs: 42000,
    sessionNumber: 2,
    earnedPoints: 180,
    todayTotalPoints: 340,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RankChangeTracker', () {
    test('detects first entry, rank climb, and suppresses same/lower rank', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tracker = RankChangeTracker(prefs);
      const dateKey = '2026-12-06';

      final first = await tracker.recordAndDetectChange(
        _buildSummary(dateKey: dateKey, playerRank: 12),
      );
      expect(first, isNotNull);
      expect(first!.isFirstEntry, isTrue);
      expect(first.newRank, 12);

      final climb = await tracker.recordAndDetectChange(
        _buildSummary(dateKey: dateKey, playerRank: 4),
      );
      expect(climb, isNotNull);
      expect(climb!.isFirstEntry, isFalse);
      expect(climb.previousRank, 12);
      expect(climb.newRank, 4);
      expect(climb.delta, 8);

      final same = await tracker.recordAndDetectChange(
        _buildSummary(dateKey: dateKey, playerRank: 4),
      );
      expect(same, isNull);

      final lower = await tracker.recordAndDetectChange(
        _buildSummary(dateKey: dateKey, playerRank: 6),
      );
      expect(lower, isNull);
    });
  });

  testWidgets('SessionSummaryView auto-opens animated RankUpPopupDialog and dismisses cleanly',
      (tester) async {
    const event = RankChangeEvent(
      dateKey: '2026-12-06',
      previousRank: 8,
      newRank: 4,
      totalPlayers: 24,
      playerScore: 340,
      percentile: 84,
      playerNickname: 'Zeynep',
      surroundingEntries: [
        LeaderboardEntry(
          playerId: 'p1',
          nickname: 'Ali',
          score: 360,
          elapsedMs: 85000,
          rank: 3,
          isCurrentPlayer: false,
        ),
        LeaderboardEntry(
          playerId: 'me',
          nickname: 'Zeynep',
          score: 340,
          elapsedMs: 90000,
          rank: 4,
          isCurrentPlayer: true,
        ),
        LeaderboardEntry(
          playerId: 'p2',
          nickname: 'Mehmet',
          score: 320,
          elapsedMs: 95000,
          rank: 5,
          isCurrentPlayer: false,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SessionSummaryView(
            state: _buildSessionSummaryState(event),
            onNewSession: () {},
            onReturnLobby: () {},
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byType(RankUpPopupDialog), findsOneWidget);
    expect(find.text('Sıralamada Yükseldin!'), findsOneWidget);
    expect(find.text('#4'), findsWidgets);
    expect(find.text('+4 Sıra'), findsOneWidget);
    expect(find.byKey(const Key('rank_up_player_row')), findsOneWidget);

    await tester.tap(find.text('Harika!'));
    await tester.pumpAndSettle();
    expect(find.byType(RankUpPopupDialog), findsNothing);
  });

  testWidgets('DailyChallengeSummaryView shows live duel CTA & triggers RankUpPopupDialog on climb',
      (tester) async {
    const dateKey = '2026-12-06';
    SharedPreferences.setMockInitialValues({
      RankChangeTracker.storageKeyFor(dateKey): 7,
    });
    final prefs = await SharedPreferences.getInstance();
    final summaryState = _buildDailySummaryState(dateKey);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dailyLeaderboardProvider((
            dateKey: dateKey,
            score: summaryState.todayTotalPoints,
            elapsedMs: summaryState.elapsedMs,
          )).overrideWith(
            (ref) async => _buildSummary(dateKey: dateKey, playerRank: 3),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: DailyChallengeSummaryView(
              state: summaryState,
              onReplay: () {},
              onDone: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byType(RankUpPopupDialog), findsOneWidget);
    expect(find.text('+4 Sıra'), findsOneWidget);

    await tester.tap(find.text('Harika!'));
    await tester.pumpAndSettle();

    expect(find.text('Canlı 1v1 Düello Kur (1 Dk Link)'), findsOneWidget);
  });
}
