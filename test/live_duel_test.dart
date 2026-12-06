import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/deep_link_service.dart';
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
import 'package:lugat/data/repositories/progress_repository.dart';
import 'package:lugat/data/services/duel_room_service.dart';
import 'package:lugat/features/daily_challenge/domain/duel_models.dart';
import 'package:lugat/features/daily_challenge/presentation/screens/daily_challenge_screen.dart';
import 'package:lugat/features/daily_challenge/presentation/screens/live_duel_screen.dart';
import 'package:lugat/features/daily_challenge/presentation/widgets/live_opponent_banner.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/navigation/deep_link_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDeepLinkService implements DeepLinkService {
  _FakeDeepLinkService({this.initialLink});

  final String? initialLink;
  final StreamController<String> _ctrl = StreamController<String>.broadcast();

  void emit(String link) => _ctrl.add(link);

  @override
  Future<String?> getInitialLink() async => initialLink;

  @override
  Stream<String> get links => _ctrl.stream;

  @override
  void dispose() {
    unawaited(_ctrl.close());
  }
}

class _FakeDuelRoomService implements DuelRoomService {
  final StreamController<DuelRoomSnapshot> _stream =
      StreamController<DuelRoomSnapshot>.broadcast();
  final List<Map<String, dynamic>> sentProgress = [];

  @override
  String get currentPlayerId => 'ch_host_01';

  late DuelRoomSnapshot initialRoom = const DuelRoomSnapshot(
    roomCode: 'K7M4P9',
    dateKey: '2026-12-05',
    seed: 987654,
    status: DuelRoomStatus.waiting,
    createdAtMs: 1000,
    serverNowMs: 1000,
    players: [
      DuelPlayerProgress(
        playerId: 'ch_host_01',
        publicId: 'pub_host',
        nickname: 'Zeynep',
        activeIndex: 0,
        letter: 'A',
        resolvedCount: 0,
        correctCount: 0,
        score: 0,
        isFinished: false,
      ),
    ],
  );

  void pushRoom(DuelRoomSnapshot next) {
    if (!_stream.isClosed) _stream.add(next);
  }

  void dispose() {
    unawaited(_stream.close());
  }

  @override
  Future<DuelRoomSnapshot> createRoom({required String nickname}) async =>
      initialRoom;

  @override
  Future<DuelRoomSnapshot> joinRoom(
    String roomCode, {
    required String nickname,
  }) async =>
      initialRoom;

  @override
  Future<DuelRoomSnapshot?> fetchRoomState(String roomCode) async => initialRoom;

  @override
  Future<DuelRoomSnapshot?> sendProgress({
    required String roomCode,
    required int activeIndex,
    required String letter,
    required int resolvedCount,
    required int correctCount,
    required int score,
    required bool isFinished,
  }) async {
    sentProgress.add({
      'roomCode': roomCode,
      'activeIndex': activeIndex,
      'letter': letter,
      'resolvedCount': resolvedCount,
      'correctCount': correctCount,
      'score': score,
      'isFinished': isFinished,
    });
    return null;
  }

  @override
  Stream<DuelRoomSnapshot> watchRoom(String roomCode) => _stream.stream;
}

