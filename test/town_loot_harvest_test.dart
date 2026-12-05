import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/features/lobby/presentation/screens/home_lobby_screen.dart';
import 'package:lugat/features/lobby/world_25d/town_loot_controller.dart';
import 'package:lugat/features/lobby/world_25d/town_loot_models.dart';
import 'package:lugat/features/lobby/world_25d/town_map_data.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HarvestFakeLevelRepo implements LevelRepository {
  final _packs = const [
    QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'İman ve Kur\'an hakikatleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    ),
    QuotePack(
      id: 'rn_mektubat',
      title: 'Mektubat',
      subtitle: 'İrşad mektupları',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'mail',
      accentHex: '#37538C',
    ),
    QuotePack(
      id: 'rn_lemalar',
      title: 'Lem\'alar',
      subtitle: 'Hikmet nükteleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'light',
      accentHex: '#B3651B',
    ),
    QuotePack(
      id: 'rn_sualar',
      title: 'Şuâlar',
      subtitle: 'Tevhid delilleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'flare',
      accentHex: '#8C3B2B',
    ),
    QuotePack(
      id: 'rn_mesnevi',
      title: 'Mesnevî-i Nuriye',
      subtitle: 'Nurlar fihristesi',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'menu_book',
      accentHex: '#2E7D5B',
    ),
  ];

  final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Ders 1',
      template: 'Güzel {0}.',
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
      ],
    ),
  ];

  @override
  List<QuotePack> get packs => _packs;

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

  @override
  List<PuzzleLevel> get levels => _levels;

  @override
  int get corpusVersion => 4;

  @override
  Future<void> reloadFromCache() async {}

  @override
  Future<void> ensureLoaded() async {}
}

class _HarvestFakeDictRepo implements DictionaryRepository {
  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) => const [];

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) => const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => const [];

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) => const [];

  @override
  DictionaryEntry? lookup(String normalizedKey) => null;

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];

  @override
  int get totalCount => 0;
}

void main() {
  group('TownLootPolicy', () {
    test('spawns 25% Bereket Hasadı near pack doorway clamped to walkable road', () {
      final repo = _HarvestFakeLevelRepo();
      final drops = TownLootPolicy.buildSessionHarvestDrops(
        packId: 'rn_mektubat',
        earnedCoins: 40,
        earnedIrfanPoints: 60,
        mapData: TownMapData.fallback,
        packs: repo.packs,
        seedMs: 123456,
      );

      final coinSum = drops
          .where((d) => d.kind == TownLootKind.coin)
          .fold<int>(0, (s, d) => s + d.amount);
      final irfanSum = drops
          .where((d) => d.kind == TownLootKind.irfan)
          .fold<int>(0, (s, d) => s + d.amount);

      expect(coinSum, 10);
      expect(irfanSum, 15);
      final door = TownMapData.fallback.medreseAnchors[1].doorOffset;
      for (final d in drops) {
        expect(d.u, inInclusiveRange(0.06, 0.94));
        expect(d.v, inInclusiveRange(0.08, 0.92));
        expect((d.offset - door).distance, lessThan(0.25));
      }

      expect(
        TownLootPolicy.buildSessionHarvestDrops(
          packId: 'rn_sozler',
          earnedCoins: 0,
          earnedIrfanPoints: 0,
          mapData: TownMapData.fallback,
          packs: repo.packs,
        ),
        isEmpty,
      );
    });

    test('enforceCap keeps newest maxActiveDrops and folds excess amounts without loss', () {
      final many = [
        for (var i = 0; i < 30; i++)
          TownLootDrop(
            id: 'd_$i',
            packId: 'rn_sozler',
            kind: i.isEven ? TownLootKind.coin : TownLootKind.irfan,
            amount: 3,
            u: 0.5,
            v: 0.5,
            createdAtMs: i,
          ),
      ];
      final capped = TownLootPolicy.enforceCap(many);
      expect(capped.length, TownLootPolicy.maxActiveDrops);
      expect(capped.fold<int>(0, (s, d) => s + d.amount), 90);
    });
  });

  group('TownLootController persistence & atomic magnet collection', () {
    test('persists across instances, prevents double collection, and credits coins + irfan',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _HarvestFakeLevelRepo();

      var grantedCoins = 0;
      var grantedIrfan = 0;
      final ctrl = TownLootController(
        sharedPreferences: prefs,
        onGrantCoins: (c) async => grantedCoins += c,
        onGrantIrfan: (p) async => grantedIrfan += p,
        soundService: const NoopSoundService(),
      );

      await ctrl.spawnSessionHarvest(
        packId: 'rn_sozler',
        earnedCoins: 40,
        earnedIrfanPoints: 40,
        packs: repo.packs,
      );
      expect(ctrl.state.hasDrops, isTrue);
      expect(ctrl.state.totalCoins, 10);
      expect(ctrl.state.totalIrfan, 10);

      // Simulate app restart via a new controller reading from SharedPreferences.
      final restored = TownLootController(
        sharedPreferences: prefs,
        onGrantCoins: (c) async => grantedCoins += c,
        onGrantIrfan: (p) async => grantedIrfan += p,
        soundService: const NoopSoundService(),
      );
      expect(restored.state.drops.length, ctrl.state.drops.length);

      final firstDrop = restored.state.drops.first;
      final res1 = await restored.collectNearby(
        halilNorm: firstDrop.offset,
        magnetRadius: 0.30,
      );
      expect(res1.totalCoins, 10);
      expect(res1.totalIrfan, 10);
      expect(grantedCoins, 10);
      expect(grantedIrfan, 10);
      expect(restored.state.hasDrops, isFalse);

      // Immediate second check at same spot collects nothing.
      final res2 = await restored.collectNearby(
        halilNorm: firstDrop.offset,
        magnetRadius: 0.30,
      );
      expect(res2.isEmpty, isTrue);
      expect(grantedCoins, 10);
    });
  });

  group('HomeLobbyScreen Bereket Hasadı widget flow', () {
    testWidgets('shows lobby_harvest_pill when drops exist and sweeps them when tapped',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _HarvestFakeLevelRepo();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          levelRepositoryProvider.overrideWithValue(repo),
          dictionaryRepositoryProvider.overrideWithValue(_HarvestFakeDictRepo()),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(progressControllerProvider.notifier).init();
      final initialCoins = container.read(progressControllerProvider).progress.coins;

      // Spawn harvest at rn_mesnevi (index 4 -> kumbet_r1_d1), distinct from rn_sozler.
      await container.read(townLootControllerProvider.notifier).spawnSessionHarvest(
            packId: 'rn_mesnevi',
            earnedCoins: 40,
            earnedIrfanPoints: 40,
            packs: repo.packs,
          );
      expect(container.read(townLootControllerProvider).hasDrops, isTrue);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: HomeLobbyScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pill = find.byKey(const Key('lobby_harvest_pill'));
      expect(pill, findsOneWidget);

      await tester.tap(pill);
      await tester.pumpAndSettle();

      expect(container.read(townLootControllerProvider).hasDrops, isFalse);
      expect(
        container.read(progressControllerProvider).progress.coins,
        initialCoins + 10,
      );
      expect(
        container
            .read(dailySessionLedgerProvider)
            .todayPoints(TurkishText.dateKey(DateTime.now())),
        10,
      );
      expect(find.byKey(const Key('lobby_harvest_pill')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
