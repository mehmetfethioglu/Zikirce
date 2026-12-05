import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/features/daily_challenge/domain/challenge_invite.dart';
import 'package:lugat/features/daily_challenge/presentation/screens/daily_challenge_screen.dart';
import 'package:lugat/features/daily_challenge/presentation/widgets/challenge_share_sheet.dart';
import 'package:lugat/features/daily_challenge/presentation/widgets/daily_challenge_summary_view.dart';
import 'package:lugat/features/daily_challenge/state/daily_challenge_state.dart';
import 'package:lugat/features/lobby/presentation/widgets/isometric_home_hud.dart';
import 'package:lugat/features/lobby/world_25d/lobby_island_state.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/stats/presentation/widgets/divan_league_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ChallengeFakeDict implements DictionaryRepository {
  _ChallengeFakeDict() {
    for (final letter in kDailyChallengeLetters) {
      for (var i = 1; i <= 4; i++) {
        _entries.add(
          DictionaryEntry(
            key: '${letter}KELIME$i',
            display: '${letter}kelime$i',
            clue: 'Anlam $i',
            meaning: 'Detaylı anlam $i',
            tier: 1,
            normalizedClue: 'ANLAM $i',
          ),
        );
      }
    }
  }

  final List<DictionaryEntry> _entries = [];

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) {
    final norm = TurkishText.normalize(normalizedLetter);
    if (norm.isEmpty) return const [];
    return _entries.where((e) => e.key.startsWith(norm[0])).toList();
  }

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) =>
      _entries.take(limit).toList();

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      _entries.where((e) => e.key != excludeKey).take(count).toList();

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    final norm = TurkishText.normalize(normalizedKey);
    for (final e in _entries) {
      if (e.key == norm) return e;
    }
    return null;
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => _entries;

  @override
  int get totalCount => _entries.length;
}

class _ChallengeFakeLevelRepo implements LevelRepository {
  static const _pack = QuotePack(
    id: 'rn_sozler',
    title: 'Sözler',
    subtitle: 'Test',
    authorGroup: 'Bediüzzaman Said Nursî',
    price: 0,
    iconName: 'auto_stories',
    accentHex: '#2A6B5C',
  );

  @override
  Future<void> ensureLoaded() async {}
  @override
  Future<void> reloadFromCache() async {}
  @override
  int get corpusVersion => 4;
  @override
  List<QuotePack> get packs => const [_pack];
  @override
  QuotePack? packById(String id) => id == _pack.id ? _pack : null;
  @override
  List<PuzzleLevel> levelsInPack(String packId) => const [];
  @override
  List<PuzzleLevel> get levels => const [];
  @override
  PuzzleLevel getLevel(int id) => throw UnimplementedError();
  @override
  PuzzleLevel getDailyLevel(DateTime date) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'ChallengeShareSheet renders cleanly at 360x640, copies code, validates input & starts duel',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'daily_27_runs_2026-12-05': 1,
      'daily_27_pts_2026-12-05': 210,
    });
    final prefs = await SharedPreferences.getInstance();
    final overrides = [
      sharedPreferencesProvider.overrideWithValue(prefs),
      dictionaryRepositoryProvider.overrideWithValue(_ChallengeFakeDict()),
      levelRepositoryProvider.overrideWithValue(_ChallengeFakeLevelRepo()),
      cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
      soundServiceProvider.overrideWithValue(const NoopSoundService()),
      voiceNarrationServiceProvider
          .overrideWithValue(const NoopVoiceNarrationService()),
      monetizationServiceProvider
          .overrideWithValue(const NoopCuhelaMonetizationService()),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => showChallengeShareSheet(
                    ctx,
                    presetInvite: const ChallengeInvite(
                      dateKey: '2026-12-05',
                      sessionIndex: 0,
                      targetScore: 210,
                    ),
                  ),
                  child: const Text('Aç'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Arkadaşına Meydan Oku'), findsOneWidget);
    expect(find.text('CUHELA-20261205-0-210'), findsOneWidget);
    expect(find.text('Arkadaşına Meydan Oku • Paylaş'), findsOneWidget);

    await tester.tap(find.byTooltip('Kodu Kopyala'));
    await tester.pumpAndSettle();
    expect(find.text('Kod kopyalandı!'), findsOneWidget);

    // Invalid code shows validation message
    await tester.enterText(find.byType(TextField), 'GECERSIZ');
    await tester.tap(find.text('Düelloya Başla'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Geçerli bir kod'), findsOneWidget);

    // Valid code closes sheet and pushes DailyChallengeScreen
    await tester.enterText(find.byType(TextField), 'CUHELA-20261205-0-210');
    await tester.tap(find.text('Düelloya Başla'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyChallengeScreen), findsOneWidget);
    expect(find.textContaining('Hedef: 210 P'), findsOneWidget);
  });

  testWidgets(
      'DivanLeagueCard & IsometricHomeHud expose Arkadaşına Meydan Oku entry points',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var hudTapped = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dictionaryRepositoryProvider.overrideWithValue(_ChallengeFakeDict()),
          levelRepositoryProvider.overrideWithValue(_ChallengeFakeLevelRepo()),
          cloudSyncServiceProvider
              .overrideWithValue(const NoopCloudSyncService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: DivanLeagueCard(progress: PlayerProgress.initial()),
                  ),
                ),
                SizedBox(
                  height: 200,
                  child: IsometricHomeHud(
                    nickname: 'Kâtip',
                    progress: PlayerProgress.initial(),
                    todayKey: '2026-12-05',
                    islandState: const LobbyIslandState.stats(),
                    onAvatarTap: () {},
                    onOpenQuests: () {},
                    onOpenAtelier: () {},
                    onOpenRituals: () {},
                    onOpenSolvedQuotes: () {},
                    onOpenChallenge: () => hudTapped++,
                    onIslandAction: () {},
                    onIslandDismiss: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Arkadaşına Meydan Oku'));
    await tester.pump();
    expect(hudTapped, 1);

    expect(
      find.text('Arkadaşına Meydan Oku (Paylaş / Kod Gir)'),
      findsOneWidget,
    );
    await tester.tap(find.text('Arkadaşına Meydan Oku (Paylaş / Kod Gir)'));
    await tester.pumpAndSettle();
    expect(find.text('Arkadaşına Meydan Oku'), findsOneWidget);
  });

  testWidgets(
      'DailyChallengeSummaryView renders prominent Arkadaşına Meydan Oku share CTA at 360x640',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _ChallengeFakeDict();
    final questions = List<DailyQuestionItem>.generate(
      kDailyChallengeLetters.length,
      (i) {
        final target = dict.lookup('${kDailyChallengeLetters[i]}KELIME1')!;
        return DailyQuestionItem(
          index: i,
          letter: kDailyChallengeLetters[i],
          target: target,
          options: [target],
        );
      },
    );
    final finishedState = DailyChallengeState.initial(
      dateKey: '2026-12-05',
      questions: questions,
      maxSeconds: 12,
      alreadyCompletedToday: false,
    ).copyWith(
      isFinished: true,
      earnedPoints: 245,
      earnedCoins: 30,
      statuses: List.filled(kDailyChallengeLetters.length, LetterNodeStatus.correct),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dictionaryRepositoryProvider.overrideWithValue(dict),
          levelRepositoryProvider.overrideWithValue(_ChallengeFakeLevelRepo()),
          cloudSyncServiceProvider
              .overrideWithValue(const NoopCloudSyncService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: DailyChallengeSummaryView(
              state: finishedState,
              onReplay: () {},
              onDone: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Arkadaşına Meydan Oku • Paylaş'), findsOneWidget);
  });
}
