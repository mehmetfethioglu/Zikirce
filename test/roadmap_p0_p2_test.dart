import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/repositories/progress_repository.dart';
import 'package:lugat/features/daily_quote/presentation/screens/daily_single_quote_screen.dart';
import 'package:lugat/features/lobby/presentation/widgets/daily_rituals_strip.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/progress/state/retention_engine.dart';
import 'package:lugat/features/stats/presentation/widgets/divan_league_card.dart';
import 'package:lugat/features/stats/presentation/widgets/evolving_companion_card.dart';
import 'package:lugat/features/stats/presentation/widgets/settings_reminder_card.dart';
import 'package:lugat/features/stats/state/companion_evolution.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RoadmapFakeLevelRepo implements LevelRepository {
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
  ];

  final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Birinci Söz',
      template: 'Güzel {0} ve {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'KALEM',
          display: 'Kalem',
          surface: 'kalem',
          clue: 'Yazı yazmaya yarayan araç',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'HİKMET',
          display: 'Hikmet',
          surface: 'hikmet',
          clue: 'Bilgelik ve gizli gaye',
          row: 0,
          col: 0,
        ),
      ],
    ),
  ];

  @override
  List<QuotePack> get packs => _packs;

  @override
  List<PuzzleLevel> levelsInPack(String packId) => _levels;

  @override
  QuotePack? packById(String id) => _packs.first;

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
}

class _RoadmapFakeDictRepo implements DictionaryRepository {
  final _entries = const [
    DictionaryEntry(
      key: 'AFİYET',
      display: 'Afiyet',
      clue: 'Sağlık ve esenlik',
      meaning: 'Sağlık',
      tier: 1,
      normalizedClue: 'SAĞLIK VE ESENLİK',
    ),
    DictionaryEntry(
      key: 'RAHMET',
      display: 'Rahmet',
      clue: 'Merhamet',
      meaning: 'Merhamet',
      tier: 1,
      normalizedClue: 'MERHAMET',
    ),
    DictionaryEntry(
      key: 'KUDRET',
      display: 'Kudret',
      clue: 'Sonsuz güç',
      meaning: 'Güç',
      tier: 1,
      normalizedClue: 'SONSUZ GÜÇ',
    ),
    DictionaryEntry(
      key: 'SAADET',
      display: 'Saadet',
      clue: 'Mutluluk',
      meaning: 'Mutluluk',
      tier: 1,
      normalizedClue: 'MUTLULUK',
    ),
  ];

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) =>
      const [];

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => _entries;

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      _entries.where((e) => e.key != excludeKey).take(count).toList();

  @override
  DictionaryEntry? lookup(String normalizedKey) => null;

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => _entries;

  @override
  int get totalCount => _entries.length;
}

