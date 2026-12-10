import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/services/daily_challenge_generator.dart';
import 'package:lugat/features/daily_challenge/data/daily_session_ledger.dart';
import 'package:lugat/features/daily_challenge/state/daily_challenge_controller.dart';
import 'package:lugat/features/daily_challenge/state/daily_challenge_state.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FullAlphabetFakeDict implements DictionaryRepository {
  _FullAlphabetFakeDict() {
    for (final letter in kDailyChallengeLetters) {
      for (var i = 1; i <= 5; i++) {
        final key = '${letter}KELİME$i';
        _all.add(
          DictionaryEntry(
            key: key,
            display: '${letter}kelime$i',
            clue: 'Tanım numara $i için açıklayıcı ipucu metni',
            meaning: 'Detaylı anlam $i',
            tier: 1,
            normalizedClue: 'TANIM NUMARA $i İÇİN AÇIKLAYICI İPUCU METNİ',
          ),
        );
      }
    }
  }

  final List<DictionaryEntry> _all = [];

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) {
    final norm = TurkishText.normalize(normalizedLetter);
    if (norm.isEmpty) return const [];
    return _all.where((e) => e.key.startsWith(norm[0])).toList();
  }

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => _all.take(limit).toList();

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      _all.where((e) => e.key != excludeKey).take(count).toList();

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    for (final e in _all) {
      if (e.key == normalizedKey) return e;
    }
    return null;
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => _all;

  @override
  int get totalCount => _all.length;
}

class _MinimalLevelRepo implements LevelRepository {
  static const _pack = QuotePack(
    id: 'rn_sozler',
    title: 'Sözler',
    subtitle: 'Test',
    authorGroup: 'Bediüzzaman Said Nursî',
    price: 0,
    iconName: 'auto_stories',
    accentHex: '#2A6B5C',
  );

  final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Birinci Söz',
      template: '{0} söz.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'AKELİME1',
          display: 'Akelime1',
          surface: 'Akelime1',
          clue: 'İpucu',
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
  List<PuzzleLevel> levelsInPack(String packId) => _levels;

  @override
  QuotePack? packById(String id) => _pack;

  @override
  List<QuotePack> get packs => const [_pack];
}

class _SpySoundService implements SoundService {
  final List<GameSound> playedSounds = [];
  final List<BgmMood> bgmMoods = [];

  @override
  Future<void> play(GameSound sound) async {
    playedSounds.add(sound);
  }

  @override
  Future<void> playTileNote(int stepIndex) async {}

  @override
  Future<void> setBgmMood(BgmMood mood) async {
    bgmMoods.add(mood);
  }

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<void> resumeBgm() async {}

  @override
  void dispose() {}
}

class _BlockingVoiceService implements VoiceNarrationService {
  Completer<void>? pendingMeaning;
  final List<(String, VoiceClipKind, bool)> played = [];

  @override
  Future<void> prefetchWords(Iterable<String> wordKeys) async {}

  @override
  Future<void> playClip(
    String wordKey,
    VoiceClipKind kind, {
    bool waitComplete = false,
  }) async {
    played.add((wordKey, kind, waitComplete));
    if (waitComplete) {
      pendingMeaning = Completer<void>();
      await pendingMeaning!.future;
    }
  }

  @override
  Future<void> playSequence(
    List<(String wordKey, VoiceClipKind kind)> clips, {
    Duration gap = const Duration(milliseconds: 350),
  }) async {
    for (final (wordKey, kind) in clips) {
      played.add((wordKey, kind, true));
    }
    if (clips.isNotEmpty) {
      pendingMeaning = Completer<void>();
      await pendingMeaning!.future;
    }
  }

  @override
  Future<void> stop() async {
    final p = pendingMeaning;
    if (p != null && !p.isCompleted) p.complete();
  }

  @override
  Future<void> clearCache() async {}

  @override
  void dispose() {}
}

