import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/cloud_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/league_models.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/repositories/progress_repository.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/features/leaderboard/domain/leaderboard_engine.dart';
import 'package:lugat/features/leaderboard/presentation/widgets/leaderboard_podium.dart';
import 'package:lugat/features/lobby/domain/medrese_catalog.dart';
import 'package:lugat/features/lobby/presentation/screens/medrese_sessions_screen.dart';
import 'package:lugat/features/lobby/presentation/widgets/session_isometric_tile.dart';
import 'package:lugat/features/lobby/presentation/widgets/talebe_walker_widget.dart';
import 'package:lugat/features/lobby/presentation/widgets/valley_halil_walker.dart';
import 'package:lugat/features/lobby/presentation/widgets/valley_tree_painter.dart';
import 'package:lugat/features/session/presentation/screens/session_screen.dart';
import 'package:lugat/features/stats/presentation/widgets/profile_leaderboard_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestLevelRepo implements LevelRepository {
  _TestLevelRepo() {
    _packs = const [
      QuotePack(
        id: 'rn_sozler',
        title: 'Sözler',
        subtitle: 'İman hakikatleri',
        authorGroup: 'Bediüzzaman',
        price: 0,
        iconName: 'auto_stories',
        accentHex: '#2A6B5C',
      ),
      QuotePack(
        id: 'rn_sualar',
        title: 'Şuâlar',
        subtitle: 'Tevhid delilleri',
        authorGroup: 'Bediüzzaman',
        price: 100,
        iconName: 'flare',
        accentHex: '#8C3B2B',
      ),
    ];
    _levels = [
      for (var i = 1; i <= 10; i++)
        PuzzleLevel(
          id: i,
          packId: 'rn_sozler',
          tier: 1,
          author: 'Bediüzzaman Said Nursî',
          source: 'Ders $i',
          template: 'Güzel {0} ve {1}.',
          letters: const [],
          rows: 0,
          cols: 0,
          words: const [
            PlacedWord(
              index: 0,
              word: 'KALEM',
              display: 'Kalem',
              surface: 'kalem',
              clue: 'Yazı aracı',
              row: 0,
              col: 0,
            ),
            PlacedWord(
              index: 1,
              word: 'HİKMET',
              display: 'Hikmet',
              surface: 'hikmet',
              clue: 'Bilgelik',
              row: 0,
              col: 0,
            ),
          ],
        ),
    ];
  }

  late final List<QuotePack> _packs;
  late final List<PuzzleLevel> _levels;

  @override
  int get corpusVersion => 4;

  @override
  Future<void> ensureLoaded() async {}

  @override
  Future<void> reloadFromCache() async {}

  @override
  List<QuotePack> get packs => _packs;

  @override
  List<PuzzleLevel> get levels => _levels;

  @override
  List<PuzzleLevel> levelsInPack(String packId) =>
      _levels.where((l) => l.packId == packId).toList(growable: false);

  @override
  QuotePack? packById(String id) =>
      _packs.where((p) => p.id == id).firstOrNull;

  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;

  @override
  PuzzleLevel getLevel(int id) => _levels.first;
}

class _TestDictRepo implements DictionaryRepository {
  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) => const [];

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => const [
        DictionaryEntry(
          key: 'KALEM',
          display: 'Kalem',
          clue: 'Yazı aracı',
          meaning: 'Yazı aracı',
          tier: 1,
          normalizedClue: 'YAZI ARACI',
        ),
      ];

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      getAll();

  @override
  DictionaryEntry? lookup(String normalizedKey) => null;

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];

  @override
  int get totalCount => 1;
}

class _FakeRemoteLeaderboardCloud implements CloudSyncService {
  _FakeRemoteLeaderboardCloud(this.summary);
  final DailyLeaderboardSummary? summary;

  @override
  bool get isEnabled => true;

  @override
  CloudIdentity get identity => const CloudIdentity(
        playerId: 'me_1',
        secretToken: 'tok',
        nickname: 'Mektepli',
      );

  @override
  DateTime? get lastSyncedAt => null;

  @override
  Map<String, String> buildAuthHeaders() => const {};

  @override
  Future<DailyLeaderboardSummary?> fetchDailyLeaderboard({
    required String dateKey,
    String scope = 'daily',
  }) async =>
      summary;

  @override
  Future<WeeklyLeagueSummary?> fetchWeeklyLeague({
    required String dateKey,
  }) async =>
      null;

  @override
  Future<void> replaceIdentity(CloudIdentity next, {int? syncedUpdatedAtMs}) async {}

  @override
  Future<void> resetIdentity() async {}

  @override
  Future<DailyLeaderboardSummary?> submitAndFetchDailyLeaderboard({
    required String dateKey,
    required int score,
    required int elapsedMs,
  }) async =>
      summary;

  @override
  Future<CloudSyncResult> syncProgress(PlayerProgress localProgress) async =>
      const CloudSyncResult(status: CloudSyncStatus.synced);

