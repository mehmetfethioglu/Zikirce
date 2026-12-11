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
import 'package:lugat/features/lobby/presentation/screens/medrese_sessions_screen.dart';
import 'package:lugat/features/lobby/world_25d/lobby_dynamic_island.dart';
import 'package:lugat/features/runner/presentation/runner_hud_overlay.dart';
import 'package:lugat/features/runner/presentation/runner_lobby_world.dart';
import 'package:lugat/features/session/presentation/screens/session_screen.dart';
import 'package:lugat/features/stats/presentation/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MapFakeLevelRepo implements LevelRepository {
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
      subtitle: 'İrşad ve tefekkür mektupları',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'mail',
      accentHex: '#37538C',
    ),
    QuotePack(
      id: 'rn_lemalar',
      title: 'Lem\'alar',
      subtitle: 'İhlâs, uhuvvet ve hikmet nükteleri',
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
      price: 100,
      iconName: 'flare',
      accentHex: '#8C3B2B',
    ),
  ];

  final _levels = [
    for (final packId in const [
      'rn_sozler',
      'rn_mektubat',
      'rn_lemalar',
      'rn_sualar'
    ]) ...[
      PuzzleLevel(
        id: packId.hashCode,
        packId: packId,
        tier: 1,
        author: 'Bediüzzaman Said Nursî',
        source: 'Ders 1',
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
    ],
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

class _MapFakeDictRepo implements DictionaryRepository {
  final _entries = const [
    DictionaryEntry(
      key: 'KALEM',
      display: 'Kalem',
      clue: 'Yazı yazmaya yarayan araç',
      meaning: 'Yazı yazmaya yarayan araç',
      tier: 1,
      normalizedClue: 'YAZI YAZMAYA YARAYAN ARAÇ',
    ),
    DictionaryEntry(
      key: 'HİKMET',
      display: 'Hikmet',
      clue: 'Bilgelik ve gizli gaye',
      meaning: 'Bilgelik, faydalı ilim',
      tier: 1,
      normalizedClue: 'BİLGELİK VE GİZLİ GAYE',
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
      _entries;

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    final norm = TurkishText.normalize(normalizedKey);
    return _entries.where((e) => e.key == norm).firstOrNull;
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => _entries;

  @override
  int get totalCount => _entries.length;
}

Future<void> _pumpLobbyAtSize(
  WidgetTester tester, {
  required Size size,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_MapFakeLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_MapFakeDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: HomeLobbyScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Runner Home displays RunnerLobbyWorld, opens Medreses directory into El-Ezher Medresesi, opens MedreseSessionsScreen & launches SessionScreen',
    (tester) async {
      await _pumpLobbyAtSize(tester, size: const Size(390, 844));

      expect(find.byType(RunnerLobbyWorld), findsOneWidget);
      expect(find.byKey(const Key('runner_start_button')), findsOneWidget);

      await tester.tap(find.byTooltip('Medreseler'));
      await tester.pumpAndSettle();

      expect(find.text('Medrese Menzilleri (23 Eser)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('medrese_dir_rn_mektubat')));
      await tester.pumpAndSettle();

      expect(find.byType(MedreseSessionsScreen), findsOneWidget);
      expect(find.text('EL-EZHER'), findsOneWidget);
      expect(find.text('Oturum #1 Başlat (4 Vecize)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Oturum #1 Başlat (4 Vecize)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SessionScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Locked Medrese tap opens Yol A unlock sheet cleanly without overflow on narrow 360x640 screen',
    (tester) async {
      await _pumpLobbyAtSize(tester, size: const Size(360, 640));

      await tester.tap(find.byTooltip('Medreseler'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('medrese_dir_rn_sualar')));
      await tester.pumpAndSettle();

      expect(find.text('Yağıbasan Medresesi'), findsOneWidget);
      expect(find.text('100 Akçe ile Medreseyi Aç'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeLobbyScreen merges top bars into single Dynamic Island and opens Settings & Leaderboard on 360x640',
    (tester) async {
      await _pumpLobbyAtSize(tester, size: const Size(360, 640));

      expect(find.byType(LobbyDynamicIsland), findsOneWidget);
      expect(find.byType(RunnerTopMetricsBar), findsNothing);
      expect(find.byTooltip('Sıralama'), findsOneWidget);
      expect(find.byTooltip('Ayarlar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Sıralama'));
      await tester.pumpAndSettle();
      expect(find.text('Sıralama & Haftalık Lig'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
