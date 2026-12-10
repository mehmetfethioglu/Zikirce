import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lugat/core/config/cloud_config.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/turkish_letter_audio.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/session/state/session_controller.dart';
import 'package:lugat/features/session/state/session_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeVoiceNarrationService implements VoiceNarrationService {
  final List<List<String>> prefetchedBatches = [];
  final List<(String, VoiceClipKind)> playedClips = [];
  final List<List<(String, VoiceClipKind)>> playedSequences = [];
  int stopCount = 0;

  @override
  Future<void> prefetchWords(Iterable<String> wordKeys) async {
    prefetchedBatches.add(wordKeys.toList());
  }

  @override
  Future<void> playClip(
    String wordKey,
    VoiceClipKind kind, {
    bool waitComplete = false,
  }) async {
    playedClips.add((wordKey, kind));
  }

  @override
  Future<void> playSequence(
    List<(String wordKey, VoiceClipKind kind)> clips, {
    Duration gap = const Duration(milliseconds: 350),
  }) async {
    playedSequences.add(List.of(clips));
  }

  @override
  Future<void> stop() async {
    stopCount += 1;
  }

  @override
  Future<void> clearCache() async {}

  @override
  void dispose() {}
}

class _TestDictRepo implements DictionaryRepository {
  final _entries = const [
    DictionaryEntry(
      key: 'MÜBAREK',
      display: 'Mübarek',
      clue: 'Kutlu ve hayırlı',
      meaning: 'Bereketli, kutlu',
      tier: 1,
      normalizedClue: 'KUTLU VE HAYIRLI',
    ),
    DictionaryEntry(
      key: 'BEREKET',
      display: 'Bereket',
      clue: 'Bolluk',
      meaning: 'Hayırlı bolluk',
      tier: 1,
      normalizedClue: 'BOLLUK',
    ),
    DictionaryEntry(
      key: 'HİKMET',
      display: 'Hikmet',
      clue: 'Bilgelik',
      meaning: 'Faydalı ilim',
      tier: 1,
      normalizedClue: 'BİLGELİK',
    ),
    DictionaryEntry(
      key: 'RAHMET',
      display: 'Rahmet',
      clue: 'Merhamet',
      meaning: 'Acıma ve ihsan',
      tier: 1,
      normalizedClue: 'MERHAMET',
    ),
    DictionaryEntry(
      key: 'KUDRET',
      display: 'Kudret',
      clue: 'Güç',
      meaning: 'Sınırsız iktidar',
      tier: 1,
      normalizedClue: 'GÜÇ',
    ),
    DictionaryEntry(
      key: 'HAKİKAT',
      display: 'Hakikat',
      clue: 'Gerçek',
      meaning: 'Doğruluk, öz',
      tier: 1,
      normalizedClue: 'GERÇEK',
    ),
  ];