  @override
  Future<CloudIdentity> updateNickname(String nickname) async => identity;

  @override
  Future<NicknameClaimResult> claimNickname(String nickname) async =>
      NicknameClaimResult(ok: true, nickname: nickname.trim());
}

void main() {
  test('Default theme mode is ThemeMode.light when no preference saved', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = SharedPreferencesProgressRepository(prefs);
    expect(repo.loadThemeMode(), ThemeMode.light);
  });

  test('All 23 corpus packs map chronologically to unique historical Medreses and distinct architectures',
      () async {
    final corpusFile = File('assets/data/risale_corpus.json.gz');
    final corpusRaw =
        utf8.decode(gzip.decode(await corpusFile.readAsBytes()));
    final decoded = jsonDecode(corpusRaw) as Map<String, dynamic>;
    final packs = (decoded['packs'] as List<dynamic>)
        .map((e) => QuotePack.fromJson(e as Map<String, dynamic>))
        .toList();

    expect(packs.length, 23);
    final names = <String>{};
    final styles = <MedreseArchStyle>{};
    var prevYear = 0;
    for (var i = 0; i < packs.length; i++) {
      final pack = packs[i];
      final spec = MedreseCatalog.forPack(pack, index: i);
      expect(spec.orderNumber, i + 1);
      expect(spec.year >= prevYear, isTrue,
          reason: 'Non-chronological order at ${spec.name}');
      prevYear = spec.year;
      expect(spec.name, isNot(equals(pack.title)));
      expect(names.add(spec.name), isTrue, reason: 'Duplicate name: ${spec.name}');
      expect(styles.add(spec.archStyle), isTrue,
          reason: 'Duplicate archStyle: ${spec.archStyle}');
    }
  });

  test('MedreseCatalog.buildSessions & PlayerProgress.sessionStars preserve progress', () {
    final repo = _TestLevelRepo();
    final pack = repo.packs.first;
    final initial = PlayerProgress.initial().copyWith(selectedSessionQuoteCount: 4);
    final sessions0 = MedreseCatalog.buildSessions(
      pack: pack,
      packLevels: repo.levelsInPack(pack.id),
      progress: initial,
    );
    expect(sessions0.length, 3);
    expect(sessions0[0].unlocked, isTrue);
    expect(sessions0[1].unlocked, isFalse);

    final withStars = initial.copyWith(sessionStars: const {'rn_sozler:0': 2});
    final roundTrip = PlayerProgress.fromJson(withStars.toJson());
    expect(roundTrip.starsForSession('rn_sozler:0'), 2);
    expect(PlayerProgress.fromJson(const {'coins': 100}).sessionStars, isEmpty);

    final sessions1 = MedreseCatalog.buildSessions(
      pack: pack,
      packLevels: repo.levelsInPack(pack.id),
      progress: roundTrip,
    );
    expect(sessions1[0].earnedStars, 2);
    expect(sessions1[1].unlocked, isTrue);
  });

  test('LeaderboardEngine never fabricates fictional rivals', () {
    expect(
      LeaderboardEngine.buildRealDailyEntries(
        remoteSummary: null,
        playerNickname: 'Mektepli',
        localTodayScore: null,
      ),
      isEmpty,
    );

    final localOnly = LeaderboardEngine.buildRealDailyEntries(
      remoteSummary: null,
      playerNickname: 'Mektepli',
      localTodayScore: 19,
    );
    expect(localOnly.length, 1);
    expect(localOnly.first.nickname, 'Mektepli');
    expect(localOnly.first.score, 19);
    expect(localOnly.first.isCurrentPlayer, isTrue);

    const summary = DailyLeaderboardSummary(
      dateKey: '2026-12-01',
      totalPlayers: 2,
      playerRank: 2,
      topEntries: [
        LeaderboardEntry(
          playerId: 'p1',
          nickname: 'Ahmet',
          score: 24,
          elapsedMs: 41000,
          rank: 1,
          isCurrentPlayer: false,
        ),
        LeaderboardEntry(
          playerId: 'me_1',
          nickname: 'Mektepli',
          score: 19,
          elapsedMs: 52000,
          rank: 2,
          isCurrentPlayer: true,
        ),
      ],
    );
    final remote = LeaderboardEngine.buildRealDailyEntries(
      remoteSummary: summary,
      playerNickname: 'Mektepli',
      localTodayScore: 19,
    );
    expect(remote.length, 2);
    expect(remote.first.nickname, 'Ahmet');
  });

  testWidgets(
      'ProfileLeaderboardCard renders real podium & list without fake entries on 360x640',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const summary = DailyLeaderboardSummary(
      dateKey: '2026-12-01',
      totalPlayers: 4,
      playerRank: 2,
      playerTotalScore: 880,
      topEntries: [
        LeaderboardEntry(playerId: 'u1', nickname: 'Zeynep', score: 380, elapsedMs: 39000, rank: 1, isCurrentPlayer: false, totalScore: 1050),
        LeaderboardEntry(playerId: 'me_1', nickname: 'Mektepli', score: 340, elapsedMs: 45000, rank: 2, isCurrentPlayer: true, totalScore: 880),
        LeaderboardEntry(playerId: 'u3', nickname: 'Kerem', score: 260, elapsedMs: 51000, rank: 3, isCurrentPlayer: false, totalScore: 700),
        LeaderboardEntry(playerId: 'u4', nickname: 'Salih', score: 185, elapsedMs: 60000, rank: 4, isCurrentPlayer: false, totalScore: 540),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          levelRepositoryProvider.overrideWithValue(_TestLevelRepo()),
          dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
          cloudSyncServiceProvider.overrideWithValue(_FakeRemoteLeaderboardCloud(summary)),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(child: ProfileLeaderboardCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Günün Sıralaması'), findsOneWidget);
    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('Bu Hafta'), findsOneWidget);
    expect(find.text('Genel'), findsOneWidget);
    expect(find.byType(LeaderboardPodium), findsOneWidget);
    expect(find.text('Zeynep'), findsOneWidget);
    expect(find.text('Salih'), findsOneWidget);
    expect(find.text('#2 / 4'), findsOneWidget);
    expect(find.text('380 P'), findsOneWidget);
    expect(find.text('1050 Puan'), findsOneWidget);
    expect(find.text('540 Puan'), findsOneWidget);
    expect(find.textContaining('Bir üst sıraya +41 Puan kaldı!'), findsOneWidget);
    expect(find.textContaining('/27'), findsNothing);
    expect(find.textContaining('sn'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'MedreseSessionsScreen & TalebeWalkerWidget render cleanly without overflow on 360x640',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          levelRepositoryProvider.overrideWithValue(_TestLevelRepo()),
          dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Column(
            children: [
              TalebeWalkerWidget(
                nickname: 'Mektepli',
                progress: PlayerProgress.initial(),
                hopPhase: 0.4,
              ),
              const Expanded(child: MedreseSessionsScreen(packId: 'rn_sozler')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KARAVİYYİN'), findsOneWidget);
    expect(find.byType(SessionIsometricTile), findsNWidgets(3));
    expect(find.byType(BalikligolFinishTile), findsOneWidget);
    expect(find.byKey(const Key('valley_halil_paint')), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Oturum 1, 0 yıldız'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SessionScreen), findsOneWidget);
  });

  test('Halil valley target skips 3-star trees and sits under next target tree or Balıklıgöl', () {
    MedreseSessionNodeData makeNode(int num, {required int stars, required bool unlocked}) =>
        MedreseSessionNodeData(
          sessionIndex: num - 1,
          sessionNumber: num,
          sessionKey: 'rn_sozler:${num - 1}',
          anchorQuoteId: num,
          quoteIds: [num],
          completedQuotes: stars == 3 ? 1 : 0,
          totalQuotes: 1,
          earnedStars: stars,
          unlocked: unlocked,
          isCurrent: false,
        );

    final twoThreeStar = [
      makeNode(1, stars: 3, unlocked: true),
      makeNode(2, stars: 3, unlocked: true),
      makeNode(3, stars: 1, unlocked: true),
      makeNode(4, stars: 0, unlocked: false),
    ];
    expect(computeHalilValleyTargetIndex(twoThreeStar), 2);

    final allThreeStar = [
      makeNode(1, stars: 3, unlocked: true),
      makeNode(2, stars: 3, unlocked: true),
      makeNode(3, stars: 3, unlocked: true),
    ];
    expect(computeHalilValleyTargetIndex(allThreeStar), 3);

    const centers = [Offset(170, 500), Offset(230, 384), Offset(160, 268)];
    const summit = Offset(180, 146);
    final route = buildHalilValleyRoute(
      startPos: const Offset(170, 560),
      startSessionIdx: 0,
      targetIndex: 2,
      nodeCenters: centers,
      summitCenter: summit,
      width: 360,
    );
    expect(route.contains(centers[0]), isTrue);
    expect(route.contains(centers[1]), isTrue);
    expect(route.contains(centers[2]), isTrue);
    expect(
      route.last,
      halilSitSpotForTarget(targetIndex: 2, nodeCenters: centers, summitCenter: summit, width: 360),
    );

    final proj = projectTapOntoValleyRoad(
      tap: const Offset(228, 386),
      nodeCenters: centers,
      summitCenter: summit,
    );
    expect(proj.nearestIdx, 1);
    final stroll = buildHalilRoadStrollRoute(
      startPos: centers[0],
      startIdx: 0,
      targetRoadPoint: proj.point,
      targetIdx: proj.nearestIdx,
      nodeCenters: centers,
      summitCenter: summit,
    );
    expect(stroll.last, proj.point);
  });
}
