import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/services/session_board_generator.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/session/state/session_controller.dart';
import 'package:lugat/features/session/state/session_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestDictRepo implements DictionaryRepository {
  final _entries = const [
    DictionaryEntry(
      key: 'HAKİKAT',
      display: 'Hakikat',
      clue: 'Gerçeklik, asıl ve öz',
      meaning: 'Gerçeklik, doğruluk, öz',
      tier: 1,
      normalizedClue: 'GERÇEKLİK, ASIL VE ÖZ',
    ),
    DictionaryEntry(
      key: 'HİKMET',
      display: 'Hikmet',
      clue: 'Bilgelik ve gizli gaye',
      meaning: 'Bilgelik, faydalı ilim',
      tier: 1,
      normalizedClue: 'BİLGELİK VE GİZLİ GAYE',
    ),
    DictionaryEntry(
      key: 'RAHMET',
      display: 'Rahmet',
      clue: 'Esirgeme ve merhamet',
      meaning: 'Acıma, şefkat ve ihsan',
      tier: 1,
      normalizedClue: 'ESİRGEME VE MERHAMET',
    ),
    DictionaryEntry(
      key: 'KUDRET',
      display: 'Kudret',
      clue: 'Güç ve sınırsız iktidar',
      meaning: 'Güç, takat, ilâhî kuvvet',
      tier: 1,
      normalizedClue: 'GÜÇ VE SINIRSIZ İKTİDAR',
    ),
    DictionaryEntry(
      key: 'BEREKET',
      display: 'Bereket',
      clue: 'Bolluk ve hayırlı artış',
      meaning: 'Fezâ ve hayırlı bolluk',
      tier: 1,
      normalizedClue: 'FEZA VE HAYIRLI BOLLUK',
    ),
    DictionaryEntry(
      key: 'SAADET',
      display: 'Saadet',
      clue: 'Mutluluk ve bahtiyarlık',
      meaning: 'Ebedî huzur ve mutluluk',
      tier: 1,
      normalizedClue: 'EBEDÎ HUZUR VE MUTLULUK',
    ),
    DictionaryEntry(
      key: 'TEFEKKÜR',
      display: 'Tefekkür',
      clue: 'Derin düşünme ve ibret alma',
      meaning: 'Varlıklar üzerinde derin düşünme',
      tier: 1,
      normalizedClue: 'DERİN DÜŞÜNME VE İBRET ALMA',
    ),
    DictionaryEntry(
      key: 'MÜBAREK',
      display: 'Mübarek',
      clue: 'Kutlu ve hayırlı olan',
      meaning: 'Bereketli, kutlu',
      tier: 1,
      normalizedClue: 'BEREKETLİ, KUTLU',
    ),
  ];

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) {
    final ch = TurkishText.normalize(normalizedLetter);
    if (ch.isEmpty) return const [];
    return _entries.where((e) => e.key.startsWith(ch[0])).toList();
  }

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => _entries;

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      _entries.where((e) => e.key != excludeKey).take(count).toList();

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

class _TestLevelRepo implements LevelRepository {
  static const pack = QuotePack(
    id: 'rn_sozler',
    title: 'Sözler',
    subtitle: 'Test Sözler',
    authorGroup: 'Bediüzzaman Said Nursî',
    price: 0,
    iconName: 'auto_stories',
    accentHex: '#2A6B5C',
  );