  @override
  Future<void> ensureLoaded() async {}
  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) => const [];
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
      source: 'Birinci Söz',
      template: '{0} büyük bir {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(index: 0, word: 'MÜBAREK', display: 'Mübarek', clue: 'Kutlu', row: 0, col: 0),
        PlacedWord(index: 1, word: 'BEREKET', display: 'Bereket', clue: 'Bolluk', row: 0, col: 0),
      ],
    ),
    PuzzleLevel(
      id: 2,
      packId: 'rn_sozler',
      tier: 1,
      source: 'İkinci Söz',
      template: '{0} ve {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(index: 0, word: 'HİKMET', display: 'Hikmet', clue: 'Bilgelik', row: 0, col: 0),
        PlacedWord(index: 1, word: 'RAHMET', display: 'Rahmet', clue: 'Merhamet', row: 0, col: 0),
      ],
    ),
    PuzzleLevel(
      id: 3,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Üçüncü Söz',
      template: '{0} içinde {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(index: 0, word: 'KUDRET', display: 'Kudret', clue: 'Güç', row: 0, col: 0),
        PlacedWord(index: 1, word: 'HAKİKAT', display: 'Hakikat', clue: 'Gerçek', row: 0, col: 0),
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
  List<QuotePack> get packs => const [pack];
  @override
  QuotePack? packById(String packId) => packId == pack.id ? pack : null;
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

  test('computeCuhelaAudioId matches Python corpus audio_id vectors', () {
    expect(computeCuhelaAudioId('ABES'), 'abes_c5574e71');
    expect(computeCuhelaAudioId('ZÜLCELAL'), 'zulcelal_41fbbf0e');
    expect(computeCuhelaAudioId('TELAKKİ'), 'telakki_85370963');
    expect(computeCuhelaAudioId('RAHİMANE'), 'rahimane_fc1bc2e4');
    expect(computeCuhelaAudioId('ŞİŞE'), 'sise_ad98a97d');
  });

  test('resolveTurkishInitialLetterAsset maps all 29 Turkish letters and circumflex forms', () {
    const cases = {
      'ADALET': 'a',
      'ÂLİM': 'a',
      'BEREKET': 'b',
      'CEMAL': 'c',
      'ÇARE': 'ch',
      'DELİL': 'd',
      'ELİM': 'e',
      'FİKR': 'f',
      'GAYE': 'g',
      'ĞAYR': 'gh',
      'HİKMET': 'h',
      'ISLAH': 'ih',
      'İLM': 'i',
      'ilmi': 'i',
      'ÎMAN': 'i',
      'JALE': 'j',
      'KUDRET': 'k',
      'LÜTF': 'l',
      'MÜBAREK': 'm',
      'NİMET': 'n',
      'ORUÇ': 'o',
      'ÖZ': 'oe',
      'PERVER': 'p',
      'RAHMET': 'r',
      'SEVGİ': 's',
      'ŞÜKÜR': 'sh',
      'TEVEKKÜL': 't',
      'UMUM': 'u',
      'ÛLU': 'u',
      'ÜMİT': 'ue',
      'VAKİT': 'v',
      'YAKİN': 'y',
      'ZÜLCELAL': 'z',
      '  \'ZÜLCELAL': 'z',
    };
    for (final entry in cases.entries) {
      expect(
        resolveTurkishInitialLetterAsset(entry.key),
        'audio/letters/${entry.value}.m4a',
        reason: 'Failed mapping for ${entry.key}',
      );
    }
    expect(resolveTurkishInitialLetterAsset('123'), isNull);
  });

  test('CloudVoiceNarrationService caches clips, deduplicates 404, serves bundled letters offline, and sequences', () async {
    final tmpDir = await Directory.systemTemp.createTemp('cuhela_voice_test_');
    addTearDown(() async {
      if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
    });

    final requests = <String>[];
    final client = MockClient((req) async {
      requests.add('${req.url.path}?${req.url.query}');
      if (req.url.path.contains('missing_')) {
        return http.Response('Not Found', 404);
      }
      return http.Response.bytes([1, 2, 3, 4, 5], 200);
    });

    final played = <(Object, bool)>[];
    final service = CloudVoiceNarrationService(
      httpClient: client,
      cloudConfig: const CloudConfig(apiBaseUrl: 'https://cuhela-api.example'),
      cacheDirResolver: () async => tmpDir,
      customPlayer: (Source src, {required bool waitComplete}) async {
        if (src is DeviceFileSource) {
          played.add((src.path, waitComplete));
        } else if (src is AssetSource) {
          played.add(('asset:${src.path}', waitComplete));
        }
      },
    );
    addTearDown(service.dispose);

    await service.playClip('ABES', VoiceClipKind.meaning);
    await service.playClip('ABES', VoiceClipKind.meaning);
    expect(requests, ['/v1/content/audio/m/abes_c5574e71.m4a?$voiceAudioUrlVersionQuery']);
    expect(played.length, 2);

    final hitsBeforeLetter = requests.length;
    await service.playClip('ZÜLCELAL', VoiceClipKind.initialLetter);
    expect(requests.length, hitsBeforeLetter);
    expect(played.last, ('asset:audio/letters/z.m4a', false));

    await service.playClip('MISSING_WORD', VoiceClipKind.word);
    await service.playClip('MISSING_WORD', VoiceClipKind.word);
    final missingHits = requests.where((p) => p.contains('missing_word')).length;
    expect(missingHits, 1);

    await service.playSequence(
      [
        ('ABES', VoiceClipKind.meaning),
        ('ABES', VoiceClipKind.initialLetter),
      ],
      gap: Duration.zero,
    );
    expect(played.length, 5);
    expect((played[3].$1 as String).endsWith('abes_c5574e71.m4a'), isTrue);
    expect(played[3].$2, isTrue);
    expect(played[4], ('asset:audio/letters/a.m4a', true));
  });

  test('PlayerProgress persists voiceNarrationEnabled with true default', () {
    final initial = PlayerProgress.initial();
    expect(initial.voiceNarrationEnabled, isTrue);

    final decodedLegacy = PlayerProgress.fromJson(const {});
    expect(decodedLegacy.voiceNarrationEnabled, isTrue);

    final disabled = initial.copyWith(voiceNarrationEnabled: false);
    final roundTrip = PlayerProgress.fromJson(
      jsonDecode(jsonEncode(disabled.toJson())) as Map<String, dynamic>,
    );
    expect(roundTrip.voiceNarrationEnabled, isFalse);
  });

  test('SessionController narrates spotlight meaning, found word sequence, Phase 2, pause and toggle', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final voice = _FakeVoiceNarrationService();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_TestLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
        voiceNarrationServiceProvider.overrideWithValue(voice),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();

    const args = SessionLaunchArgs(
      packId: 'rn_sozler',
      quoteCount: 3,
      seed: 42,
    );
    container.listen(sessionControllerProvider(args), (_, _) {});
    final controller = container.read(sessionControllerProvider(args).notifier);
    final st0 = container.read(sessionControllerProvider(args));
    expect(voice.prefetchedBatches.single.length, st0.session.boardLevel.words.length);
    expect(
      voice.playedSequences.first,
      [(st0.spotlightWordKey!, VoiceClipKind.meaning), (st0.spotlightWordKey!, VoiceClipKind.initialLetter)],
    );

    controller.cycleSpotlightWord(1);
    final st1 = container.read(sessionControllerProvider(args));
    expect(
      voice.playedSequences.last,
      [(st1.spotlightWordKey!, VoiceClipKind.meaning), (st1.spotlightWordKey!, VoiceClipKind.initialLetter)],
    );

    final target = st1.session.boardLevel.words.first;
    controller.updateActivePath(target.cells);
    controller.commitPath();
    final st2 = container.read(sessionControllerProvider(args));
    expect(
      voice.playedSequences.last,
      [
        (target.word, VoiceClipKind.word),
        (st2.spotlightWordKey!, VoiceClipKind.meaning),
        (st2.spotlightWordKey!, VoiceClipKind.initialLetter),
      ],
    );

    controller.togglePause();
    expect(voice.stopCount, greaterThanOrEqualTo(1));
    controller.togglePause();

    controller.finishWordHuntEarly();
    controller.toggleCluePeek();
    final blank = container.read(sessionControllerProvider(args)).currentBlankQuestion!;
    expect(
      voice.playedSequences.last,
      [(blank.wordKey, VoiceClipKind.meaning), (blank.wordKey, VoiceClipKind.initialLetter)],
    );
    controller.submitBlankGuess(blank.wordKey);
    expect(voice.playedClips.last, (blank.wordKey, VoiceClipKind.word));

    await container
        .read(progressControllerProvider.notifier)
        .setVoiceNarrationEnabled(false);
    final prevSeqCount = voice.playedSequences.length;
    controller.cycleSpotlightWord(1);
    expect(voice.playedSequences.length, prevSeqCount);
  });

  test('CloudVoiceNarrationService cancels slow stale playClip when newer playClip starts', () async {
    final tmpDir = await Directory.systemTemp.createTemp('cuhela_voice_race_');
    addTearDown(() async {
      if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
    });

    final slowGate = Completer<void>();
    final slowId = computeCuhelaAudioId('SLOW');
    final client = MockClient((req) async {
      if (req.url.path.contains(slowId)) {
        await slowGate.future;
      }
      return http.Response.bytes([1, 2, 3, 4], 200);
    });

    final played = <String>[];
    final service = CloudVoiceNarrationService(
      httpClient: client,
      cloudConfig: const CloudConfig(apiBaseUrl: 'https://cuhela-api.example'),
      cacheDirResolver: () async => tmpDir,
      customPlayer: (Source src, {required bool waitComplete}) async {
        played.add((src as DeviceFileSource).path);
      },
    );
    addTearDown(service.dispose);

    final slowFuture = service.playClip('SLOW', VoiceClipKind.meaning);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await service.playClip('FAST', VoiceClipKind.meaning);
    slowGate.complete();
    await slowFuture;

    expect(played.length, 1);
    expect(played.single.contains('fast_'), isTrue);
  });
}
