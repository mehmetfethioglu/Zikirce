import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/multi_quote_session.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/features/lobby/domain/medrese_catalog.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/runner/domain/runner_economy_controller.dart';
import 'package:lugat/features/runner/domain/runner_engine.dart';
import 'package:lugat/features/runner/domain/runner_predator_catalog.dart';
import 'package:lugat/features/runner/presentation/runner_lobby_world.dart';
import 'package:lugat/features/session/state/session_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptyDictRepo implements DictionaryRepository {
  @override
  Future<void> ensureLoaded() async {}
  @override
  List<DictionaryEntry> getAll({int limit = 200}) => const [];
  @override
  DictionaryEntry? lookup(String normalizedKey) => null;
  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];
  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) => const [];
  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) => const [];
  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) => const [];
  @override
  int get totalCount => 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RunnerEngine & Predators', () {
    test('escalates and cycles through all 5 predators every 180m / 900m', () {
      expect(PredatorCatalog.activeForDistance(0).kind, PredatorKind.wolf);
      expect(PredatorCatalog.activeForDistance(200).kind, PredatorKind.lion);
      expect(PredatorCatalog.activeForDistance(400).kind, PredatorKind.tiger);
      expect(PredatorCatalog.activeForDistance(600).kind, PredatorKind.eagle);
      expect(PredatorCatalog.activeForDistance(800).kind, PredatorKind.dragon);
      expect(PredatorCatalog.activeForDistance(900).kind, PredatorKind.wolf);
      expect(PredatorCatalog.activeForDistance(1080).kind, PredatorKind.lion);
      expect(PredatorCatalog.activeForDistance(1620).kind, PredatorKind.dragon);

      final nextInfo = PredatorCatalog.nextPredatorInfo(740);
      expect(nextInfo.next.kind, PredatorKind.wolf);
      expect(nextInfo.metersRemaining, 160);
    });

    test('jump clears lowBarrier, slide clears eagleDive & dragonFlame, and coins accumulate', () {
      final engine = RunnerEngine(seed: 42)..startRun(runSeconds: 30);

      engine.debugSpawnCoin(lane: 1, z: 0.08);
      final coinTick = engine.step(0.03);
      expect(coinTick.coinCollected, isTrue);
      expect(engine.state.coinsCollected, 1);

      engine.jump();
      engine.debugSpawnObstacle(lane: 1, kind: ObstacleKind.lowBarrier, z: 0.12);
      for (var i = 0; i < 4; i++) {
        final tick = engine.step(0.05);
        expect(tick.stumbled, isFalse);
      }

      engine.slide();
      engine.debugSpawnObstacle(lane: 1, kind: ObstacleKind.eagleDive, z: 0.07);
      final slideTick = engine.step(0.03);
      expect(slideTick.stumbled, isFalse);

      engine.slide();
      engine.debugSpawnObstacle(lane: 1, kind: ObstacleKind.dragonFlame, z: 0.07);
      final dragonSlideTick = engine.step(0.03);
      expect(dragonSlideTick.stumbled, isFalse);
    });

    test('repeated hits trigger caughtByBeast and low run time opens Medrese sanctuary', () {
      final caughtEngine = RunnerEngine(seed: 7)..startRun(runSeconds: 30);
      caughtEngine.debugSpawnObstacle(lane: 1, kind: ObstacleKind.tallPillar, z: 0.07);
      final hit1 = caughtEngine.step(0.02);
      expect(hit1.stumbled, isTrue);
      expect(caughtEngine.state.phase, RunnerPhase.running);

      caughtEngine.debugSpawnObstacle(lane: 1, kind: ObstacleKind.tallPillar, z: 0.07);
      final hit2 = caughtEngine.step(0.02);
      expect(hit2.caught, isTrue);
      expect(caughtEngine.state.phase, RunnerPhase.caughtByBeast);

      final refugeEngine = RunnerEngine(seed: 9)..startRun(runSeconds: 8);
      expect(refugeEngine.state.phase, RunnerPhase.sanctuaryApproaching);
      for (var i = 0; i < 200 && !refugeEngine.state.isFinished; i++) {
        refugeEngine.step(0.05);
      }
      expect(refugeEngine.state.phase, RunnerPhase.reachedSanctuary);
    });

    test('keeps the same predator locked throughout a single run while escalating between runs', () {
      final engine = RunnerEngine(seed: 11)..startRun(runSeconds: 30, startingTotalMeters: 0);
      expect(engine.state.activePredatorKind, PredatorKind.wolf);

      for (var i = 0; i < 400; i++) {
        engine.step(0.05);
      }
      expect(engine.state.distanceMeters, greaterThan(190));
      expect(engine.state.activePredatorKind, PredatorKind.wolf);

      engine.startRun(runSeconds: 30, startingTotalMeters: 300);
      expect(engine.state.activePredatorKind, PredatorKind.lion);
      for (var i = 0; i < 400; i++) {
        engine.step(0.05);
      }
      expect(engine.state.startingTotalMeters + engine.state.distanceMeters, greaterThan(370));
      expect(engine.state.activePredatorKind, PredatorKind.lion);
    });
  });

  group('RunnerEconomyController & Session Bridge', () {
    test('run coins add ONLY to sessionBonusTimeSeconds (not Akce) and flow into SessionController',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
          voiceNarrationServiceProvider
              .overrideWithValue(const NoopVoiceNarrationService()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(progressControllerProvider.notifier).init();
      final initialCoins = container.read(progressControllerProvider).progress.coins;

      final eco = container.read(runnerEconomyControllerProvider.notifier);
      final delta = await eco.recordRunResult(
        distanceMeters: 220,
        coinsCollected: 18,
        remainingRunSeconds: 0,
      );
      expect(delta, 18);
      expect(
        container.read(runnerEconomyControllerProvider).sessionBonusTimeSeconds,
        18,
      );
      expect(
        container.read(progressControllerProvider).progress.coins,
        initialCoins,
      );

      final consumed = await eco.consumeSessionBonusSeconds();
      expect(consumed, 18);
      expect(
        container.read(runnerEconomyControllerProvider).sessionBonusTimeSeconds,
        0,
      );

      const pack = QuotePack(
        id: 'rn_sozler',
        title: 'Sözler',
        subtitle: 'Test',
        authorGroup: 'Bediüzzaman',
        price: 0,
        iconName: 'menu_book',
        accentHex: '#2A6B5C',
      );
      final quote = PuzzleLevel(
        id: 1,
        packId: pack.id,
        tier: 1,
        source: 'Birinci Söz',
        template: '{0} güzeldir.',
        letters: const ['H'],
        rows: 1,
        cols: 1,
        words: const [
          PlacedWord(index: 0, word: 'HAK', display: 'Hak', clue: 'Doğru', row: 0, col: 0),
        ],
      );
      final session = MultiQuoteSession(
        pack: pack,
        quotes: [SessionQuoteSlot(quote: quote, targetWordKeys: const ['HAK'])],
        boardLevel: quote,
        wordToQuoteIds: const {'HAK': [1]},
        durationSeconds: 60,
      );
      final ctrl = SessionController(
        parentRef: container.read(Provider((ref) => ref)),
        session: session,
        dictionary: _EmptyDictRepo(),
        enableTicker: false,
        runnerBonusSeconds: consumed,
      );
      addTearDown(ctrl.dispose);
      expect(ctrl.state.totalSeconds, 78);
      expect(ctrl.state.appliedRunnerBonusSeconds, 18);

      final gainedFuel = await eco.grantRunTimeFromSession(
        foundWords: 4,
        correctGuesses: 4,
        stars: 3,
        bestCombo: 2,
      );
      expect(gainedFuel, 30);
      expect(container.read(runnerEconomyControllerProvider).runTimeBankSeconds, 30);

      expect(RunnerEconomyState.maxSessionBonusSeconds, 180);
      final highDelta = await eco.recordRunResult(
        distanceMeters: 420,
        coinsCollected: 95,
        remainingRunSeconds: 10,
      );
      expect(highDelta, 95);
      final consumedHigh = await eco.consumeSessionBonusSeconds();
      expect(consumedHigh, 95);

      final bigCtrl = SessionController(
        parentRef: container.read(Provider((ref) => ref)),
        session: session,
        dictionary: _EmptyDictRepo(),
        enableTicker: false,
        runnerBonusSeconds: consumedHigh,
      );
      addTearDown(bigCtrl.dispose);
      expect(bigCtrl.state.totalSeconds, 155);
      expect(bigCtrl.state.appliedRunnerBonusSeconds, 95);
    });
  });

  testWidgets('RunnerLobbyWorld renders cleanly at 360x640, starts run & responds to swipe',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final spec = MedreseCatalog.forPack(
      const QuotePack(
        id: 'rn_sozler',
        title: 'Sözler',
        subtitle: 'Test',
        authorGroup: 'Bediüzzaman',
        price: 0,
        iconName: 'menu_book',
        accentHex: '#2A6B5C',
      ),
      index: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: RunnerLobbyWorld(
              activeSpec: spec,
              onEnterMedrese: () {},
              onEnterDaily27: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('runner_start_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('runner_start_button')));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Gaflet Kurdu peşinde!'), findsOneWidget);
    await tester.fling(find.byType(RunnerLobbyWorld), const Offset(-120, 0), 800);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}