  final _quotes = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Birinci Söz',
      template: '{0} büyük bir {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'MÜBAREK',
          display: 'Mübarek',
          surface: 'Mübarek',
          clue: 'Kutlu ve hayırlı',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'BEREKET',
          display: 'Bereket',
          surface: 'bereket',
          clue: 'Bolluk',
          row: 0,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 2,
      packId: 'rn_sozler',
      tier: 1,
      source: 'İkinci Söz',
      template: '{0} ve {1} ile bak.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'HİKMET',
          display: 'Hikmet',
          surface: 'Hikmet',
          clue: 'Bilgelik',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'RAHMET',
          display: 'Rahmet',
          surface: 'rahmet',
          clue: 'Merhamet',
          row: 0,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 3,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Üçüncü Söz',
      template: '{0} içinde {1} vardır.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'KUDRET',
          display: 'Kudret',
          surface: 'Kudret',
          clue: 'Güç',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'HAKİKAT',
          display: 'Hakikat',
          surface: 'hakikat',
          clue: 'Gerçek',
          row: 0,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 4,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Dördüncü Söz',
      template: '{0} gerçek {1} getirir.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'TEFEKKÜR',
          display: 'Tefekkür',
          surface: 'Tefekkür',
          clue: 'Derin düşünme',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'SAADET',
          display: 'Saadet',
          surface: 'saadet',
          clue: 'Mutluluk',
          row: 0,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 5,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Beşinci Söz',
      template: '{0} bir {1} aynasıdır.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'RAHMET',
          display: 'Rahmet',
          surface: 'Rahmet',
          clue: 'Merhamet',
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
    PuzzleLevel(
      id: 6,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Altıncı Söz',
      template: '{0} yolu {1} iledir.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'SAADET',
          display: 'Saadet',
          surface: 'Saadet',
          clue: 'Mutluluk',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'MÜBAREK',
          display: 'Mübarek',
          surface: 'mübarek',
          clue: 'Kutlu',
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
  PuzzleLevel getDailyLevel(DateTime date) => _quotes.first;

  @override
  PuzzleLevel getLevel(int id) => _quotes[(id - 1) % _quotes.length];

  @override
  List<PuzzleLevel> get levels => _quotes;

  @override
  List<PuzzleLevel> levelsInPack(String packId) => _quotes;

  @override
  QuotePack? packById(String id) => pack;

  @override
  List<QuotePack> get packs => const [pack];
}

void main() {
  test('SessionBoardGenerator places all words cleanly for 3-6 quotes across seeds', () {
    const gen = SessionBoardGenerator();
    final repo = _TestLevelRepo();
    for (final count in const [3, 4, 5, 6]) {
      for (var seed = 1; seed <= 8; seed++) {
        final session = gen.generate(
          pack: _TestLevelRepo.pack,
          bookQuotes: repo.levels,
          completedQuoteIds: const {},
          quoteCount: count,
          seed: seed * 97,
        );
        expect(session.quotes.length, count);
        for (final w in session.boardLevel.words) {
          final cells = w.cells;
          for (var k = 0; k < cells.length; k++) {
            final (r, c) = cells[k];
            expect(r, inInclusiveRange(0, session.boardLevel.rows - 1));
            expect(c, inInclusiveRange(0, session.boardLevel.cols - 1));
            expect(session.boardLevel.letterAt(r, c), w.word[k]);
          }
        }
      }
    }
  });

  test('2-phase SessionController flows from wordHunt to quoteGuess to summary and persists coins',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _TestDictRepo();
    final lvlRepo = _TestLevelRepo();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(lvlRepo),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    const gen = SessionBoardGenerator();
    final session = gen.generate(
      pack: _TestLevelRepo.pack,
      bookQuotes: lvlRepo.levels,
      completedQuoteIds: const {},
      quoteCount: 3,
      seed: 123,
    );

    final ctrl = SessionController(
      parentRef: container.read(Provider((ref) => ref)),
      session: session,
      dictionary: dict,
      enableTicker: false,
      quizSeed: 7,
    );
    addTearDown(ctrl.dispose);

    // Find 1 word on board via path -> +4s and combo = 1
    final initialSec = ctrl.state.remainingSeconds;
    final target = ctrl.state.session.boardLevel.words.first;
    ctrl.updateActivePath(target.cells);
    ctrl.commitPath();
    expect(ctrl.state.foundWords, contains(target.word));
    expect(ctrl.state.comboCount, 1);
    expect(ctrl.state.remainingSeconds, initialSec + 4);

    // Transition to Phase 2 (Vecize Tahmin Oyunu)
    ctrl.finishWordHuntEarly();
    expect(ctrl.state.phase, SessionPhase.quoteGuess);
    expect(ctrl.state.guessQuestions.length, 3);

    // Solve all quotes one blank at a time
    for (var qIdx = 0; qIdx < 3; qIdx++) {
      while (!ctrl.state.isCurrentQuoteResolved) {
        final active = ctrl.state.currentBlankQuestion!;
        ctrl.submitBlankGuess(active.wordKey);
      }
      await ctrl.nextQuoteOrSummary();
    }

    expect(ctrl.state.phase, SessionPhase.summary);
    expect(ctrl.state.isCompleted, isTrue);
    expect(ctrl.state.earnedCoins, greaterThan(0));
    final progress = container.read(progressControllerProvider).progress;
    expect(progress.sessionsCompleted, 1);
    expect(progress.claimedDailyQuestIds, contains('q_quotes'));
    expect(progress.coins, 150 + ctrl.state.earnedCoins + 20);
  });

