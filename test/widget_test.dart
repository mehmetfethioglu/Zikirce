import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/app.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/profile_avatar_service.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/data/services/content_sync_service.dart';
import 'package:lugat/features/daily_challenge/presentation/widgets/alphabet_wheel_widget.dart';
import 'package:lugat/features/lobby/presentation/screens/medrese_sessions_screen.dart';
import 'package:lugat/features/lobby/presentation/widgets/isometric_journey_world.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/puzzle/presentation/widgets/letter_matrix_board.dart';
import 'package:lugat/features/stats/presentation/screens/stats_screen.dart';
import 'package:lugat/features/stats/presentation/widgets/circular_badges_carousel.dart';
import 'package:lugat/features/stats/presentation/widgets/profile_leaderboard_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _WidgetFakeLevelRepo implements LevelRepository {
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
      id: 'rn_sualar',
      title: 'Şuâlar',
      subtitle: 'Tevhid delilleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 100,
      iconName: 'flare',
      accentHex: '#8C3B2B',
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
          word: 'KELAM',
          display: 'Kelâm',
          surface: 'kelâm',
          clue: 'Anlamlı söz, ifade',
          row: 0,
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
      template: '{0} ve {1} büyük nimettir.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'AFİYET',
          display: 'Afiyet',
          surface: 'Afiyet',
          clue: 'Sağlık, esenlik',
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
    PuzzleLevel(
      id: 3,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Üçüncü Söz',
      template: '{0} ve {1} ile huzur bulunur.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'RAHMET',
          display: 'Rahmet',
          surface: 'Rahmet',
          clue: 'Esirgeme ve merhamet',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'KUDRET',
          display: 'Kudret',
          surface: 'kudret',
          clue: 'Sonsuz güç',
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
  QuotePack? packById(String id) {
    for (final p in _packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  int get corpusVersion => 4;

  @override
  Future<void> reloadFromCache() async {}

  @override
  Future<void> ensureLoaded() async {}

  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;

  @override
  PuzzleLevel getLevel(int id) => _levels[(id - 1) % _levels.length];

  @override
  List<PuzzleLevel> get levels => _levels;
}

class _WidgetFakeDictRepo implements DictionaryRepository {
  _WidgetFakeDictRepo() {
    _entries.addAll(const [
      DictionaryEntry(
        key: 'AFİYET',
        display: 'Afiyet',
        clue: 'Sağlık ve esenlik hâli',
        meaning: 'Sağlık, esenlik, sıhhat',
        tier: 1,
        normalizedClue: 'SAĞLIK VE ESENLİK HÂLİ',
      ),
      DictionaryEntry(
        key: 'KALEM',
        display: 'Kalem',
        clue: 'Yazı yazmaya yarayan araç',
        meaning: 'Yazı yazmaya yarayan araç',
        tier: 1,
        normalizedClue: 'YAZI YAZMAYA YARAYAN ARAÇ',
      ),
    ]);
    for (final letter in kDailyChallengeLetters) {
      for (var i = 1; i <= 4; i++) {
        final key = '${letter}KALEM$i';
        _entries.add(
          DictionaryEntry(
            key: key,
            display: '${letter}kalem$i',
            clue: 'Günlük meydan okuma sorusu $i',
            meaning: 'Açıklama $i',
            tier: 1,
            normalizedClue: 'GÜNLÜK MEYDAN OKUMA SORUSU $i',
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
      _entries.where((e) => e.key != entry.key).take(limit).toList();

  @override
  List<DictionaryEntry> getAll({int limit = 200}) =>
      _entries.take(limit).toList();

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
  List<DictionaryEntry> search(String query, {int limit = 100}) {
    final norm = TurkishText.normalize(query);
    return _entries.where((e) => e.key.contains(norm)).toList();
  }

  @override
  int get totalCount => _entries.length;
}

void main() {
  testWidgets(
      'App defaults to light theme, renders 2-tab shell (Oyna, Profil), walks into Karaviyyin Medresesi, launches Session & 27-Soru, opens Atölye & upgraded Profil leaderboard',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          levelRepositoryProvider.overrideWithValue(_WidgetFakeLevelRepo()),
          dictionaryRepositoryProvider.overrideWithValue(_WidgetFakeDictRepo()),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
          cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
          contentSyncServiceProvider.overrideWithValue(
            const NoopContentSyncService(),
          ),
          profileAvatarServiceProvider.overrideWithValue(
            const NoopProfileAvatarService(),
          ),
          monetizationServiceProvider.overrideWithValue(
            const NoopCuhelaMonetizationService(),
          ),
        ],
        child: const LugatApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Default theme is light
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);

    // Onboarding story slide 1 + skip to username gate
    expect(find.text('İlim Yolculuğuna Hoş Geldin'), findsOneWidget);
    expect(find.text('Selâm! Ben Halil, ilim yolculuğuna hazır mısın?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await tester.pumpAndSettle();

    // Onboarding username gate
    expect(find.text('Oyuncu Adını Belirle'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Mektepli');
    await tester.tap(find.text('Oyuna Başla'));
    await tester.pumpAndSettle();

    // Bottom Oyna & Profil tabs removed; Halil greets player in Dynamic Island
    expect(find.text('Oyna'), findsNothing);
    expect(find.text('Profil'), findsNothing);
    expect(find.text('Liderlik'), findsNothing);
    expect(find.text('Hoş geldin, Mektepli!'), findsOneWidget);

    // 3D Isometric Home World has clean map (no floating medrese names or 27 SORU pill)
    expect(find.byType(IsometricJourneyWorld), findsOneWidget);
    expect(find.text('Karaviyyin Medresesi'), findsNothing);
    expect(find.text('27 SORU'), findsNothing);

    // Tap first Harran dome -> Dynamic Island shows Karaviyyin Medresesi -> tap Gir -> enter
    await tester.tap(find.byKey(const Key('landmark_kumbet_l1_d1')));
    await tester.pumpAndSettle();
    expect(find.text('Karaviyyin Medresesi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('island_action_button')));
    await tester.pumpAndSettle();
    expect(find.byType(MedreseSessionsScreen), findsOneWidget);

    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(find.text('Oturum #1 Başlat (3 Vecize)'), findsOneWidget);

    // Launch Session -> Phase 1 -> Phase 2 -> Exit back
    await tester.tap(find.text('Oturum #1 Başlat (3 Vecize)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(LetterMatrixBoard), findsOneWidget);

    await tester.tap(find.text('3 Vecizeyi Aç'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Vecize Tahmin Oyunu'), findsOneWidget);

    await tester.tap(find.byTooltip('Oturumdan çık'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çık'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Medreseden çık'));
    await tester.pumpAndSettle();

    // Tap Balıklıgöl -> Dynamic Island shows 27 Soru -> tap Başla -> DailyChallengeScreen
    await tester.tap(find.byKey(const Key('landmark_balikligol')));
    await tester.pumpAndSettle();
    expect(find.text('Balıklıgöl • 27 Soru'), findsOneWidget);
    await tester.tap(find.byKey(const Key('island_action_button')));
    await tester.pumpAndSettle();
    expect(find.byType(AlphabetWheelWidget), findsOneWidget);
    await tester.tap(find.byTooltip('Meydan okumadan çık'));
    await tester.pumpAndSettle();

    // Open Atölye & Mağaza via HUD coin pill, unlock Yağıbasan Medresesi (100 coins), return
    await tester.tap(find.text('150'));
    await tester.pumpAndSettle();
    expect(find.text('Atölye & Mağaza'), findsOneWidget);
    await tester.tap(find.text('100 puan').first);
    await tester.pumpAndSettle();
    expect(find.text('50'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open Profil screen by tapping the top-left avatar in the Dynamic Island
    await tester.tap(find.byKey(const Key('lobby_profile_avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Mektepli'), findsOneWidget);
    expect(find.byTooltip('Geri dön'), findsOneWidget);
    expect(find.bySemanticsLabel('Profil fotoğrafını değiştir'), findsOneWidget);
    expect(find.byType(CircularBadgesCarousel), findsOneWidget);

    final profileScroll = find
        .descendant(
          of: find.byType(StatsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byType(ProfileLeaderboardCard),
      150,
      scrollable: profileScroll,
    );
    await tester.pumpAndSettle();
    expect(find.text('Günün Sıralaması'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Kelime Sandığım'),
      150,
      scrollable: profileScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kelime Sandığım'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'afiyet');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('Afiyet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Ayarlar'),
      -200,
      scrollable: profileScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Oyuncu Adı'), findsOneWidget);
    expect(find.text('Hesap & Bulut Yedeği'), findsOneWidget);
  });
}
