import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lugat/core/config/cloud_config.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/push_notification_service.dart';
import 'package:lugat/core/services/reminder_notification_service.dart';
import 'package:lugat/core/services/review_prompt_service.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/telemetry_service.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/services/session_board_generator.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/session/state/session_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestDictRepo implements DictionaryRepository {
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

class _TestLevelRepo implements LevelRepository {
  static const packsList = [
    QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'İlk eser',
      authorGroup: 'Bediüzzaman',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    ),
    QuotePack(
      id: 'rn_sualar',
      title: 'Şuâlar',
      subtitle: 'Kilitli eser',
      authorGroup: 'Bediüzzaman',
      price: 300,
      iconName: 'flare',
      accentHex: '#8C3B2B',
    ),
  ];

  final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      source: 'Birinci Söz',
      template: '{0} ve {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(index: 0, word: 'KALEM', display: 'Kalem', clue: 'Yazı aracı', row: 0, col: 0),
        PlacedWord(index: 1, word: 'HİKMET', display: 'Hikmet', clue: 'Bilgelik', row: 0, col: 0),
      ],
    ),
    PuzzleLevel(
      id: 2,
      packId: 'rn_sozler',
      tier: 1,
      source: 'İkinci Söz',
      template: '{0} içinde {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(index: 0, word: 'RAHMET', display: 'Rahmet', clue: 'Merhamet', row: 0, col: 0),
        PlacedWord(index: 1, word: 'KUDRET', display: 'Kudret', clue: 'Güç', row: 0, col: 0),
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
  List<QuotePack> get packs => packsList;
  @override
  List<PuzzleLevel> levelsInPack(String packId) =>
      _levels.where((l) => l.packId == packId).toList(growable: false);
  @override
  QuotePack? packById(String id) =>
      packsList.where((p) => p.id == id).firstOrNull;
  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;
  @override
  PuzzleLevel getLevel(int id) => _levels.first;
  @override
  List<PuzzleLevel> get levels => _levels;
}

class _SpyReminderService implements ReminderNotificationService {
  final List<(bool, int)> calls = [];

  @override
  Future<void> init() async {}

  @override
  Future<void> syncDailyReminder({
    required bool enabled,
    required int hour,
  }) async {
    calls.add((enabled, hour));
  }

  @override
  Future<void> cancelAll() async {}
}

class _SpyPushService implements PushNotificationService {
  final List<bool> prefCalls = [];

  @override
  Future<void> initAndSync({required bool rankAlertsEnabled}) async {}

  @override
  Future<void> syncRankAlertsPreference(bool enabled) async {
    prefCalls.add(enabled);
  }

  @override
  void dispose() {}
}