void main() {
  test('DailyChallengeGenerator generates exact 27-letter deterministic challenge', () {
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();
    final date = DateTime(2026, 11, 29);

    final q1 = gen.generateForDate(date, dict);
    final q2 = gen.generateForDate(date, dict);
    expect(q1.length, 27);

    for (var i = 0; i < 27; i++) {
      expect(q1[i].letter, kDailyChallengeLetters[i]);
      expect(q1[i].target.key, q2[i].target.key);
      expect(q1[i].options.length, 4);
      expect(
        q1[i].options.every((o) => o.key.startsWith(q1[i].letter)),
        isTrue,
      );
      expect(
        q1[i].options.any((o) => o.key == q1[i].target.key),
        isTrue,
      );
    }
  });

  test('DailyChallengeController handles pass -> lap 2 return -> completion & streak',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();
    final questions = gen.generateForDate(DateTime(2026, 11, 29), dict);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MinimalLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    final spySound = _SpySoundService();
    final ctrl = DailyChallengeController(
      parentRef: container.read(Provider((ref) => ref)),
      dateKey: '2026-11-29',
      questions: questions,
      alreadyCompletedToday: false,
      soundService: spySound,
      enableTimers: false,
    );
    addTearDown(ctrl.dispose);

    expect(spySound.bgmMoods.first, BgmMood.tension);

    // Pass first question ('A'), answer rest cleanly
    ctrl.passQuestion();
    expect(ctrl.state.statuses[0], LetterNodeStatus.passed);
    expect(ctrl.state.activeIndex, 1);

    for (var i = 1; i < 27; i++) {
      final q = ctrl.state.activeQuestion;
      if (i == 1) {
        // Pick a wrong option for Q2 ('B')
        final wrong = q.options.firstWhere((o) => o.key != q.target.key);
        ctrl.selectOption(wrong);
      } else {
        ctrl.selectOption(q.target);
      }
    }

    // Should wrap to Lap 2 at index 0 ('A') and escalate BGM to urgent
    expect(ctrl.state.lap, 2);
    expect(ctrl.state.activeIndex, 0);
    expect(ctrl.state.isFinished, isFalse);
    expect(spySound.bgmMoods, contains(BgmMood.urgent));

    // Answer passed 'A' correctly
    ctrl.selectOption(ctrl.state.activeQuestion.target);
    expect(ctrl.state.isFinished, isTrue);
    expect(ctrl.state.correctCount, 26);
    expect(ctrl.state.wrongCount, 1);
    expect(spySound.playedSounds, contains(GameSound.victory));
    expect(spySound.bgmMoods.last, BgmMood.none);

    final progress = container.read(progressControllerProvider).progress;
    expect(progress.completedDailyDates, contains('2026-11-29'));
    expect(progress.dailyChallengeScores['2026-11-29'], 26);
    expect(progress.streakDays, 1);
  });

  test('DailyChallengeController pauses countdown while clue narration plays', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();
    final questions = gen.generateForDate(DateTime(2026, 11, 29), dict);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MinimalLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    final voice = _BlockingVoiceService();
    final ctrl = DailyChallengeController(
      parentRef: container.read(Provider((ref) => ref)),
      dateKey: '2026-11-29',
      questions: questions,
      alreadyCompletedToday: false,
      soundService: const NoopSoundService(),
      voiceService: voice,
      enableTimers: true,
    );
    addTearDown(ctrl.dispose);

    expect(ctrl.state.isNarratingClue, isTrue);
    expect(voice.played.length, 2);
    expect(voice.played[0].$2, VoiceClipKind.meaning);
    expect(voice.played[1].$2, VoiceClipKind.initialLetter);
    expect(voice.played[0].$3, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 280));
    expect(ctrl.state.remainingSeconds, DailyChallengeController.lapOneSeconds);

    voice.pendingMeaning!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.state.isNarratingClue, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 260));
    expect(ctrl.state.remainingSeconds, lessThan(DailyChallengeController.lapOneSeconds));
  });

  test('DailyChallengeGenerator produces fresh non-overlapping word sets across same-day sessions',
      () {
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();
    final date = DateTime(2026, 12, 3);

    final run0 = gen.generateForDate(date, dict, sessionIndex: 0);
    final seen0 = run0.map((q) => q.target.key).toSet();
    final run1 = gen.generateForDate(
      date,
      dict,
      sessionIndex: 1,
      excludeKeys: seen0,
    );

    expect(run1.length, 27);
    for (var i = 0; i < 27; i++) {
      expect(run1[i].target.key, isNot(equals(run0[i].target.key)));
    }
  });

  test('DailySessionLedger & scoring reward completion without mistake phobia and accumulate todayPoints',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ledger = DailySessionLedger(prefs);
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();

    // Zero correct answers still earns encouraging completion + participation points
    final zeroCorrectPoints = DailyChallengeScoring.finalPoints(
      correctCount: 0,
      totalQuestions: 27,
      bestCombo: 0,
    );
    expect(zeroCorrectPoints, greaterThanOrEqualTo(81));

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MinimalLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    const dateKey = '2026-12-03';
    final q1 = gen.generateForDate(DateTime(2026, 12, 3), dict, sessionIndex: 0);
    final ctrl1 = DailyChallengeController(
      parentRef: container.read(Provider((ref) => ref)),
      dateKey: dateKey,
      questions: q1,
      alreadyCompletedToday: false,
      sessionNumber: 1,
      ledger: ledger,
      enableTimers: false,
    );
    addTearDown(ctrl1.dispose);
    for (var i = 0; i < 27; i++) {
      ctrl1.selectOption(ctrl1.state.activeQuestion.target);
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl1.state.isFinished, isTrue);
    expect(ctrl1.state.sessionNumber, 1);
    expect(ctrl1.state.earnedPoints, greaterThan(300));
    expect(ctrl1.state.todayTotalPoints, ctrl1.state.earnedPoints);
    expect(ledger.sessionsCompletedToday(dateKey), 1);

    final firstPts = ctrl1.state.earnedPoints;
    final seen1 = ledger.seenWordKeysToday(dateKey);
    expect(seen1.length, 27);

    final q2 = gen.generateForDate(
      DateTime(2026, 12, 3),
      dict,
      sessionIndex: 1,
      excludeKeys: seen1,
    );
    final ctrl2 = DailyChallengeController(
      parentRef: container.read(Provider((ref) => ref)),
      dateKey: dateKey,
      questions: q2,
      alreadyCompletedToday: true,
      sessionNumber: 2,
      ledger: ledger,
      enableTimers: false,
    );
    addTearDown(ctrl2.dispose);
    for (var i = 0; i < 27; i++) {
      final wrong = ctrl2.state.activeQuestion.options.firstWhere(
        (o) => o.key != ctrl2.state.activeQuestion.target.key,
      );
      ctrl2.selectOption(wrong);
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl2.state.isFinished, isTrue);
    expect(ctrl2.state.sessionNumber, 2);
    expect(ctrl2.state.earnedPoints, zeroCorrectPoints);
    expect(ctrl2.state.todayTotalPoints, firstPts + zeroCorrectPoints);
    expect(ledger.sessionsCompletedToday(dateKey), 2);
    expect(ledger.totalPoints(), firstPts + zeroCorrectPoints);
  });

  test('DailyChallengeGenerator with preferredKeys selects narrated corpus targets for all 27 letters',
      () {
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();
    final preferred = <String>{
      for (final letter in kDailyChallengeLetters) '${letter}KELİME4',
    };

    final qs = gen.generateForDate(
      DateTime(2026, 12, 3),
      dict,
      preferredKeys: preferred,
    );
    expect(qs.length, 27);
    for (var i = 0; i < 27; i++) {
      expect(qs[i].target.key, '${kDailyChallengeLetters[i]}KELİME4');
    }
  });

  test('DailyChallengeController waits for word narration completion on correct answer before advancing',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dict = _FullAlphabetFakeDict();
    const gen = DailyChallengeGenerator();
    final questions = gen.generateForDate(DateTime(2026, 12, 3), dict);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MinimalLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(dict),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    final voice = _BlockingVoiceService();
    final ctrl = DailyChallengeController(
      parentRef: container.read(Provider((ref) => ref)),
      dateKey: '2026-12-03',
      questions: questions,
      alreadyCompletedToday: false,
      soundService: const NoopSoundService(),
      voiceService: voice,
      enableTimers: true,
    );
    addTearDown(ctrl.dispose);

    voice.pendingMeaning!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.state.activeIndex, 0);

    ctrl.selectOption(ctrl.state.activeQuestion.target);
    expect(voice.played.last.$2, VoiceClipKind.word);
    expect(voice.played.last.$3, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 950));
    // Must still wait on word narration before advancing to index 1
    expect(ctrl.state.activeIndex, 0);

    voice.pendingMeaning!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.state.activeIndex, 1);
  });
}
