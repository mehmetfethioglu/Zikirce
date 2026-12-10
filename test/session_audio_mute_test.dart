import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/core/widgets/session_audio_controls.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/features/daily_challenge/domain/challenge_invite.dart';
import 'package:lugat/features/daily_challenge/presentation/screens/daily_challenge_screen.dart';
import 'package:lugat/features/daily_challenge/state/daily_challenge_controller.dart';
import 'package:lugat/features/daily_quote/presentation/screens/daily_single_quote_screen.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/session/presentation/screens/session_screen.dart';
import 'package:lugat/features/session/presentation/widgets/hunt_hud_widgets.dart';
import 'package:lugat/features/session/presentation/widgets/quote_guess_stage_view.dart';
import 'package:lugat/features/session/state/session_controller.dart';
import 'package:lugat/features/session/state/session_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingSoundService implements SoundService {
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

class _HangingVoiceService implements VoiceNarrationService {
  int stopCount = 0;
  final List<(String, VoiceClipKind)> played = [];
  Completer<void>? activeCompleter;

  @override
  Future<void> prefetchWords(Iterable<String> wordKeys) async {}

  @override
  Future<void> playClip(
    String wordKey,
    VoiceClipKind kind, {
    bool waitComplete = false,
  }) async {
    played.add((wordKey, kind));
    if (waitComplete) {
      activeCompleter = Completer<void>();
      await activeCompleter!.future;
    }
  }

  @override
  Future<void> playSequence(
    List<(String wordKey, VoiceClipKind kind)> clips, {
    Duration gap = const Duration(milliseconds: 350),
  }) async {
    for (final (wordKey, kind) in clips) {
      played.add((wordKey, kind));
    }
    if (clips.isNotEmpty) {
      activeCompleter = Completer<void>();
      await activeCompleter!.future;
    }
  }

  @override
  Future<void> stop() async {
    stopCount += 1;
    if (activeCompleter != null && !activeCompleter!.isCompleted) {
      activeCompleter!.complete();
    }
  }

  @override
  Future<void> clearCache() async {}

  @override
  void dispose() {}
}