  test('timeout enters timeOutChoice when words remain and buyTimeExtension rescues +25s',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _TestDictRepo();
    final lvlRepo = _TestLevelRepo();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(lvlRepo),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    const gen = SessionBoardGenerator();
    final session = gen.generate(
      pack: _TestLevelRepo.pack,
      bookQuotes: lvlRepo.levels,
      completedQuoteIds: const {},
      quoteCount: 3,
      seed: 321,
    );

    final ctrl = SessionController(
      parentRef: container.read(Provider((ref) => ref)),
      session: session,
      dictionary: dict,
      enableTicker: false,
    );
    addTearDown(ctrl.dispose);

    final initialSec = ctrl.state.remainingSeconds;
    for (var i = 0; i < initialSec; i++) {
      ctrl.tickOneSecond();
    }
    expect(ctrl.state.phase, SessionPhase.timeOutChoice);

    final extended = await ctrl.buyTimeExtension();
    expect(extended, isTrue);
    expect(ctrl.state.phase, SessionPhase.wordHunt);
    expect(ctrl.state.remainingSeconds, SessionController.extensionSeconds);
    expect(container.read(progressControllerProvider).progress.coins, 150 - 35);

    // Next timeout -> proceed to quote guess stage instead of extending
    for (var i = 0; i < SessionController.extensionSeconds; i++) {
      ctrl.tickOneSecond();
    }
    expect(ctrl.state.phase, SessionPhase.timeOutChoice);
    expect(ctrl.state.nextExtensionCost, 60);
    ctrl.enterQuoteGuessPhase();
    expect(ctrl.state.phase, SessionPhase.quoteGuess);
  });

  test('2nd time extension unlocks unlimited time until all words are found',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _TestDictRepo();
    final lvlRepo = _TestLevelRepo();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(lvlRepo),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    final session = const SessionBoardGenerator().generate(
      pack: _TestLevelRepo.pack,
      bookQuotes: lvlRepo.levels,
      completedQuoteIds: const {},
      quoteCount: 3,
      seed: 654,
    );

    final ctrl = SessionController(
      parentRef: container.read(Provider((ref) => ref)),
      session: session,
      dictionary: dict,
      enableTicker: false,
    );
    addTearDown(ctrl.dispose);

    // 1st timeout & extension (35 coins)
    final initialSec = ctrl.state.remainingSeconds;
    for (var i = 0; i < initialSec; i++) {
      ctrl.tickOneSecond();
    }
    expect(await ctrl.buyTimeExtension(), isTrue);
    expect(ctrl.state.isUnlimitedTime, isFalse);

    // 2nd timeout & extension (60 coins) -> unlimited time
    for (var i = 0; i < SessionController.extensionSeconds; i++) {
      ctrl.tickOneSecond();
    }
    expect(ctrl.state.phase, SessionPhase.timeOutChoice);
    expect(ctrl.state.nextExtensionGrantsUnlimited, isTrue);
    expect(await ctrl.buyTimeExtension(), isTrue);
    expect(ctrl.state.isUnlimitedTime, isTrue);
    expect(ctrl.state.timeExtensionsUsed, 2);

    // 200 ticks never expire unlimited session
    for (var i = 0; i < 200; i++) {
      ctrl.tickOneSecond();
    }
    expect(ctrl.state.phase, SessionPhase.wordHunt);

    // Finding all target words still advances to QuoteGuess
    for (final w in List.of(ctrl.state.session.boardLevel.words)) {
      ctrl.updateActivePath(w.cells);
      ctrl.commitPath();
    }
    expect(ctrl.state.phase, SessionPhase.quoteGuess);
  });
}