void main() {
  test('CloudTelemetryService batches events, immediately flushes crashes & ignores offline errors',
      () async {
    final sentBatches = <Map<String, dynamic>>[];
    final client = MockClient((req) async {
      expect(req.url.path, '/v1/telemetry/batch');
      expect(req.headers['X-Cuhela-Player-Id'], 'ch_test_123');
      sentBatches.add(jsonDecode(req.body) as Map<String, dynamic>);
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    addTearDown(client.close);

    final telemetry = CloudTelemetryService(
      httpClient: client,
      cloudConfig: const CloudConfig(apiBaseUrl: 'https://cuhela-test.example.com'),
      playerIdResolver: () => 'ch_test_123',
      appVersion: '4.6.1+16',
      platformLabel: 'android',
      enablePeriodicFlush: false,
    );
    addTearDown(telemetry.dispose);

    telemetry.track('app_open');
    telemetry.track('session_start', {'packId': 'rn_sozler'});
    expect(sentBatches, isEmpty);

    await telemetry.flush();
    expect(sentBatches.length, 1);
    expect((sentBatches.first['events'] as List).length, 2);

    telemetry.recordError(StateError('Boom'), StackTrace.current, context: 'unit_test');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(sentBatches.length, 2);
    expect((sentBatches.last['crashes'] as List).length, 1);

    final offlineClient = MockClient((_) async => throw const SocketException('Offline'));
    addTearDown(offlineClient.close);
    final offlineTelemetry = CloudTelemetryService(
      httpClient: offlineClient,
      cloudConfig: const CloudConfig(apiBaseUrl: 'https://cuhela-test.example.com'),
      playerIdResolver: () => 'ch_test_123',
      appVersion: '4.6.1+16',
      platformLabel: 'android',
      enablePeriodicFlush: false,
    );
    addTearDown(offlineTelemetry.dispose);
    offlineTelemetry.track('app_open');
    await offlineTelemetry.flush();
  });

  test('StoreReviewPromptService enforces joyful thresholds & 90-day cooldown', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var nowMs = 1_700_000_000_000;
    var promptCalls = 0;

    final service = StoreReviewPromptService(
      sharedPreferences: prefs,
      requestReviewFn: () async {
        promptCalls += 1;
        return true;
      },
      nowMsResolver: () => nowMs,
    );

    expect(
      await service.maybeRequestReview(sessionsCompleted: 2, streakDays: 1, earnedStars: 3),
      isFalse,
    );
    expect(
      await service.maybeRequestReview(sessionsCompleted: 3, streakDays: 1, earnedStars: 2),
      isFalse,
    );
    expect(
      await service.maybeRequestReview(sessionsCompleted: 3, streakDays: 1, earnedStars: 3),
      isTrue,
    );
    expect(promptCalls, 1);

    // Within 90-day cooldown -> blocked
    nowMs += const Duration(days: 30).inMilliseconds;
    expect(
      await service.maybeRequestReview(sessionsCompleted: 6, streakDays: 5, earnedStars: 3),
      isFalse,
    );
    expect(promptCalls, 1);

    // After 90 days -> allowed
    nowMs += const Duration(days: 65).inMilliseconds;
    expect(
      await service.maybeRequestReview(sessionsCompleted: 7, streakDays: 5, earnedStars: 3),
      isTrue,
    );
    expect(promptCalls, 2);
  });

  test('Cühela Plus grants +30s + 1 free hint in session without unlocking via coins',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _TestLevelRepo();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(repo),
        dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(progressControllerProvider.notifier).init();
    final coinsBefore = container.read(progressControllerProvider).progress.coins;

    final session = const SessionBoardGenerator().generate(
      pack: repo.packs.first,
      bookQuotes: repo.levels,
      completedQuoteIds: const {},
      quoteCount: 2,
      seed: 11,
    );
    final ctrl = SessionController(
      parentRef: container.read(Provider((ref) => ref)),
      session: session,
      dictionary: _TestDictRepo(),
      enableTicker: false,
      isPlusActive: true,
    );
    addTearDown(ctrl.dispose);

    expect(ctrl.state.totalSeconds, session.durationSeconds + 30);
    expect(ctrl.state.remainingSeconds, session.durationSeconds + 30);

    final okFirstHint = await ctrl.useHintJoker();
    expect(okFirstHint, isTrue);
    expect(container.read(progressControllerProvider).progress.coins, coinsBefore);
  });

  test('ProgressController.setDailyReminder forwards toggle & hour to ReminderNotificationService',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reminderSpy = _SpyReminderService();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_TestLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
        reminderNotificationServiceProvider.overrideWithValue(reminderSpy),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(progressControllerProvider.notifier);
    await notifier.init();
    expect(reminderSpy.calls.last, (true, 20));

    await notifier.setDailyReminder(enabled: true, hour: 9);
    expect(reminderSpy.calls.last, (true, 9));

    await notifier.setDailyReminder(enabled: false);
    expect(reminderSpy.calls.last, (false, 9));
  });

  test('ProgressController.setRankAlertsEnabled persists toggle and syncs PushNotificationService',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final pushSpy = _SpyPushService();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_TestLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
        pushNotificationServiceProvider.overrideWithValue(pushSpy),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(progressControllerProvider.notifier);
    await notifier.init();
    expect(container.read(progressControllerProvider).progress.rankAlertsEnabled, isTrue);

    await notifier.setRankAlertsEnabled(false);
    expect(container.read(progressControllerProvider).progress.rankAlertsEnabled, isFalse);
    expect(pushSpy.prefCalls, [false]);

    await notifier.setRankAlertsEnabled(true);
    expect(container.read(progressControllerProvider).progress.rankAlertsEnabled, isTrue);
    expect(pushSpy.prefCalls, [false, true]);
  });
}