class _MuteFakeDictRepo implements DictionaryRepository {
  _MuteFakeDictRepo() {
    for (final letter in kDailyChallengeLetters) {
      for (var i = 1; i <= 4; i++) {
        _entries.add(
          DictionaryEntry(
            key: '${letter}KELIME$i',
            display: '${letter}kelime$i',
            clue: 'Kısa anlam $i',
            meaning: 'Uzun anlam $i',
            tier: 1,
            normalizedClue: 'KISA ANLAM $i',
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

class _MuteFakeLevelRepo implements LevelRepository {
  static const _pack = QuotePack(
    id: 'rn_sozler',
    title: 'Sözler',
    subtitle: 'Test',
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
      author: 'Bediüzzaman Said Nursî',
      source: 'Birinci Söz',
      template: '{0} ve {1} güzeldir.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'AKELİME1',
          display: 'Akelime1',
          surface: 'Akelime1',
          clue: 'Test kelime 1',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'BKELİME1',
          display: 'Bkelime1',
          surface: 'Bkelime1',
          clue: 'Test kelime 2',
          row: 1,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 2,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'İkinci Söz',
      template: '{0} içinde {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'CKELİME1',
          display: 'Ckelime1',
          surface: 'Ckelime1',
          clue: 'Test kelime 3',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'DKELİME1',
          display: 'Dkelime1',
          surface: 'Dkelime1',
          clue: 'Test kelime 4',
          row: 0,
          col: 0,
        ),
      ],
    ),
  ];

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
  List<PuzzleLevel> levelsInPack(String packId) => _quotes;
  @override
  List<PuzzleLevel> get levels => _quotes;
  @override
  PuzzleLevel getLevel(int id) =>
      _quotes.firstWhere((q) => q.id == id, orElse: () => _quotes.first);
  @override
  PuzzleLevel getDailyLevel(DateTime date) => _quotes.first;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ProgressController.toggleMuteAll mutes all audio and restores prior toggles',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MuteFakeLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_MuteFakeDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);

    final ctrl = container.read(progressControllerProvider.notifier);
    await ctrl.init();

    // Turn music off individually first; sound remains on.
    await ctrl.setMusicEnabled(false);
    expect(ctrl.isAudioMuted, isFalse);

    // Mute all -> both sound and music become false.
    await ctrl.toggleMuteAll();
    var p = container.read(progressControllerProvider).progress;
    expect(p.soundEnabled, isFalse);
    expect(p.musicEnabled, isFalse);
    expect(ctrl.isAudioMuted, isTrue);

    // Unmute -> restores sound: true while keeping prior music: false!
    await ctrl.toggleMuteAll();
    p = container.read(progressControllerProvider).progress;
    expect(p.soundEnabled, isTrue);
    expect(p.musicEnabled, isFalse);
    expect(ctrl.isAudioMuted, isFalse);
  });

  test('SessionController cuts BGM and stops voice immediately when muted mid-session',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sound = _RecordingSoundService();
    final voice = _HangingVoiceService();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MuteFakeLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_MuteFakeDictRepo()),
        soundServiceProvider.overrideWithValue(sound),
        voiceNarrationServiceProvider.overrideWithValue(voice),
        monetizationServiceProvider
            .overrideWithValue(const NoopCuhelaMonetizationService()),
      ],
    );
    addTearDown(container.dispose);
    final progressCtrl = container.read(progressControllerProvider.notifier);
    await progressCtrl.init();

    const args = SessionLaunchArgs(
      packId: 'rn_sozler',
      quoteCount: 2,
      seed: 42,
    );
    container.listen(sessionControllerProvider(args), (_, _) {});
    container.read(sessionControllerProvider(args));
    expect(sound.bgmMoods.last, BgmMood.calm);

    final stopsBefore = voice.stopCount;
    await progressCtrl.toggleMuteAll();
    expect(sound.bgmMoods.last, BgmMood.none);
    expect(voice.stopCount, greaterThan(stopsBefore));

    await progressCtrl.toggleMuteAll();
    expect(sound.bgmMoods.last, BgmMood.calm);
  });

  test(
      'DailyChallengeController cuts BGM, stops voice & clears isNarratingClue on mute',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sound = _RecordingSoundService();
    final voice = _HangingVoiceService();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MuteFakeLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_MuteFakeDictRepo()),
        soundServiceProvider.overrideWithValue(sound),
        voiceNarrationServiceProvider.overrideWithValue(voice),
        monetizationServiceProvider
            .overrideWithValue(const NoopCuhelaMonetizationService()),
      ],
    );
    addTearDown(container.dispose);
    final progressCtrl = container.read(progressControllerProvider.notifier);
    await progressCtrl.init();

    const args = DailyChallengeLaunchArgs();
    container.listen(dailyChallengeControllerProvider(args), (_, _) {});
    final challenge = container.read(dailyChallengeControllerProvider(args));
    expect(challenge.isNarratingClue, isTrue);
    expect(sound.bgmMoods.last, BgmMood.tension);

    final stopsBefore = voice.stopCount;
    await progressCtrl.toggleMuteAll();

    final updated = container.read(dailyChallengeControllerProvider(args));
    expect(sound.bgmMoods.last, BgmMood.none);
    expect(voice.stopCount, greaterThan(stopsBefore));
    expect(updated.isNarratingClue, isFalse);
  });

  testWidgets(
      'SessionAudioButton renders without overflow at 360px across sessions, toggles mute & opens audio sheet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final overrides = [
      sharedPreferencesProvider.overrideWithValue(prefs),
      levelRepositoryProvider.overrideWithValue(_MuteFakeLevelRepo()),
      dictionaryRepositoryProvider.overrideWithValue(_MuteFakeDictRepo()),
      soundServiceProvider.overrideWithValue(const NoopSoundService()),
      voiceNarrationServiceProvider
          .overrideWithValue(const NoopVoiceNarrationService()),
      monetizationServiceProvider
          .overrideWithValue(const NoopCuhelaMonetizationService()),
    ];

    // 1. SessionScreen (WordHuntStageView + HuntHudBar -> QuoteGuessStageView)
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SessionScreen(packId: 'rn_sozler', quoteCount: 2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(HuntHudBar), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsWidgets);

    // Tap HuntHudBar mute button -> switches to volume_off_rounded
    await tester.tap(find.byType(SessionAudioButton));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SessionAudioButton),
        matching: find.byIcon(Icons.volume_off_rounded),
      ),
      findsOneWidget,
    );

    // Long-press opens fine-grained audio sheet
    await tester.longPress(find.byType(SessionAudioButton));
    await tester.pumpAndSettle();
    expect(find.text('Oturum Ses Ayarları'), findsOneWidget);
    expect(find.text('Fon Müziği'), findsOneWidget);
    expect(find.text('Ses Efektleri'), findsOneWidget);
    expect(find.text('Sesli Anlatım'), findsOneWidget);

    // Close sheet & tap Sesleri Aç via SessionAudioButton -> back to unmuted
    Navigator.of(tester.element(find.text('Oturum Ses Ayarları'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SessionAudioButton));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SessionAudioButton),
        matching: find.byIcon(Icons.volume_up_rounded),
      ),
      findsOneWidget,
    );

    // Transition to QuoteGuessStageView & check overflow + mute button
    await tester.tap(find.text('2 Vecizeyi Aç'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(QuoteGuessStageView), findsOneWidget);
    expect(find.byType(SessionAudioButton), findsOneWidget);

    // 2. DailyChallengeScreen at 360x640
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DailyChallengeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SessionAudioButton), findsOneWidget);

    // 3. DailySingleQuoteScreen at 360x640
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DailySingleQuoteScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SessionAudioButton), findsOneWidget);
  });
}
