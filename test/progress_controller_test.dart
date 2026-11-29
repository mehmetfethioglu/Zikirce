import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/repositories/progress_repository.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';

class _FakeLevelRepository implements LevelRepository {
  final List<QuotePack> _packs = const [
    QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'Bediüzzaman Said Nursî',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    ),
    QuotePack(
      id: 'rn_sualar',
      title: 'Şuâlar',
      subtitle: 'Tevhid delilleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 100,
      iconName: 'flare',
      accentHex: '#8C3B2B',
    ),
  ];

  final List<PuzzleLevel> _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Birinci Söz',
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
  int get corpusVersion => 4;

  @override
  Future<void> reloadFromCache() async {}

  @override
  Future<void> ensureLoaded() async {}

  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;

  @override
  PuzzleLevel getLevel(int id) => _levels.first;

  @override
  List<PuzzleLevel> get levels => _levels;

  @override
  List<PuzzleLevel> levelsInPack(String packId) =>
      _levels.where((l) => l.packId == packId).toList(growable: false);

  @override
  QuotePack? packById(String id) {
    for (final p in _packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  List<QuotePack> get packs => _packs;
}

class _FakeDictionaryRepository implements DictionaryRepository {
  final _entries = const [
    DictionaryEntry(
      key: 'KALEM',
      display: 'Kalem',
      clue: 'Yazı aracı',
      meaning: 'Yazı yazmaya yarayan araç',
      tier: 1,
      normalizedClue: 'YAZI ARACI',
    ),
  ];

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) => _entries;

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => _entries;

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      const [];

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    final k = TurkishText.normalize(normalizedKey);
    for (final e in _entries) {
      if (e.key == k) return e;
    }
    return null;
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => _entries;

  @override
  int get totalCount => _entries.length;
}

class _InMemoryProgressRepository implements ProgressRepository {
  PlayerProgress stored = PlayerProgress.initial();
  ThemeMode theme = ThemeMode.system;

  @override
  PlayerProgress loadProgress() => stored;

  @override
  ThemeMode loadThemeMode() => theme;

  @override
  Future<void> saveProgress(PlayerProgress progress) async {
    stored = progress;
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    theme = mode;
  }
}

void main() {
  late _InMemoryProgressRepository progressRepo;
  late ProgressController controller;

  setUp(() async {
    progressRepo = _InMemoryProgressRepository();
    controller = ProgressController(
      levelRepository: _FakeLevelRepository(),
      dictionaryRepository: _FakeDictionaryRepository(),
      progressRepository: progressRepo,
    );
    await controller.init();
  });

  test('init normalizes legacy pack and setSessionQuoteCount clamps 3..6',
      () async {
    progressRepo.stored =
        PlayerProgress.initial().copyWith(selectedPackId: 'pack_mecelle');
    await controller.init();
    expect(controller.state.isInitialized, isTrue);
    expect(controller.state.progress.selectedPackId, 'rn_sozler');

    await controller.setSessionQuoteCount(2);
    expect(controller.state.progress.selectedSessionQuoteCount, 3);
    await controller.setSessionQuoteCount(9);
    expect(controller.state.progress.selectedSessionQuoteCount, 6);
  });

  test('packs, shop items, streak freeze, recall mastery & backup JSON work',
      () async {
    // 150 coins -> buy Streak Freeze (100 coins -> 50 left)
    expect(await controller.purchaseStreakFreeze(), isTrue);
    expect(controller.state.progress.streakFreezeCount, 1);
    expect(controller.state.progress.coins, 50);

    // 50 < 100 -> rn_sualar cannot be unlocked yet
    expect(await controller.purchasePack('rn_sualar'), isFalse);

    // QuickReview awards +15 only once per day; earn bonus coins via applyExternalProgress
    await controller.completeQuickReview(correctCount: 4);
    expect(
      controller.state.progress.coins,
      50 + ProgressController.recallBonusCoins,
    );
    final coinsAfterFirst = controller.state.progress.coins;
    await controller.completeQuickReview(correctCount: 5);
    expect(controller.state.progress.coins, coinsAfterFirst);

    await controller.applyExternalProgress(
      controller.state.progress.copyWith(coins: 200),
    );
    expect(await controller.purchasePack('rn_sualar'), isTrue);
    expect(controller.state.progress.unlockedPackIds, contains('rn_sualar'));
    expect(controller.state.progress.selectedPackId, 'rn_sualar');

    // Shop item equip & recall mastery
    expect(await controller.purchaseShopItem('editorial_obsidian'), isFalse);
    await controller.applyExternalProgress(
      controller.state.progress.copyWith(coins: 150),
    );
    expect(await controller.purchaseShopItem('editorial_obsidian'), isTrue);
    expect(
      controller.state.progress.selectedShareThemeId,
      'editorial_obsidian',
    );

    await controller.toggleSavedWord('KALEM');
    expect(controller.state.progress.savedWords, contains('KALEM'));
    await controller.recordRecallAnswer(wordKey: 'KALEM', correct: true);
    expect(controller.state.progress.masteryOf('KALEM'), 1);
    await controller.recordRecallAnswer(wordKey: 'KALEM', correct: true);
    expect(controller.state.progress.masteryOf('KALEM'), 2);

    // Music & Sound toggles + Backup roundtrip
    await controller.setMusicEnabled(false);
    expect(controller.state.progress.musicEnabled, isFalse);

    final exported = controller.exportProgressJson();
    await controller.resetProgress();
    expect(controller.state.progress.unlockedPackIds, isNot(contains('rn_sualar')));
    expect(controller.state.progress.musicEnabled, isTrue);
    expect(await controller.importProgressJson(exported), isTrue);
    expect(controller.state.progress.unlockedPackIds, contains('rn_sualar'));
    expect(controller.state.progress.musicEnabled, isFalse);
  });
}