class _DuelFakeDict implements DictionaryRepository {
  _DuelFakeDict() {
    for (final letter in kDailyChallengeLetters) {
      for (var i = 1; i <= 4; i++) {
        _entries.add(
          DictionaryEntry(
            key: '${letter}KELIME$i',
            display: '${letter}kelime$i',
            clue: 'Anlam $i',
            meaning: 'Detay $i',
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
  List<DictionaryEntry> getAll({int limit = 200}) => _entries;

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

class _DuelFakeLevelRepo implements LevelRepository {
  @override
  Future<void> ensureLoaded() async {}
  @override
  Future<void> reloadFromCache() async {}
  @override
  int get corpusVersion => 4;
  @override
  List<QuotePack> get packs => const [];
  @override
  QuotePack? packById(String id) => null;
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

  test('DuelRoomSnapshot.shareUrl uses branded portal & DuelRoomLink.tryParse parses all formats',
      () {
    final sample = _FakeDuelRoomService().initialRoom;
    expect(
      sample.shareUrl(),
      'https://mehmetfethioglu.github.io/cuhela/duello/?kod=K7M4P9',
    );
    expect(sample.shareUrl().contains('workers.dev'), isFalse);

    expect(
      DuelRoomLink.tryParse(
          'https://mehmetfethioglu.github.io/cuhela/duello/?kod=K7M4P9'),
      'K7M4P9',
    );
    expect(
      DuelRoomLink.tryParse(
          'https://mehmetfethioglu.github.io/cuhela/duello/?k=k7m4p9'),
      'K7M4P9',
    );
    expect(
      DuelRoomLink.tryParse('https://mehmetfethioglu.github.io/cuhela/duello/K7M4P9'),
      'K7M4P9',
    );
    expect(
      DuelRoomLink.tryParse('https://cuhela-api.kilerce.workers.dev/d/K7M4P9'),
      'K7M4P9',
    );
    expect(DuelRoomLink.tryParse('cuhela://duel/k7m4p9'), 'K7M4P9');
    expect(DuelRoomLink.tryParse('DUEL-k7m4p9'), 'K7M4P9');
    expect(DuelRoomLink.tryParse('k7m4p9'), 'K7M4P9');

    expect(
      DuelRoomLink.tryParse(
          'https://mehmetfethioglu.github.io/cuhela/duello/?davet=20261205-0'),
      isNull,
    );
    expect(DuelRoomLink.tryParse('cuhela://challenge/20261205-0'), isNull);
    expect(DuelRoomLink.tryParse('CUHELA-20261205-0'), isNull);
    expect(DuelRoomLink.tryParse(''), isNull);
  });

  testWidgets('DeepLinkGate opens LiveDuelScreen directly from branded duello link',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await SharedPreferencesProgressRepository(prefs).saveProgress(
      PlayerProgress.initial().copyWith(hasSeenOnboarding: true),
    );
    final deepLinks = _FakeDeepLinkService(
      initialLink: 'https://mehmetfethioglu.github.io/cuhela/duello/?kod=K7M4P9',
    );
    final duelService = _FakeDuelRoomService();
    addTearDown(() {
      deepLinks.dispose();
      duelService.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dictionaryRepositoryProvider.overrideWithValue(_DuelFakeDict()),
          levelRepositoryProvider.overrideWithValue(_DuelFakeLevelRepo()),
          deepLinkServiceProvider.overrideWithValue(deepLinks),
          duelRoomServiceProvider.overrideWithValue(duelService),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
          voiceNarrationServiceProvider
              .overrideWithValue(const NoopVoiceNarrationService()),
          monetizationServiceProvider
              .overrideWithValue(const NoopCuhelaMonetizationService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DeepLinkGate(child: Scaffold(body: Text('Lobi'))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LiveDuelScreen), findsOneWidget);
    expect(find.text('K7M4P9'), findsOneWidget);
  });

  testWidgets(
      'LiveDuelScreen runs synchronized countdown, displays opponent live letter HUD & streams progress',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final duelService = _FakeDuelRoomService();
    addTearDown(duelService.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dictionaryRepositoryProvider.overrideWithValue(_DuelFakeDict()),
          levelRepositoryProvider.overrideWithValue(_DuelFakeLevelRepo()),
          duelRoomServiceProvider.overrideWithValue(duelService),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
          voiceNarrationServiceProvider
              .overrideWithValue(const NoopVoiceNarrationService()),
          monetizationServiceProvider
              .overrideWithValue(const NoopCuhelaMonetizationService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LiveDuelScreen.host(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Rakip Bekleniyor...'), findsOneWidget);
    expect(find.text('K7M4P9'), findsOneWidget);
    expect(find.text('Düello Linkini Paylaş'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Opponent joins -> synchronized countdown screen appears
    duelService.pushRoom(
      const DuelRoomSnapshot(
        roomCode: 'K7M4P9',
        dateKey: '2026-12-05',
        seed: 987654,
        status: DuelRoomStatus.countdown,
        createdAtMs: 1000,
        startsAtMs: 3200,
        serverNowMs: 1200,
        players: [
          DuelPlayerProgress(
            playerId: 'ch_host_01',
            publicId: 'pub_host',
            nickname: 'Zeynep',
            activeIndex: 0,
            letter: 'A',
            resolvedCount: 0,
            correctCount: 0,
            score: 0,
            isFinished: false,
          ),
          DuelPlayerProgress(
            playerId: 'ch_guest_02',
            publicId: 'pub_guest',
            nickname: 'Ahmet',
            activeIndex: 0,
            letter: 'A',
            resolvedCount: 0,
            correctCount: 0,
            score: 0,
            isFinished: false,
          ),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.text('EŞZAMANLI BAŞLANGIÇ'), findsOneWidget);
    expect(find.text('Zeynep  vs  Ahmet'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Opponent advances to letter H & countdown completes -> match opens cleanly
    duelService.pushRoom(
      const DuelRoomSnapshot(
        roomCode: 'K7M4P9',
        dateKey: '2026-12-05',
        seed: 987654,
        status: DuelRoomStatus.playing,
        createdAtMs: 1000,
        startsAtMs: 3200,
        serverNowMs: 4000,
        players: [
          DuelPlayerProgress(
            playerId: 'ch_host_01',
            publicId: 'pub_host',
            nickname: 'Zeynep',
            activeIndex: 0,
            letter: 'A',
            resolvedCount: 0,
            correctCount: 0,
            score: 0,
            isFinished: false,
          ),
          DuelPlayerProgress(
            playerId: 'ch_guest_02',
            publicId: 'pub_guest',
            nickname: 'Ahmet',
            activeIndex: 7,
            letter: 'H',
            resolvedCount: 7,
            correctCount: 6,
            score: 105,
            isFinished: false,
          ),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.byType(DailyChallengeScreen), findsOneWidget);
    expect(find.byType(LiveOpponentBanner), findsOneWidget);
    expect(find.text('Ahmet: H harfinde (7/27)'), findsOneWidget);
    expect(find.text('Rakip: 105 P'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Pass first question -> streams updated activeIndex/letter to server
    await tester.tap(find.textContaining('Pas Geç'));
    await tester.pump();
    expect(duelService.sentProgress, isNotEmpty);
    expect(duelService.sentProgress.last['activeIndex'], 1);
    expect(duelService.sentProgress.last['letter'], 'B');
  });

  testWidgets(
      'LiveDuelScreen displays 1-minute countdown, transitions to expired card, and creates fresh room',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final duelService = _FakeDuelRoomService()
      ..initialRoom = const DuelRoomSnapshot(
        roomCode: 'M8R2Q7',
        dateKey: '2026-12-06',
        seed: 554433,
        status: DuelRoomStatus.waiting,
        createdAtMs: 1000,
        expiresAtMs: 61000,
        serverNowMs: 59000,
        players: [
          DuelPlayerProgress(
            playerId: 'ch_host_01',
            publicId: 'pub_host',
            nickname: 'Zeynep',
            activeIndex: 0,
            letter: 'A',
            resolvedCount: 0,
            correctCount: 0,
            score: 0,
            isFinished: false,
          ),
        ],
      );
    addTearDown(duelService.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dictionaryRepositoryProvider.overrideWithValue(_DuelFakeDict()),
          levelRepositoryProvider.overrideWithValue(_DuelFakeLevelRepo()),
          duelRoomServiceProvider.overrideWithValue(duelService),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
          voiceNarrationServiceProvider
              .overrideWithValue(const NoopVoiceNarrationService()),
          monetizationServiceProvider
              .overrideWithValue(const NoopCuhelaMonetizationService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LiveDuelScreen.host(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('duel_wait_timer')), findsOneWidget);
    expect(find.text('00:02'), findsOneWidget);

    duelService.initialRoom = const DuelRoomSnapshot(
      roomCode: 'N9T3W4',
      dateKey: '2026-12-06',
      seed: 667788,
      status: DuelRoomStatus.waiting,
      createdAtMs: 70000,
      expiresAtMs: 130000,
      serverNowMs: 70000,
      players: [
        DuelPlayerProgress(
          playerId: 'ch_host_01',
          publicId: 'pub_host',
          nickname: 'Zeynep',
          activeIndex: 0,
          letter: 'A',
          resolvedCount: 0,
          correctCount: 0,
          score: 0,
          isFinished: false,
        ),
      ],
    );

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Düello Linkinin Süresi Doldu'), findsOneWidget);
    expect(find.text('Yeni Link Oluştur'), findsOneWidget);

    await tester.tap(find.text('Yeni Link Oluştur'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Rakip Bekleniyor...'), findsOneWidget);
    expect(find.text('N9T3W4'), findsOneWidget);
    expect(find.text('01:00'), findsOneWidget);
  });
}