void main() {
  test('RetentionEngine handles 7-day chest, bonus jar bursts, leagues & JSON round-trip', () {
    var p = PlayerProgress.initial();

    // Days 1..7 chest progression + Day 7 Streak Freeze reward
    for (var day = 1; day <= 7; day++) {
      final dateKey = '2026-12-${day.toString().padLeft(2, "0")}';
      final res = RetentionEngine.claimDailyChest(p, dateKey);
      expect(res, isNotNull);
      p = res!.$1;
      expect(res.$2.dayNumber, day);
      expect(res.$2.grantsFreeze, day == 7);
      // Duplicate claim on same day rejected
      expect(RetentionEngine.claimDailyChest(p, dateKey), isNull);
    }
    expect(p.streakFreezeCount, 1);

    // Bonus jar: 7 words -> 1 burst (+25 coins), remainder 2
    final coinsBeforeJar = p.coins;
    final (afterJar, burstCoins) = RetentionEngine.addBonusWordsToJar(p, 7);
    expect(burstCoins, 25);
    expect(afterJar.bonusJarCount, 2);
    expect(afterJar.coins, coinsBeforeJar + 25);

    // Weekly arena league scales up cleanly
    expect(RetentionEngine.leagueFor(PlayerProgress.initial()).leagueName, 'Acemi Ligi');
    final highProg = afterJar.copyWith(totalStarsEarned: 100);
    expect(RetentionEngine.leagueFor(highProg).leagueName, 'Efsane Ligi');

    // JSON round-trip preserves new fields & defaults safely on legacy JSON
    final roundTrip = PlayerProgress.fromJson(
      afterJar
          .copyWith(
            dailyReminderHour: 9,
            dailyReminderEnabled: false,
            rankAlertsEnabled: false,
          )
          .toJson(),
    );
    expect(roundTrip.dailyChestStreak, 7);
    expect(roundTrip.bonusJarCount, 2);
    expect(roundTrip.dailyReminderHour, 9);
    expect(roundTrip.dailyReminderEnabled, isFalse);
    expect(roundTrip.rankAlertsEnabled, isFalse);

    final legacy = PlayerProgress.fromJson(const {'coins': 220});
    expect(legacy.coins, 220);
    expect(legacy.dailyReminderHour, 20);
    expect(legacy.dailyReminderEnabled, isTrue);
    expect(legacy.rankAlertsEnabled, isTrue);
  });

  test('CompanionEvaluator evolves across all 5 vocabulary milestones', () {
    final today = TurkishText.dateKey(DateTime.now());
    final counts = [0, 30, 120, 350, 800];
    final expectedTitles = [
      'Mübtedî Talebe',
      'Kâtip',
      'Edip',
      'Mütefekkir',
      'Allâme',
    ];

    for (var i = 0; i < counts.length; i++) {
      final words = {for (var k = 0; k < counts[i]; k++) 'KELIME$k'};
      final stage = CompanionEvaluator.evaluate(
        PlayerProgress.initial().copyWith(discoveredWords: words),
        today,
      );
      expect(stage.stageIndex, i + 1);
      expect(stage.title, expectedTitles[i]);
    }
  });

  testWidgets(
    'DailySingleQuoteScreen solves quote, records completion & builds spoiler-free emoji summary',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            levelRepositoryProvider.overrideWithValue(_RoadmapFakeLevelRepo()),
            dictionaryRepositoryProvider.overrideWithValue(_RoadmapFakeDictRepo()),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const DailySingleQuoteScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Günün Tek Vecizesi'), findsOneWidget);

      await tester.tap(find.text('Kalem'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hikmet'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Günün Ritüeli Tamamlandı'), findsOneWidget);
      expect(find.textContaining('Cühela • Günün Vecizesi'), findsOneWidget);
      expect(find.textContaining('🟩🟩'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DailyRitualsStrip, EvolvingCompanionCard, DivanLeagueCard & SettingsReminderCard render & interact cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ctrl = ProgressController(
        levelRepository: _RoadmapFakeLevelRepo(),
        dictionaryRepository: _RoadmapFakeDictRepo(),
        progressRepository: SharedPreferencesProgressRepository(prefs),
      );
      await ctrl.init();

      var chestTapped = false;
      var lanternTapped = false;
      final today = TurkishText.dateKey(DateTime.now());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DailyRitualsStrip(
                  progress: ctrl.state.progress,
                  todayKey: today,
                  onPlayDailyQuote: () {},
                  onClaimChest: () => chestTapped = true,
                ),
                const SizedBox(height: 12),
                EvolvingCompanionCard(
                  progress: ctrl.state.progress,
                  onLightLantern: () => lanternTapped = true,
                  onOpenAccessories: () {},
                ),
                const SizedBox(height: 12),
                DivanLeagueCard(progress: ctrl.state.progress),
                const SizedBox(height: 12),
                SettingsReminderCard(
                  progress: ctrl.state.progress,
                  controller: ctrl,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7 Günlük Hikmet Sandığı'), findsOneWidget);
      expect(find.textContaining('YOLDAŞ EVRE 1/5'), findsOneWidget);

      await tester.tap(find.textContaining('Günün Sandığını Aç'));
      await tester.pumpAndSettle();
      expect(chestTapped, isTrue);

      await tester.tap(find.text('Kandili Yak (2 Dk)'));
      await tester.pumpAndSettle();
      expect(lanternTapped, isTrue);

      await tester.scrollUntilVisible(find.text('Acemi Ligi'), 150);
      await tester.pumpAndSettle();
      expect(find.text('Acemi Ligi'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Günlük Oyun Hatırlatması'), 150);
      await tester.pumpAndSettle();
      expect(find.text('Günlük Oyun Hatırlatması'), findsOneWidget);
      expect(find.text('Sıralama Bildirimleri'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('09:00'), 150);
      await tester.tap(find.text('09:00'));
      await tester.pumpAndSettle();
      expect(ctrl.state.progress.dailyReminderHour, 9);

      await tester.scrollUntilVisible(find.text('Sıralama Bildirimleri'), 150);
      await tester.tap(find.text('Sıralama Bildirimleri'));
      await tester.pumpAndSettle();
      expect(ctrl.state.progress.rankAlertsEnabled, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
